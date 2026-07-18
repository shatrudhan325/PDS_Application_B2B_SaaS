# Notification System — Full Documentation

> Scope: `pds_application` Flutter client, Android + iOS.
> Covers: in-app notification inbox, unread badge, and Firebase push (FCM) delivery/routing.
> Last verified against source: 2026-07-15.

---

## 1. Overview

The notification system has **two halves that work together**:

1. **Backend-owned inbox** (`features/notifications/`) — the source of truth. A REST inbox
   (`GET /v1/m/notifications`), an unread counter, and mark-read, all served from the backend.
   This is what the in-app **Notifications screen** and the **dashboard bell badge** read from.
2. **Firebase Cloud Messaging (FCM)** (`Widgets/Notifications/`) — the *delivery* mechanism. It
   wakes the app up (foreground banner, system tray, or launch-from-terminated) when the backend
   creates a new notification, and nudges the unread badge to refresh. FCM never stores or owns
   notification data — it's a doorbell, not a database.

Both halves route taps to the same destinations using the same payload shape, so a user gets to
the same screen whether they tapped a system-tray push or a row in the in-app inbox.

**Key architectural fact:** the in-app inbox is **not polled**. `UnreadCountCubit` refreshes only
on three events — app startup, an incoming FCM push, and after an inbox action (open/mark-read) —
never on a timer. (An older design doc / memory note describes a 30s poll; that was superseded
when the feature was rebuilt as part of the Bloc migration — the current code is event-driven only.)

---

## 2. File map

```
lib/
├── features/notifications/              ← backend inbox feature (Bloc-migrated)
│   ├── models/
│   │   └── notification_item.dart       NotificationItem (one inbox row)
│   ├── data/
│   │   └── notification_repository.dart REST calls: inbox, unread-count, mark-read
│   ├── bloc/
│   │   ├── notification_inbox_cubit.dart  Drives the inbox screen (list + mark-as-read)
│   │   └── unread_count_cubit.dart        App-wide badge count, root-provided
│   └── presentation/
│       └── notifications_page.dart      Inbox screen + tap routing
│
└── Widgets/Notifications/               ← FCM delivery (legacy folder, still active/live)
    ├── push_notification_service.dart   Firebase init, token register/unregister,
    │                                     foreground/background/tap listeners, tap routing
    └── local_notification_service.dart  Android heads-up banner when app is foregrounded

lib/app/
├── di.dart               UnreadCountCubit constructed here (composition root)
├── app.dart              UnreadCountCubit provided app-wide; registerDevice() fired on login
└── router/
    ├── route_paths.dart       RoutePaths.notifications = '/notifications'
    └── app_router.dart        NotificationsPage wired to that path

lib/features/dashboard/presentation/widgets/dashboard_header.dart   Bell icon + badge (BlocBuilder<UnreadCountCubit,int>)
lib/features/auth/data/auth_repository.dart                         unregisterDevice() called on logout
lib/main.dart                                                       PushNotificationService.initFirebase() at boot
android/app/src/main/AndroidManifest.xml                            POST_NOTIFICATIONS permission + default FCM channel
```

**Why two folders?** `features/notifications/` is the fully Bloc-migrated slice (see project
history: "Notifications migrated 2026-07-13"). `Widgets/Notifications/` (push + local notification
services) was **kept as-is** rather than migrated — it's plumbing that talks to Firebase and the
widget tree from outside any single screen, so there was no legacy screen to replace. It is *not*
dead code; it's the only thing that actually delivers pushes.

---

## 3. Data model

### `NotificationItem` (`features/notifications/models/notification_item.dart`)

One row of `GET /v1/m/notifications`:

| Field | Type | Notes |
|---|---|---|
| `id` | `int` | Used for `markRead(id)` |
| `type` | `String` | e.g. `LEAVE_APPROVED`, `LEAVE_REJECTED`, `LEAVE_REQUESTED` — free-form, matched by substring (see §6) |
| `title` | `String` | Falls back to `type` in the UI if empty |
| `body` | `String` | Message text |
| `referenceType` | `String?` | e.g. `'LEAVE_REQUEST'` — what kind of entity this notification is about |
| `referenceId` | `int?` | The entity's id (e.g. leave request id), used for deep-link highlighting |
| `read` | `bool` | `json['read'] == true` |
| `createdAt` | `DateTime` | Parsed defensively; falls back to `DateTime.now()` if unparsable |

The FCM push payload (`RemoteMessage.data`) carries the **same shape** (`type`, `referenceType`,
`referenceId` as string-ish values) so both delivery paths can share one routing function.

---

## 4. Backend endpoints

All under the mobile surface, base path `/v1/m`:

| Method | Path | Used by | Purpose |
|---|---|---|---|
| `GET` | `/notifications?page=&size=` | `NotificationRepository.getInbox()` | Paginated inbox, newest first. Response: `{content: [...], totalPages}` |
| `GET` | `/notifications/unread-count` | `NotificationRepository.getUnreadCount()` | Returns a bare number (or numeric string) |
| `POST` | `/notifications/{id}/read` | `NotificationRepository.markRead(id)` | Marks one notification read |
| `POST` | `/notifications/token` | `PushNotificationService._sendToken()` | Registers/refreshes this device's FCM token. Body: `{token, platform: 'ANDROID'}` |
| `DELETE` | `/notifications/token?token=` | `PushNotificationService.unregisterDevice()` | Removes this device's FCM token on logout |

**Note on client split:** the inbox/unread-count/mark-read calls go through the app's current
`ApiClient` (Dio + refresh interceptor, `core/network/`). The FCM token register/unregister calls
go through a **separate, older `DioClient()` singleton** (`features/authentication/services/dio_client.dart`)
with its own auth interceptor reading from the legacy `TokenStorage` shim. Functionally both attach
a valid Bearer token (the shims proxy to the same underlying `TokenStore`), but this is a leftover
architectural seam from the Bloc migration — `PushNotificationService` was never rewired onto
`ApiClient`. Worth consolidating if this file is touched again.

---

## 5. Components

### 5.1 `NotificationRepository` (data/notification_repository.dart)
Thin Dio wrapper. Every method catches `DioException` and rethrows via `mapDioError()` into the
app's sealed `ApiException` hierarchy — no raw Dio exceptions leak into cubits.

### 5.2 `NotificationInboxCubit` (bloc/notification_inbox_cubit.dart)
State: `NotificationInboxState { notifications, loading, error }`.

- **`load()`** — called from the constructor and on retry/pull-to-refresh. Sets `loading`, fetches
  page 0, and on `ApiException` sets `error` (empty-state error is only shown if the list is
  otherwise empty, so a failed refresh doesn't blow away already-loaded rows).
- **`markAsRead(id)`** — **optimistic**: flips `read` in local state immediately, fires
  `POST /notifications/{id}/read` in the background, and *does not roll back or surface an error if
  the call fails* — this intentionally matches legacy behavior since mark-read is low-stakes. After
  the call (success or failure) it pings `UnreadCountCubit.instance?.refresh()` so the bell badge
  count stays in sync.
- **`refresh()`** — full reload (used by pull-to-refresh) + badge refresh.

### 5.3 `UnreadCountCubit` (bloc/unread_count_cubit.dart)
`Cubit<int>`, root-provided (constructed once in `di.dart`, given to the widget tree in `app.dart`).

```dart
class UnreadCountCubit extends Cubit<int> {
  UnreadCountCubit(this._repository) : super(0) {
    instance = this;
    refresh();
  }
  static UnreadCountCubit? instance;   // singleton back-pointer, see below
  Future<void> refresh() async {
    try { emit(await _repository.getUnreadCount()); }
    catch (_) { /* keep last known count on transient failure */ }
  }
}
```

**Why the static `instance`:** `PushNotificationService`'s FCM foreground listener runs *outside*
the widget tree (it's a stream subscription set up at app startup / post-login, not inside a
`build()`), so it has no `BuildContext` to reach the cubit through `context.read<>()`. The
`static instance` back-pointer is the same idiom already used by `TokenStore.instance` and
`PushNotificationService.instance` elsewhere in this codebase — deliberately chosen over adding a
GetX or service-locator dependency just for this one call site.

Three (and only three) refresh triggers:
1. Cubit construction (app startup) — see §7.1
2. `PushNotificationService`'s `FirebaseMessaging.onMessage` listener (foreground push arrives) — §7.3
3. `NotificationInboxCubit.markAsRead()` / `.refresh()` (user acted on the inbox) — §7.4

### 5.4 `NotificationsPage` (presentation/notifications_page.dart)
- Creates its own `NotificationInboxCubit` via `BlocProvider` (standard per-screen pattern in this
  app — repositories are app-wide via `RepositoryProvider`, cubits are screen-scoped unless
  explicitly root-provided like `UnreadCountCubit`).
- List states: loading spinner, error empty-state (with Retry), empty empty-state (with Refresh),
  or a `ListView` of tiles.
- Unread rows get a highlighted background (`PdsColors.accentSoft`) and a small accent dot; tapping
  any row calls `markAsRead` then routes via `_openTarget` (§6).
- Pull-to-refresh calls `NotificationInboxCubit.refresh()`.

### 5.5 `PushNotificationService` (Widgets/Notifications/push_notification_service.dart)
Singleton (`PushNotificationService.instance`). Owns the entire FCM lifecycle:

| Method | Called from | When |
|---|---|---|
| `initFirebase()` (static) | `main.dart` | Once at process boot, before `runApp` |
| `registerDevice()` | `app.dart` `BlocListener<AuthBloc>` | On `AuthAuthenticated` (fresh login **and** session restore) |
| `unregisterDevice()` | `AuthRepository.logout()` | On logout, before tokens are cleared |

### 5.6 `LocalNotificationService` (Widgets/Notifications/local_notification_service.dart)
Singleton wrapping `flutter_local_notifications`. Its only job: **Android foreground heads-up
banners**. FCM only auto-renders system-tray banners while the app is backgrounded/terminated —
when the app is in the foreground, nothing shows up unless you draw it yourself. iOS doesn't need
this (see §8.2).

---

## 6. Tap-routing logic (deep links)

Both the in-app inbox (`NotificationsPage._openTarget`) and the push service
(`PushNotificationService._routeFromData`) implement **the same routing rule**, keyed off
`referenceType` + `type`:

| `referenceType` | `type` contains | Destination |
|---|---|---|
| `'LEAVE_REQUEST'` | `APPROVED` or `REJECTED` | `MyLeavesPage` — a decision about **my own** leave |
| `'LEAVE_REQUEST'` | anything else (e.g. a new request) | `LeaveApprovalPage(highlightLeaveId: referenceId)` — a request **I** should review, pre-highlighted |
| anything else / `null` | — | `NotificationsPage` (generic fallback → the inbox itself) |

Navigation uses `Get.to(...)` (not `go_router`) — this is a deliberate, documented leftover: the
push service and notification tap-routing run outside the router's normal flow, so they use the
`Get.key` navigator-key bridge that also backs a handful of other legacy call sites in this app,
rather than `context.push()`.

---

## 7. End-to-end flows

### 7.1 App startup

```mermaid
sequenceDiagram
    participant main as main.dart
    participant FB as Firebase
    participant DI as AppDependencies (di.dart)
    participant UCC as UnreadCountCubit
    participant API as Backend

    main->>FB: PushNotificationService.initFirebase()
    FB-->>main: Firebase.initializeApp() + onBackgroundMessage handler registered
    main->>DI: AppDependencies.create()
    DI->>UCC: new UnreadCountCubit(NotificationRepository(apiClient))
    UCC->>API: GET /v1/m/notifications/unread-count
    API-->>UCC: count
    UCC-->>UCC: emit(count)
    Note over main: runApp(App(deps)) — bell badge already has a value before first frame settles
```

`initFirebase()` is wrapped in try/catch: on **Android** a failure rethrows (Firebase is mandatory);
on **iOS** it's swallowed with a debug log, because the app can legitimately boot before
`GoogleService-Info.plist`/APNs setup exists — push simply stays off in that case.

### 7.2 Login → device registration

```mermaid
sequenceDiagram
    participant User
    participant AuthBloc
    participant App as app.dart BlocListener
    participant PNS as PushNotificationService
    participant FCM as Firebase Messaging
    participant API as Backend

    User->>AuthBloc: submits login
    AuthBloc-->>App: emits AuthAuthenticated
    App->>PNS: unawaited registerDevice()
    PNS->>FCM: requestPermission(alert, badge, sound)
    FCM-->>PNS: authorizationStatus
    alt denied
        PNS-->>App: return early (no token sent)
    else granted
        PNS->>FCM: getToken()
        PNS->>API: POST /notifications/token {token, platform: ANDROID}
        PNS->>PNS: LocalNotificationService.instance.init(onTap)
        PNS->>FCM: subscribe onTokenRefresh / onMessage / onMessageOpenedApp
        PNS->>FCM: getInitialMessage() — handles "launched by tapping a push while terminated"
    end
```

This fires on **every** `AuthAuthenticated` emission — including session restore on cold start with
already-stored tokens, not just a fresh interactive login. It's fire-and-forget
(`unawaited(...)`) so a slow or failed permission dialog never blocks the dashboard from rendering;
push registration failures are caught and logged, never surfaced to the user (see
`_sendToken`'s catch block: "Push registration must never block login").

### 7.3 Push arrives while app is in the **foreground**

```mermaid
sequenceDiagram
    participant Backend
    participant FCM as Firebase Messaging
    participant PNS as PushNotificationService
    participant LNS as LocalNotificationService
    participant UCC as UnreadCountCubit
    participant User

    Backend->>FCM: sends push (data + notification payload)
    FCM->>PNS: onMessage stream event
    PNS->>LNS: showFromMessage(message)
    alt Android
        LNS->>User: heads-up banner (flutter_local_notifications, high-importance channel)
    else iOS
        Note over LNS: skipped — FCM's own foreground presentation options already show it
    end
    PNS->>UCC: UnreadCountCubit.instance?.refresh()
    UCC->>Backend: GET /notifications/unread-count
    UCC-->>UCC: emit(new count) → bell badge updates live
```

### 7.4 Push tapped from system tray (background) or on cold launch (terminated)

```mermaid
sequenceDiagram
    participant User
    participant FCM as Firebase Messaging
    participant PNS as PushNotificationService
    participant Router as Get.to(...)

    alt App was backgrounded
        User->>FCM: taps system-tray notification
        FCM->>PNS: onMessageOpenedApp stream event
    else App was terminated
        Note over PNS: registerDevice() calls getInitialMessage() right after login/restore
        PNS->>FCM: getInitialMessage()
        FCM-->>PNS: the RemoteMessage that launched the app
    end
    PNS->>PNS: _handleTap(message) → _routeFromData(message.data)
    PNS->>Router: navigate per the table in §6
```

While fully terminated, `firebaseMessagingBackgroundHandler` (a top-level `@pragma('vm:entry-point')`
function, required so Android can invoke it in its own isolate) runs — but it does **nothing**
beyond re-initializing Firebase in that isolate. The system tray already renders the
notification-payload banner automatically; the backend inbox is the source of truth, so there's
nothing to persist locally.

### 7.5 User opens the inbox manually

```mermaid
sequenceDiagram
    participant User
    participant Header as DashboardHeader (bell icon)
    participant Page as NotificationsPage
    participant Cubit as NotificationInboxCubit
    participant API as Backend
    participant UCC as UnreadCountCubit

    User->>Header: taps bell icon
    Header->>Page: Get.to(NotificationsPage())
    Page->>Cubit: new NotificationInboxCubit(repo) → load()
    Cubit->>API: GET /notifications?page=0&size=20
    API-->>Cubit: {content, totalPages}
    Cubit-->>Page: emit list
    User->>Page: taps a row
    Page->>Cubit: markAsRead(id)
    Cubit-->>Page: optimistic emit (read=true locally)
    Cubit->>API: POST /notifications/{id}/read (fire-and-forget re: UI)
    Cubit->>UCC: UnreadCountCubit.instance?.refresh()
    Page->>Router: route per §6 (if referenceType == LEAVE_REQUEST)
```

### 7.6 Logout

```mermaid
sequenceDiagram
    participant User
    participant AuthRepo as AuthRepository.logout()
    participant PNS as PushNotificationService
    participant FCM as Firebase Messaging
    participant API as Backend

    User->>AuthRepo: logout()
    AuthRepo->>PNS: unregisterDevice()  (must run BEFORE token wipe — needs a valid Bearer)
    PNS->>PNS: cancel onTokenRefresh / onMessage / onMessageOpenedApp subscriptions
    PNS->>FCM: getToken()
    PNS->>API: DELETE /notifications/token?token=...
    Note over API: only deletes if the token belongs to the caller
    AuthRepo->>AuthRepo: proceed with best-effort server logout + local token wipe
```

If unregistration fails (network error, etc.), it's caught and logged — logout **always proceeds**;
push cleanup is best-effort, never a blocker.

---

## 8. Platform specifics

### 8.1 Android
- `POST_NOTIFICATIONS` runtime permission (Android 13+) requested via
  `FirebaseMessaging.instance.requestPermission()` inside `registerDevice()` — the dialog appears
  "over the dashboard" per the code comment in `app.dart`, i.e. after login, not at first launch.
- `AndroidManifest.xml` declares the FCM default notification channel:
  ```xml
  <meta-data
      android:name="com.google.firebase.messaging.default_notification_channel_id"
      android:value="pds_high_importance" />
  ```
  This **must match** `LocalNotificationService._channelId` — it's what makes *background* pushes
  also render as heads-up banners instead of silent tray entries.
- Foreground pushes are rendered manually via `flutter_local_notifications` on that same channel
  (§5.6), since FCM alone stays silent while the app is foregrounded on Android.

### 8.2 iOS
- Permission is requested through the same `FirebaseMessaging.instance.requestPermission()` call —
  no separate iOS-specific prompt code.
- `LocalNotificationService.init()` sets `requestAlertPermission/Badge/Sound: false` on the Darwin
  init settings (permission is already handled by the FCM call above) and calls
  `FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(alert/badge/sound: true)`
  — this alone makes iOS show foreground banners natively, so `showFromMessage()` explicitly
  **no-ops on iOS** (`defaultTargetPlatform == TargetPlatform.iOS`) to avoid a duplicate banner.
- Per the project's iOS bring-up history: push is off until a Firebase iOS app +
  `GoogleService-Info.plist` + APNs key are added — `main.dart`'s try/catch lets the app boot
  without it in the meantime (Android still fails loudly if Firebase init fails).
- `ios/Runner/Info.plist` declares `UIBackgroundModes` including `remote-notification`, which is
  what allows silent/background push delivery to reach the app at all on iOS.

---

## 9. DI wiring & providers

- **`di.dart`** — `UnreadCountCubit` is constructed once in the composition root, alongside
  `AuthBloc` / `PermissionsCubit`, sharing the single app-wide `ApiClient`.
- **`app.dart`** — provided via `MultiBlocProvider` (`BlocProvider.value(value: deps.unreadCountCubit)`)
  so any screen can `context.watch<UnreadCountCubit, int>()`. The same widget also owns the
  `BlocListener<AuthBloc, AuthState>` that fires `registerDevice()`/relies on `AuthRepository` for
  `unregisterDevice()`.
- **`NotificationInboxCubit`** is *not* root-provided — each visit to `NotificationsPage` creates a
  fresh one via a screen-level `BlocProvider`, matching the rest of this app's convention (root
  cubits are reserved for the ~3 truly cross-screen ones: auth, permissions, unread count).
- **Route**: `RoutePaths.notifications = '/notifications'` → `NotificationsPage` in `app_router.dart`,
  guarded like any other authenticated route. In practice, navigation to it happens via `Get.to(...)`
  from the bell icon and from push tap-routing, not via `context.push(RoutePaths.notifications)` —
  another instance of the `Get.key`-on-`go_router` bridge used throughout this codebase for
  screens reached outside the router's own widget context.

---

## 10. Known quirks / things to watch

1. **Two separate Dio clients** talk to notification endpoints: `ApiClient` (inbox/unread-count/mark-read)
   vs. the legacy `DioClient()` singleton (FCM token register/unregister). Both resolve to the same
   underlying tokens via shims, so it works, but it's not consolidated (§4).
2. **Legacy `TokenStorage`/`Get.to` usage** inside `push_notification_service.dart` is intentional,
   not an oversight — this file predates the Bloc migration and sits outside the widget tree, so it
   was left on the older idioms rather than force-fit into the new pattern.
3. **`docs/ARCHITECTURE.md` §10 is stale**: it currently says `UnreadCountCubit` "polls every 30s" —
   the actual shipped code (`unread_count_cubit.dart`) is purely event-driven (refresh on startup /
   push / inbox action, no `Timer`). Worth a one-line fix if that doc is touched again.
4. **Mark-read failures are silent by design** — an optimistic UI update is never rolled back on a
   failed `POST /notifications/{id}/read`. This matches legacy behavior deliberately; if
   stricter consistency is ever wanted, this is the place to add retry/rollback.
5. **`firebaseMessagingBackgroundHandler` does nothing** beyond re-initializing Firebase — by
   design, since the backend inbox is the single source of truth and the OS already renders the
   tray banner. Don't add local persistence there without a reason; it'd just duplicate the backend.
6. **Navigation is GetX (`Get.to`) everywhere in this system**, not `go_router` — the bell icon
   (`DashboardHeader`), push tap-routing (`PushNotificationService`), and inbox row taps
   (`NotificationsPage`) all use `Get.to(...)`. The `RoutePaths.notifications` / `/notifications`
   `GoRoute` entry exists (so the URL is addressable / deep-linkable in principle) but has no
   in-repo `context.go(...)`/`context.push(...)` call site — it's currently registered but not the
   actual trigger path. Consistent with this app's broader "11 files still call Get.to, kept
   working via the Get.key-on-go_router bridge" transitional state, not specific to notifications.
7. **`getInbox(page, size)` accepts pagination params but nothing calls it with non-default
   values** — `NotificationsPage`/`NotificationInboxCubit` always fetch `page: 0, size: 20` and
   never load further pages. Fine while inboxes stay small; will silently truncate at 20 items if
   that stops being true. No infinite-scroll/load-more UI exists yet.
8. **Dead code, do not treat as a second logout path**: `features/authentication/services/auth.dart`
   (`AuthService`, legacy/pre-Bloc) also calls `PushNotificationService.instance.unregisterDevice()`
   in its own logout method — but `AuthService` has zero import references anywhere else in `lib/`.
   It's a leftover from before the auth migration; the live logout path is exclusively
   `AuthRepository.logout()` (§7.6). Safe to delete in a future cleanup pass.
