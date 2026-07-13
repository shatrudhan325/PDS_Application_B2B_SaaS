# PDS App — Architecture Documentation

> Scope: `pds_application` Flutter client (field-staff + admin, one app, two backend surfaces).
> Last verified against source: 2026-07-13.

---

## 1. Overview

PDS is a **single Flutter app** that serves both field staff and admins/managers. There is no
build-time flavor split between the two — what a user sees (drawer items, quick actions, screens,
route access) is entirely **driven by a permission profile the backend returns after login**. The
client never hardcodes "if admin show X" — it asks the server what the caller is allowed to do and
renders accordingly.

**Stack**
- Flutter, `flutter_bloc` (Bloc + Cubit) for state management
- `go_router` for navigation, with a centralized redirect guard
- `dio` as the single HTTP client, with a custom auth/refresh interceptor
- `flutter_secure_storage` for tokens (never SharedPreferences)
- `jwt_decoder` to derive session identity client-side from the access token
- `geolocator` / `geocoding` for location tagging and attendance check-in/out
- `syncfusion_flutter_calendar` for the attendance history calendar
- A small in-house design-system kit (shadcn-inspired tokens + components) instead of a third-party
  Flutter component library

**Two backend surfaces, one app:**
| Surface | Base path | Used for |
|---|---|---|
| Mobile | `/v1/m` | Field-staff self-service: login, attendance, leave requests, own leave history, notifications, profile |
| Web/Admin | `/v1/w` | Permission profile, leave approvals, and (future) admin screens: users, regions, projects, role-configs |

A single JWT works against **both** surfaces — `GET /v1/w/role-configs/my-permissions` accepts the
mobile-issued token, which is what makes the "one app" model possible.

---

## 2. High-level architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                              lib/app/                                │
│  di.dart (composition root)  →  app.dart (widget tree, root blocs)   │
│  router/app_router.dart (go_router + redirect guard)                 │
│  navigation/destination_registry.dart (single source of nav truth)   │
└─────────────────────────────────────────────────────────────────────┘
                                   │
                 ┌─────────────────┴─────────────────┐
                 ▼                                     ▼
┌───────────────────────────────┐   ┌───────────────────────────────────┐
│           lib/core/            │   │          lib/features/            │
│  config/env.dart               │   │  auth/          (login, session)  │
│  network/api_client.dart        │   │  permissions/   (profile + gate)  │
│  network/auth_interceptor.dart  │   │  leave/         (request/status/  │
│  network/error_mapper.dart      │   │                  approvals)       │
│  network/api_exception.dart     │   │  attendance/    (tracking/history │
│  storage/token_store.dart       │   │                  /tag location)   │
│  session/session.dart           │   │  notifications/                  │
│  device/device_identity.dart    │   │  profile/                        │
│  theme/ + ui/  (design system)  │   │  dashboard/                      │
└───────────────────────────────┘   └───────────────────────────────────┘
```

**Layering rule inside each feature slice** (`features/<name>/`):

```
models/        Plain Dart data classes, Equatable, fromJson factories
data/          Repository — talks to ApiClient, translates DioException → ApiException, NEVER
               leaks Dio types or raw JSON above this layer
bloc/          Bloc or Cubit — owns state, calls the repository, has zero Flutter imports
presentation/  Widgets — build UI from Bloc state, dispatch events, no direct HTTP calls
```

This is repeated identically for `auth`, `leave`, `attendance`, `notifications`, `profile`,
`permissions`, `dashboard` — once you understand one slice you understand all of them.

### Composition root (no service locator)

`lib/app/di.dart` (`AppDependencies.create()`) builds every long-lived object with a plain
constructor and wires the few things that need each other:

```dart
late final AuthBloc authBloc;                       // forward-declared —
final apiClient = ApiClient(                          // ApiClient needs a callback into
  AppEnv.current,                                      // AuthBloc, AuthBloc needs the
  onSessionInvalid: () =>                              // ApiClient's repository — this
      authBloc.add(const AuthSessionInvalidated()),    // late-bound closure breaks the cycle.
);
authBloc = AuthBloc(AuthRepository(apiClient, DeviceIdentity()));
final permissionsCubit = PermissionsCubit(PermissionRepository(apiClient));
final unreadCountCubit = UnreadCountCubit(NotificationRepository(apiClient));
final router = buildRouter(auth: authBloc, permissions: permissionsCubit);
```

`AppDependencies` is built once in `main()` and handed to the `App` widget, which provides
`ApiClient` via `RepositoryProvider` and the three root blocs (`AuthBloc`, `PermissionsCubit`,
`UnreadCountCubit`) via `MultiBlocProvider`. Everything else (leave, attendance, notifications
inbox, profile) creates its own short-lived Bloc/Cubit at the page level, pulling `ApiClient` out of
context — they don't need to live for the whole app.

`app.dart` also owns two cross-cutting session side effects via a top-level `BlocListener<AuthBloc>`:
- On `AuthAuthenticated` → force-reload the permission profile, and fire-and-forget FCM device
  registration (needs the Bearer token that login just saved).
- On `AuthUnauthenticated` → clear the permission profile (`PermissionsCubit.clear()`).

And a lifecycle observer: on app **resume**, `PermissionsCubit.refreshIfStale()` refetches the
profile if it's older than 10 minutes — because the backend evicts its own authority cache
instantly on a grant change, so client staleness is the only lag.

---

## 3. Auth

### 3.1 Files
```
features/auth/
  data/auth_repository.dart      — talks to the backend
  bloc/auth_bloc.dart (+event/state) — owns session lifecycle
  presentation/login_page.dart, splash_page.dart, forbidden_page.dart, change_password_page.dart
core/session/session.dart        — client-side identity decoded from the JWT
core/device/device_identity.dart — device-binding fields the login endpoint requires
```

### 3.2 Login is device-bound

`POST /v1/m/auth/login` body is not just username/password — the backend binds a user to a device
on first successful login:

```json
{
  "username": "...",
  "password": "...",
  "phoneNumber": "<SIM phone number, cleaned to 10 digits>",
  "buildNumber": "<persistent device id, sqlite-generated, survives logout/reinstall-safe>",
  "applicationVersion": "<pinned '1.0.1' — see quirk below>"
}
```

- `phoneNumber` comes from `DeviceIdentity.simPhoneNumber()` — reads the SIM via
  `sim_card_code`, requests the `phone` permission on Android if needed, caches the cleaned
  10-digit number in `SharedPreferences` (device-scoped, deliberately **not** cleared on logout).
- `buildNumber` (historical field name) is actually the **persistent device id**
  (`PersistentDeviceIdService`, sqlite-backed) — generated once, must never be regenerated or
  wiped, because the server's device-binding is keyed on it.
- `applicationVersion` is pinned to `'1.0.1'` in `core/config/env.dart`
  (`AppEnv.appVersionOverride`) because the production backend's minimum-version gate was found to
  reject anything else with a 400 (`"Please update the app to the latest version V-1.0.1"`) —
  the gate compares for **equality**, not "≥". Override per build with
  `--dart-define=APP_VERSION_OVERRIDE=x.y.z` once the backend is fixed to accept newer versions.

### 3.3 AuthRepository.login() — backend quirks handled in one place

```
POST /v1/m/auth/login
  200 + {accessToken, refreshToken}  → success, tokens saved, Session.fromJwt(accessToken)
  200 + null body                    → NullBodyLoginException("Invalid credentials or
                                        unrecognized device") — the backend's known way of
                                        signaling wrong password / wrong device / wrong phone
                                        WITHOUT a 4xx status. Never treat 200 alone as success.
  400                                 → ValidationException (min-app-version rejection surfaces here)
```

After a successful login, `_wipeOnIdentitySwitch(session)` compares the new session's
`identityKey` (`tenantId::username`) against the last one cached in prefs. If a **different**
user/tenant logs in on the same device, the local sqlite attendance-history cache
(`AttendanceDb`) is wiped — this is the multi-tenant safety net that stops tenant A's cached
records leaking under tenant B's session.

### 3.4 Logout

```
1. Best-effort FCM unregister (needs the still-valid Bearer token, so it runs FIRST)
2. Best-effort POST /v1/m/session/logout  (flips isOnline/isLoggedIn=false server-side)
   — NOT /v1/m/auth/logout: JwtAuthFilter skips the entire /v1/m/auth/** prefix, so a
   logout call under /auth/ would never see the caller's identity.
3. wipeLocalSession(): TokenStore.clear() + drop cached android_id
   — the persistent device id and cached SIM number are DELIBERATELY kept (device-scoped,
   must survive logout for the device-binding to keep working next login).
```

The JWT itself stays valid until its natural expiry either way — the local wipe is the actual,
reliable "logout" from the client's point of view; the server call is best-effort bookkeeping.

### 3.5 AuthBloc — the single owner of session lifecycle

```
AuthEvent                    →  AuthState
AuthAppStarted (splash)      →  AuthAuthenticated(session) | AuthUnauthenticated
AuthLoginRequested           →  AuthAuthenticating → AuthAuthenticated | AuthUnauthenticated(msg)
AuthLogoutRequested          →  AuthUnauthenticated
AuthSessionInvalidated       →  AuthUnauthenticated("Your session expired...")
                                 (fired by ApiClient's refresh interceptor, not by a screen)
```

Nothing in the app navigates imperatively on login/logout — screens only dispatch events; the
**router's redirect** (§5) reacts to `AuthBloc.state` changes and moves the user automatically.
`AuthUnknown` is the initial state while `restoreSession()` is still resolving — the router holds
on the splash screen until it resolves one way or the other.

---

## 4. Session & Token management

### 4.1 Storage — `TokenStore` (core/storage/token_store.dart)

Single source of truth for both tokens, backed by `flutter_secure_storage` (Keychain/Keystore, not
SharedPreferences):

```dart
TokenStore.instance.accessToken()      // read, null on missing/corrupt entry (never throws)
TokenStore.instance.refreshToken()
TokenStore.instance.save(access: ..., refresh: ...)
TokenStore.instance.clear()
```

A corrupt secure-storage read is swallowed and treated as "no token" — forcing a clean re-login
rather than crashing.

Two legacy `TokenStorage` classes (SharedPreferences-based) still exist as **shims** delegating to
this class, kept only so not-yet-touched legacy code compiles; all new code uses `TokenStore`
directly.

### 4.2 Session identity — `Session` (core/session/session.dart)

The client never calls a "who am I" endpoint — it decodes the JWT locally with `jwt_decoder`:

```dart
Session.fromJwt(accessToken) → { username, role, tenantId, userId?, name?,
                                  expiresAt, isMockAllowed }
```

Claim reading is defensive against naming drift — e.g. `role` is read from `role`, `roles`, or
`roleName`, whichever is present; `tenantId` from `tenantId` or the legacy `tennentId` typo.
`identityKey` (`tenantId::username`) is used purely to detect a user/tenant switch on this device
(§3.3) — the **server**, not this field, is the actual source of truth for tenant scoping on every
request.

### 4.3 Request signing & refresh — `AuthInterceptor` (core/network/auth_interceptor.dart)

Every request gets `Authorization: Bearer <accessToken>` attached in `onRequest`. All refresh logic
lives in `onError`:

```
on 401:
  ├─ is this the login call itself, or already retried once? → give up, propagate the error
  └─ otherwise → single-flight refresh:
        │  (concurrent 401s from parallel requests share ONE refresh call via a Completer,
        │   not one refresh per failed request)
        │
        POST {refreshToken} to /v1/m/auth/login   ← NOT a dedicated /auth/refresh endpoint;
        │                                             this backend has none. Re-uses the login
        │                                             endpoint with just the refresh token.
        ├─ 200 + {accessToken, refreshToken?} → save new tokens, retry the ORIGINAL request once
        │                                        with the new Bearer header, resolve transparently
        │                                        (caller never sees the 401)
        ├─ 200 + null/invalid body            → definitive rejection → onSessionInvalid() →
        │                                        AuthBloc.add(AuthSessionInvalidated())
        ├─ server responds with an error       → definitive rejection → onSessionInvalid()
        └─ NO response (network failure)       → session is NOT invalidated — offline is not
                                                   the same as expired; original error just
                                                   propagates so the UI can show "no connection"
```

This is the one piece of logic that turns "a request came back 401" into "the user gets bounced to
the login screen" — and it does so from **anywhere** in the app, without any screen needing to
know about tokens at all.

### 4.4 Full login → refresh → logout sequence

```
┌────────┐        ┌───────────┐        ┌────────────┐       ┌─────────────┐
│  User  │        │ LoginPage │        │  AuthBloc  │       │ AuthRepository│
└───┬────┘        └─────┬─────┘        └──────┬─────┘       └──────┬──────┘
    │  submit           │                      │                    │
    │──────────────────>│ AuthLoginRequested   │                    │
    │                    │─────────────────────>│                   │
    │                    │                AuthAuthenticating         │
    │                    │<─────────────────────│                    │
    │                    │                      │  login(u, p)       │
    │                    │                      │───────────────────>│
    │                    │                      │                    │ POST /v1/m/auth/login
    │                    │                      │                    │ {u, p, phone, deviceId, ver}
    │                    │                      │                    │───────────────►  backend
    │                    │                      │                    │ <200 {access, refresh}>
    │                    │                      │                    │ TokenStore.save(...)
    │                    │                      │                    │ Session.fromJwt(access)
    │                    │                      │  Session           │
    │                    │                      │<───────────────────│
    │                    │              AuthAuthenticated(session)   │
    │                    │<─────────────────────│                    │
    │              router redirect fires (refreshListenable) → dashboard
    │
    │  ... time passes, access token expires ...
    │
    │           any authenticated screen makes a request
    │                      │  GET /v1/m/... (expired Bearer) ──► 401
    │                      │  AuthInterceptor.onError → single-flight refresh
    │                      │  POST {refreshToken} → /v1/m/auth/login
    │                      │    200+tokens → retry original request transparently, screen
    │                      │                 never sees the 401
    │                      │    rejected   → onSessionInvalid() → AuthSessionInvalidated
    │                      │                 → AuthBloc emits AuthUnauthenticated("expired")
    │              router redirect fires → back to /login, message shown
```

### 4.5 Restore on cold start

`AuthAppStarted` (fired once from the splash screen) calls `AuthRepository.restoreSession()`:
1. No access token stored → `null` → login screen.
2. Access token present but expired **and** no refresh token → treated as logged out now (avoids a
   guaranteed-to-fail first request).
3. Access token present (expired or not) and a refresh token exists → return the decoded
   `Session` optimistically; if it truly is expired, the very first API call's 401 triggers the
   refresh flow in §4.3.
4. Undecodable token (corrupt JWT) → clear storage, return `null`.

---

## 5. Permissions

### 5.1 The profile — `PermissionProfile` (features/permissions/models/permission_profile.dart)

`GET /v1/w/role-configs/my-permissions` returns the caller's resolved grants. The backend has 10
permission **objects**, each with 4 possible CRUD **actions**:

```dart
enum PermObject { attendance, user, leave, holiday, region, project,
                   module, roleConfig, userPermission, notificationAdmin }
enum PermAction { create, read, update, delete }
```

`PermissionProfile.can(object, action)` is the fundamental check. Two synthetic, app-level
authorities are derived for readability, mirroring what the old code called them:
- `canApproveLeave` = `can(leave, update)`
- `canViewAllAttendance` = `can(attendance, read)`

`hasAuthority('REGION_CREATE')`-style string checks are also supported (splits on the last `_`,
maps the tail to a `PermAction`) for parity with the backend's own `hasAuthority(...)` naming —
this is what a config-driven admin screen would use for an authority it doesn't have a typed
constant for yet. **Unknown `objectName`s from the server are preserved** in the raw grants map
(forward compatible with new backend permission objects) but always resolve to "no access" through
`can()` until the app adds a typed case for them.

### 5.2 `PermissionsCubit` (features/permissions/cubit/permissions_cubit.dart)

- **Memory-only** — never persisted to disk. It's cheap to refetch and it's tenant/user-scoped, so
  persisting it would just be another place for stale data to leak across a user switch.
- `load({force})`: skips the fetch if a loaded, non-stale profile already exists (10-minute
  staleness window — matches how fast the backend's own authority cache can change).
- **Degrade policy** on fetch failure with no cached profile: the user **stays authenticated** but
  only sees the "self-service floor" — destinations whose requirement is `authenticated()` only.
  Anything gated by a specific authority stays hidden until a profile successfully loads. This
  favors "show less" over "show something possibly wrong" or "log the user out because a network
  call failed."
- `refreshIfStale()` is called from `App`'s lifecycle observer on every app resume.

### 5.3 Route & menu guarding share one declaration

```
RouteRequirement (app/router/route_requirement.dart)
  .public()                      — splash/login only
  .authenticated()               — any valid session
  .authority(object, action)     — session + a specific backend grant

DestinationRegistry (app/navigation/destination_registry.dart)
  — the ONE list of every place the app can navigate: id, title, icon, route,
    NavSection, RouteRequirement, showInDrawer, showInQuickActions
```

Because `RouteRequirement` is attached to the *same* `AppDestination` entry that both the drawer
menu and the router redirect read from, **a route can never be reachable in the router but hidden
in the drawer, or vice versa** — there is exactly one place that encodes "who can see/use this
screen," and it's the same shape the backend enforces (`PermObject` + `PermAction`).

A debug-mode `assert` in `buildRouter()` walks every declared `GoRoute` and throws if any
non-public route has no matching `DestinationRegistry` entry — a screen literally cannot be added
to the router without also declaring its access requirement.

### 5.4 In-widget gating — `PermissionGate` / `runGuarded`

For UI *inside* an already-reachable screen (e.g. hide the Approve/Reject buttons for a user who
can see the leave-approvals list but can't act on it), `features/permissions/widgets/permission_gate.dart`
provides a `PermissionGate(object, action)` widget wrapper and a `runGuarded` helper for imperative
checks before firing an action — same `PermissionProfile.can()` check as the router, just applied
at a finer grain than "can you reach this screen at all."

### 5.5 The 500-means-maybe-403 backend quirk

The backend's `@PreAuthorize` denials sometimes fall through its global exception handler and come
back as a generic `500 "An unexpected error occurred"` instead of a proper `403`. Repositories mark
calls that hit a permission-guarded endpoint with `options: authzOptions()`
(`core/network/api_client.dart`):

```dart
Options authzOptions({Options? base}) =>
    (base ?? Options()).copyWith(extra: {...?base?.extra, 'authz': true});
```

`error_mapper.dart`'s `mapDioError()` then applies one special rule: a 500 on an `authz`-flagged
request, with exactly the generic message, is remapped to `ForbiddenException(confident: false)` —
"probably no permission, but not 100% sure it wasn't a real server error." Callers that receive a
`confident: false` `ForbiddenException` (e.g. the leave-approval bloc) typically also trigger
`PermissionsCubit.load(force: true)` to reconcile the cached profile against reality.

---

## 6. Routing & navigation

### 6.1 `go_router` with a single centralized redirect (app/router/app_router.dart)

There is exactly one `redirect` callback (`_redirect`) for the whole app — no per-route guards.
It re-runs automatically whenever `AuthBloc` or `PermissionsCubit` emits, via a
`_BlocRefreshListenable` bridging their streams into go_router's `refreshListenable`. This is what
makes a mid-session forced logout (§4.3, `AuthSessionInvalidated`) turn into an automatic jump to
`/login` from **any** screen, with zero imperative navigation code anywhere else.

```
_redirect(authState, permissions, target):

  AuthUnknown             → force to /splash (session restore still resolving)
  not AuthAuthenticated   → force to /login, remembering the original target as
                             ?from=<encoded uri> for a post-login deep-link restore
                             (Authenticating is intentionally NOT "authenticated" here —
                             otherwise the dashboard flashes in and back out, losing the
                             login form's state, mid-submit)
  authenticated + on
  splash/login/forbidden  → bounce to ?from=... if present, else /dashboard
  authenticated + target
  requires an authority   → if the profile is LOADED and doesn't satisfy it → /forbidden
                             if the profile hasn't loaded yet → let the page render;
                             its own PermissionGate shows the fallback UI instead
                             (avoids redirect-flapping while permissions are in flight)
```

### 6.2 Route table

| Path constant | Screen | Requirement |
|---|---|---|
| `splash` | `SplashPage` | public |
| `login` | `LoginPage` | public |
| `forbidden` | `ForbiddenPage` | public |
| `dashboard` | `DashboardPage` | authenticated |
| `attendance` | `AttendanceTrackingPage` | authenticated |
| `attendanceHistory` | `AttendanceHistoryPage` | authenticated |
| `tagLocation` | `TagLocationPage` | authenticated |
| `map` | `MapView` | authenticated |
| `leaveRequest` | `LeaveRequestPage` | authenticated |
| `leaveStatus` | `MyLeavesPage` | authenticated |
| `leaveApprovals` | `LeaveApprovalPage` | **authority**: `LEAVE` + `update` |
| `notifications` | `NotificationsPage` | authenticated |
| `qrScanner` | `QRCodeScanner` | authenticated |
| `ticket` | `CreateTicketPage` | authenticated |
| `profile` | `ProfilePage` | authenticated |

`leaveApprovals` is the only screen currently gated by a specific authority rather than "any valid
session" — it's the reference example for how a future admin screen (regions, projects,
role-configs, user-permissions) would declare its requirement.

### 6.3 Navigation conventions

- Menu/drawer navigation uses `context.push()`, never `context.go()` — `go()` replaces the whole
  navigation stack, so a system back-press would exit the app instead of returning to the
  dashboard.
- The drawer closes via `Scaffold.of(context).closeDrawer()`, not `Navigator.pop()` — on
  Android 14+ with predictive back, the drawer's local-history entry isn't reliably popped by a
  bare `pop()`, leaving it stuck open.
- `Get.key` (from GetX) is still handed to `GoRouter.navigatorKey` as a transitional shim — a
  handful of not-yet-migrated legacy screens still call `Get.dialog`/`Get.to`/`Get.snackbar`; this
  keeps them working without a rewrite until each is migrated. It is removed once the last `Get.*`
  call site is gone.

---

## 7. Networking layer

### 7.1 `ApiClient` (core/network/api_client.dart)

One `Dio` instance for the entire app (20s connect/receive timeouts), with the `AuthInterceptor`
(§4.3) attached, plus a request/response logger in debug builds only. Repositories never construct
their own Dio — they take an `ApiClient` and build URLs with its two helpers:

```dart
_api.m('/attendance/today')   → {host}/v1/m/attendance/today
_api.w('/leave/getallleaves') → {host}/v1/w/leave/getallleaves
```

### 7.2 Error taxonomy (core/network/api_exception.dart + error_mapper.dart)

Repositories catch `DioException` and re-throw exactly one of these — **nothing above the
repository layer ever inspects a `DioException` or a raw response body**:

```
ApiException (sealed)
 ├─ NetworkException        — timeout / no connectivity (never treated as auth failure)
 ├─ UnauthorizedException   — 401 surviving a refresh attempt
 ├─ ForbiddenException(confident) — 403, or the 500-means-maybe-403 quirk (§5.5)
 ├─ ValidationException     — 400 (incl. the login min-version rejection)
 ├─ NotFoundException       — 404 (repositories often map this to an empty list/null instead
 │                             of surfacing it, since several list endpoints 404 on "no rows")
 ├─ UnprocessableException  — 422
 ├─ ServerException         — genuine 5xx
 └─ NullBodyLoginException  — the login-specific 200+null-body quirk (§3.3)
```

`extractBackendMessage()` normalizes the backend's two inconsistent error-body conventions into one
string: JSON `{"exception": "...", "httpStatus": "..."}` **or** a bare plain-text body (several
"no data" 404s literally return the text `"No Data found"`).

### 7.3 Backend quirks centralized in code (don't re-solve these per screen)

| Quirk | Where handled |
|---|---|
| Mobile login returns 200 + null body on wrong password/device/phone | `AuthRepository.login()` |
| No dedicated mobile refresh endpoint — POST `{refreshToken}` to `/v1/m/auth/login` | `AuthInterceptor._performRefresh()` |
| `@PreAuthorize` denial surfaces as 500 "An unexpected error occurred" | `error_mapper.dart` + `authzOptions()` |
| Several "empty result" endpoints return 404 instead of 200+`[]` | Each repository maps `NotFoundException` → `[]`/`null` |
| Login version gate compares for equality, not "≥" | `AppEnv.appVersionOverride` pinned to `'1.0.1'` |
| `LocationTagInfo` fields sometimes come back as `approved`/`tagged` instead of `isApproved`/`isTagged` | `LocationTagInfo.fromJson` reads both key names |

---

## 8. Feature: Leave

`features/leave/` — three screens, one repository, three state-holders (2 Cubits + 1 Bloc).

### 8.1 Repository (data/leave_repository.dart)

| Method | Endpoint | Notes |
|---|---|---|
| `getAllLeaves()` | `GET /v1/w/leave/getallleaves` (authz) | Admin-scoped list, server pre-filters by the caller's scope. 404→`[]`. Client sorts pending-first, then newest start date first. |
| `getMyLeaves()` | `GET /v1/m/leave/get_leaves` | Own history. Accepts a bare list OR `{data: [...]}` OR a single object. 404→`[]`. |
| `createLeave(...)` | `POST /v1/m/leave/create_leave` | Backend rejects a duplicate request for the same start date with a 500 (surfaces as `ServerException`, shown as a generic failure — not specially parsed). |
| `decide(id, status, leaveType)` | `POST /v1/w/leave/approveleave` (authz) | `status` is `'APPROVED'`/`'REJECTED'`; `leaveType` defaults to `'PAID'`. |

### 8.2 Request a leave — `LeaveRequestCubit` + `LeaveRequestPage`

Business rules preserved from the legacy screen: max **2-day** period, **250-char** reason cap,
type is `CASUAL` or `SICK`. Date pickers write into `PdsInput` fields via its `readOnly`/`onTap`
support (added to the kit specifically for this screen).

### 8.3 My leave history — `MyLeavesCubit` + `MyLeavesPage`

Thin: fetch-and-display `getMyLeaves()`, showing `approvedBy`/`approvedOn` when present.

### 8.4 Approvals — `LeaveApprovalBloc` + `LeaveApprovalPage`

The most involved of the three (event-based Bloc rather than a Cubit, because it has two distinct
inputs: "load the list" and "decide on an item"):

```
LeavesRequested → getAllLeaves()
  success            → state.leaves populated
  ForbiddenException → state.error = "You may not have permission to view leave approvals."
  other ApiException → state.error = "Couldn't load leave requests."

LeaveDecided(id, status, leaveType) → decide(...)
  success            → optimistically patches just that row's status locally (LeaveRequest.
                        withStatus(...)) instead of a full refetch; fires a one-shot
                        LeaveNotice snackbar ("Leave approved/rejected for <name>.")
  ForbiddenException → LeaveNotice(isError: true, isForbidden: true) — "You are not allowed
                        to approve or reject this request." (this is the confident:false path
                        from §5.5 in practice — see below)
  other ApiException → LeaveNotice(isError: true) — "Request failed. Please try again."
```

`LeaveNotice` carries an incrementing `seq` specifically so a `BlocListener` can distinguish a
*new* notice from a widget rebuild replaying the same old state (a recurring one-shot-event pattern
used across every feature slice, not just leave).

Access to the whole screen is double-gated: the **route** requires `LEAVE`+`update` (§6.2), and the
**Approve/Reject buttons inside the page** are further wrapped in `PermissionGate(leave, update)` —
belt-and-suspenders against a stale cached profile that let the user reach the screen a moment ago.
The page also supports a `?highlight=<id>` query param (used when a push notification deep-links
into a specific pending request) to scroll to / visually highlight one row.

---

## 9. Feature: Attendance (tracking, history, tag location)

`features/attendance/` — the biggest slice; three sub-screens sharing one repository and one model
family, plus a fourth Cubit that feeds the dashboard.

### 9.1 Repository (data/attendance_repository.dart)

| Method | Endpoint | Notes |
|---|---|---|
| `getTodayAttendance()` | `GET /v1/m/attendance/today` | 404 → `null` ("Ready to start" state). |
| `markAttendance(type, loc)` | `POST /v1/m/attendance/mark_attendance` | `type` = `'CHECK-IN'`/`'CHECK-OUT'`. Sends lat/lng (5-decimal fixed), `isMock`, reverse-geocoded `address`, `accuracy` (2-decimal fixed). |
| `getMonthlyAttendance(month, year)` | `GET /v1/m/attendance/bymonth` | One calendar month of the caller's own history; 404 → `[]`. |
| `getLocationTagInfo()` | `GET /v1/m/attendance/getlocationtaginfo` | The caller's one-time base-location tag + admin approval status. Plain-text "No Data found" body → untagged default. |
| `setLocationTag(...)` | `POST /v1/m/attendance/setlocationtag` | One-time; the server binds the tag to the device. |

### 9.2 Tag Location — `TagLocationCubit` + `TagLocationPage`

A one-time "declare your base work location" flow, gated behind admin approval:

```
fetchInfo() → GET getlocationtaginfo → LocationTagInfo { isTagged, isApproved, lat, lng }

tagCurrentLocation() [no-op if already isApproved or already tagging]
  1. Geolocator: check location services enabled → check/request permission → getCurrentPosition
     (LocationAccuracy.best)
  2. geocoding: reverse-geocode lat/lng into a human address string ("" on failure, non-fatal)
  3. DeviceIdentity.persistentDeviceId() — same device id used at login
  4. POST setlocationtag with all of the above
  5. optimistically flips isTagged=true locally (isApproved stays whatever the server last said —
     tagging is not the same as approval; an admin approves separately)
```

Location/permission/geocoding failures are caught generically (not `ApiException`s — they're
platform exceptions) and surfaced through the same one-shot `notice`/`noticeSeq` snackbar pattern.

### 9.3 Attendance tracking (check-in/out) — `AttendanceTrackingCubit` + `AttendanceTrackingPage`

The "money path" — actual clock-in/clock-out:

```dart
AttendanceTrackingCubit(repo) : super(...) { fetchToday(); }   // loads on construction

checkIn(loc)  — no-op if: already sending, no location fix, or already checked out today
checkOut(loc) — no-op if: already sending, not currently checked in, or no location fix

_mark(type, loc) → POST mark_attendance → on success, refetch today (source of truth is the
                    server's record, not an optimistic local patch) → on ApiException, surface
                    e.message via the notice/noticeSeq snackbar pattern
```

The **1-second elapsed-time ticker** deliberately lives in the **page** (`Timer.periodic` +
`setState`), not in the Cubit — recomputed each tick from `record.checkInTime`, so the Bloc/Cubit
layer doesn't churn a new state every second. `AttendanceRecord.elapsedTime` does the actual
"X hours, Y minutes" formatting live while checked in, or frozen at `checkOutTime` once checked
out. Location itself comes from the shared `LiveLocationWidgets` (in
`features/Location_Get&Finde_Mock/`, not yet migrated but consumed as-is).

This Cubit is a **shared instance** — the Dashboard's "Attendance Status" card also observes the
same `AttendanceTrackingCubit` rather than duplicating attendance state, so there is exactly one
attendance data path app-wide.

### 9.4 Attendance history — `AttendanceHistoryCubit` + `AttendanceHistoryPage`

Backend-driven, **not** the local sqflite cache (`AttendanceDb` is a separate, older mechanism —
see §11). Loads the current month plus the previous month via `getMonthlyAttendance`, renders on a
`syncfusion_flutter_calendar` `SfCalendar`, color-coded by `DayStatus`
(`present`/`absent`/`late`/`leave`/`weekOff`).

### 9.5 `AttendanceDay` vs `AttendanceRecord` — why two models

- `AttendanceRecord` = **today's** live record (`GET .../today`) — has `isCheckedIn`, live
  `elapsedTime`, drives the tracking screen and the dashboard status card.
- `AttendanceDay` = one row in the **monthly calendar** (`GET .../bymonth`) — has a `DayStatus`
  enum and precomputed `totalHours` string, drives the history calendar.

They're intentionally separate types (not one shared with optional fields) because they represent
different shapes of backend response for genuinely different questions ("what's happening right
now" vs. "what happened on day N").

---

## 10. Feature: Notifications

`features/notifications/` — inbox list + a separate lightweight unread-count poller used app-wide.

| Piece | Responsibility |
|---|---|
| `NotificationRepository` | `GET`/`POST` over `/v1/m/notifications*` — inbox list, unread count, mark-read |
| `NotificationInboxCubit` | Drives `NotificationsPage` — list + mark-as-read |
| `UnreadCountCubit` | Root-level Cubit (provided in `app.dart`), polls every 30s for the badge count shown on the dashboard bell icon |

`UnreadCountCubit` exposes a `static instance` back-pointer, mirroring the `TokenStore.instance` /
`PushNotificationService.instance` singleton-access idiom already used elsewhere in this codebase —
this lets non-widget code (the FCM foreground-message handler, which runs outside the widget tree)
call `.refresh()` after a push arrives, and lets `NotificationInboxCubit.markAsRead()` refresh the
badge without either class needing a direct reference to the other.

---

## 11. Feature: Profile & Dashboard

**Profile** (`features/profile/`) — `UserProfile` is derived straight from the JWT
(`ProfileCubit` reads `TokenStore.instance.accessToken()` and decodes the same claims `Session`
does: name, email, mobile, role). No dedicated "get my profile" endpoint is called.

**Dashboard** (`features/dashboard/`) — composed of independent widgets, each reading its own
state source rather than one monolithic dashboard state:
- `DashboardHeader` — reads `AuthBloc.state.session` directly (name/role), own 1-minute
  greeting/date ticker.
- `AttendanceStatusCard` — shares the same `AttendanceTrackingCubit` as the tracking page (§9.3).
- `OverviewRow` / `TodaySummaryCard` / `QuickActionsCard` — read `DestinationRegistry.visible(...)`
  for quick actions, so a permission change automatically changes what's offered here too.
- `DashboardStatsCubit` — reads the **local sqflite** `AttendanceDb` for a "total attendance" count
  (a legacy, separate data path — see the caveat in §12).
- `FooterLocationCard` — static map/location footer.

---

## 12. Data isolation, caching & known pre-existing caveats

- **Multi-tenant wipe**: `AuthRepository._wipeOnIdentitySwitch` (§3.3) is the only place tenant
  isolation is actively enforced client-side — it wipes the sqflite attendance cache on a
  user/tenant change detected at login. Everything else (permission profile, leave lists,
  attendance-today) is either memory-only or refetched fresh, so it can't leak across a switch by
  construction.
- **Two independent attendance data paths, on purpose (mostly)**: `AttendanceRepository` (backend,
  §9) is the live/history source of truth used by the tracking and history screens.
  `AttendanceDb` (sqflite) is an older, separate local cache that only feeds the dashboard's
  "Total Attendance" count and gets wiped on logout/tenant-switch. Its `checkIn`/`checkOut` write
  methods are never actually invoked by current code — so that dashboard count is effectively
  always 0. This is a **pre-existing quirk carried over from before the re-architecture**, not
  something introduced by it; flagged here rather than silently "fixed" since changing dashboard
  numbers without being asked is exactly the kind of scope creep to avoid.
- **`PermissionRepository.fetchMyPermissions()`** has a `print(data)` statement after its `return`
  (dead code, unreachable, harmless) from an external edit outside this re-architecture work —
  left as-is rather than reverted unprompted; worth cleaning up in a future pass.
- **Legacy `ProfileInfoTile` rows** (Settings / Help Center / Log Out on the old profile screen)
  had no `onTap` handlers at all — preserved exactly as inert during migration, per the rule of not
  changing business logic while restructuring. "Wire up Log Out to actually log out" is a real,
  separately-worth-doing follow-up, not done unprompted.

---

## 13. Design system

`core/theme/pds_tokens.dart` + `pds_theme.dart` define a shadcn-inspired token set (navy `#003060`
primary, blue `#1A57D8` accent, zinc neutrals, 4pt spacing scale, `radius.md = 10`, shadcn-scale
typography) as a full `ThemeData`, so legacy Material-widget screens inherit it automatically
without rewriting. `core/ui/ui.dart` is the component kit barrel: `PdsButton` (6 variants incl.
`outlineDestructive`, loading/expand states), `PdsIconButton`, `PdsCard`(+Header), `PdsInput`
(+ `readOnly`/`onTap` for picker fields), `PdsBadge` (with a `.status` factory mapping
`PENDING`/`APPROVED`/`REJECTED`/etc. to colors), `PdsAlert`, `PdsListTile`+`PdsSectionLabel`,
`PdsEmptyState`. Rule enforced by convention (not lint): **no hardcoded colors, radii, or font
sizes in feature code** — always import the tokens/kit.

A third-party package (`shadcn_flutter`) was deliberately **not** adopted — it replaces Material
widgets wholesale, which would have forced a rewrite of every legacy screen just to keep rendering;
the in-house token+kit approach lets old and new screens coexist during the incremental migration.

---

## 14. State-management conventions (apply across every feature)

- **Cubit** for single-input, mostly-linear state (fetch → display); **Bloc** (typed events) when a
  slice has more than one meaningfully distinct input (e.g. leave approvals: load vs. decide).
- Repositories are the **only** layer allowed to import `dio` or know about `DioException` —
  Bloc/Cubit code only ever catches `ApiException` subtypes.
- **One-shot UI notices** (snackbars for success/error after an action) are modeled as a nullable
  notice object carrying an incrementing `seq` int in the state, never as a `Bloc`/`Cubit` calling
  into a `BuildContext` directly — a `BlocListener` compares `seq` to know whether to fire again.
  This exact pattern recurs in `LeaveApprovalBloc` (`LeaveNotice`), `AttendanceTrackingCubit`
  (`notice`/`noticeSeq`), and `TagLocationCubit` (`notice`/`noticeSeq`/`noticeIsError`).
  worth reusing verbatim for any new feature.
- Pages create their **own** feature-scoped Bloc/Cubit via `BlocProvider` at the route level (leave,
  attendance, notifications-inbox, profile) — only the three truly app-wide, cross-screen ones
  (`AuthBloc`, `PermissionsCubit`, `UnreadCountCubit`) live at the root in `app.dart`.
- Repositories are exposed to feature Blocs/Cubits via the single root-level
  `RepositoryProvider.value(value: apiClient)` in `app.dart` — each feature constructs its own
  `XRepository(apiClient)` from that, rather than the repository itself being provided at the root.

---

## 15. What's still legacy (as of 2026-07-13)

The permission-driven re-architecture (auth, permissions, routing, navigation registry, design
system, and all screens: leave×3, tag location, attendance×2, notifications, profile, dashboard) is
**feature-complete** — zero legacy GetX controllers/screens remain for those areas. What's left
under `lib/Widgets/` and unmigrated `lib/features/` subfolders:

- `Widgets/Ticket.dart` — create-ticket screen, not yet migrated to Bloc.
- `features/QR/Scannerdart.dart` — QR scanner, not yet migrated.
- `features/Location_Get&Finde_Mock/` — shared map/location widgets consumed by already-migrated
  screens (attendance tracking, tag location); not itself restructured.
- Backend-described-but-never-built admin screens: users/directory, location approvals, regions,
  projects, role-config editor, per-user permission editor, notification-admin settings — these
  have no UI yet at all, migrated or otherwise.

The `get`/`http` packages, the `Get.key` navigator-key transition shim in `app_router.dart`, and the
two legacy `TokenStorage` shim classes can only be fully removed once the items above are migrated
or deleted (a few call sites in Ticket/QR still reach for `Get.dialog`/`Get.to`/`package:http`).
