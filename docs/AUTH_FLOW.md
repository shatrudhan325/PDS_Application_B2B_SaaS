# Login Flow, Token Decoding & Token Usage

## 1. Full login flow (step by step)

```
main.dart
  -> AuthController().loadRole()      // reads SharedPreferences["roles"] (see Known Gap below)
  -> PermissionPage (home screen)
       -> requests location / camera / phone permissions
       -> on all granted: Get.offAll(LoginPage)
       -> on denial: shows "Permissions Required" dialog

LoginPage (lib/features/authentication/screens/login.dart)
  -> user enters username + password, taps "Sign In"
  -> handleLogin() validates the form, then calls AuthService.login(username, password)
```

### `AuthService.login()` (lib/features/authentication/services/auth.dart)

1. **Collects device-fingerprint data in parallel**, before the request is built:
   - `_getFirstSimMobileNumber()` — reads a cached SIM number from `SharedPreferences` (`sim_phone_number`), or requests `Permission.phone` and reads it via `sim_card_code` (tries `allSimInfo` then `basicSimInfo`, each with a 2s timeout). Result is cached back to prefs.
   - `PersistentDeviceIdService.getPersistentDeviceId()` — a stable per-install device ID (`core/Services/Android_id_get.dart`).
   - `PackageInfo.fromPlatform()` — app version info.
2. **Builds the request body**:
   ```json
   {
     "username": "...",
     "password": "...",
     "phoneNumber": "<sim number or ''>",
     "buildNumber": "<persistent device id or ''>",
     "applicationVersion": "1.0.1"
   }
   ```
3. **POSTs** to `${ApiConfig.baseUrl}/auth/login` using the shared `DioClient().dio` (10s timeout).
4. **On 200/201**:
   - Reads `accessToken` and `refreshToken` from the response.
   - Saves `accessToken` via `TokenStorage.saveAccessToken()` (SharedPreferences key `access_token`) **and** separately writes it again to the raw key `accessToken` (legacy/duplicate write — see Known Gaps).
   - Saves `refreshToken` via `TokenStorage.saveRefreshToken()` (key `refresh_token`), if present.
   - Debug-prints the decoded token, its `name` claim, and expiry (no functional effect, just logging).
   - Returns the full response data map to the caller.
5. **On failure** (non-2xx, `DioException`, timeout, or any other exception): returns `{'error': '<message>'}` instead of throwing, so the UI layer just checks `result?.containsKey('error')`.

### Back in `LoginPage.handleLogin()`

- If the result has **no** `error` key → login succeeded → `Get.off(() => const Dashboard_Screen())` (direct widget navigation, not a named route).
- If it has an `error` key → shows it via `AppPopup.error(...)`.

## 2. Token decoding

Two separate decode paths exist, both built on `jwt_decoder`'s `JwtDecoder.decode()` (pure client-side base64 decode of the JWT payload — no signature verification, since the app only needs to *read* claims, not validate them; the backend is the source of truth for validity):

- **`extractRole(String token)`** (bottom of `auth.dart`) — a free function, decodes a token you pass in directly and returns the `roles` claim if it's a `String`.
- **`TokenDecoder`** (`lib/features/authentication/services/token_Decoder.dart`) — the one actually used throughout the UI. It always pulls the *current stored* access token via `TokenStorage.getAccessToken()` internally (you never pass a token in), decodes it once per call, and exposes typed getters:

| Method | Claim(s) read | Fallback |
|---|---|---|
| `getUserName()` | `name` → `username` → `sub` | `null` |
| `getFullName()` | `firstName`+`lastName`, else `name` | `null` |
| `getRole()` / `getrole()` | `roles` (also tries `role`, `roleName` in `getRole()`) | `null` |
| `getUserId()` | `id` | `null` |
| `getEmail()` | `email` | `null` |
| `getMobile()` | `mobile` → `phone` | `null` |
| `getMockAllowed()` | `mock` (must be exactly `true`) | `false` |

`getMockAllowed()` feeds `AttendanceController.isMockAllowedFromToken`, which gates whether a mock/fake GPS provider is tolerated for that user during attendance check-in.

## 3. How the token is used elsewhere in the app

- **Every outgoing API call** — `DioClient`'s `_AuthInterceptor.onRequest()` (`lib/features/authentication/services/dio_client.dart`) reads the access token from `TokenStorage` and attaches `Authorization: Bearer <token>` to every request automatically. No screen needs to manually attach it.
- **401 auto-refresh** — the same interceptor's `onError()` catches a `401`, and (de-duplicated via a `Completer` so concurrent 401s only trigger one refresh) calls `_performRefresh()`, which POSTs `{ "refreshToken": ... }` to `${ApiConfig.baseUrl}/auth/login` (⚠️ see Known Gaps — this reuses the login endpoint rather than a dedicated refresh endpoint), saves the new tokens, and replays the original request once with `extra['retried'] = true` to prevent infinite retry loops.
- **UI personalization** — `Dashboard_Controller`, `drawer.dart`, and `profile_c.dart` all call `TokenDecoder.getUserName()` / `getRole()` / `getFullName()` / `getEmail()` / `getMobile()` to populate the greeting, drawer header, and profile screen straight from the JWT claims, without a separate "get profile" API call.
- **Logout** — `AuthService.logout()` calls `TokenStorage.clearAll()` (wipes both tokens) and also clears cached `android_id` / `sim_phone_number` from `SharedPreferences`, so re-login re-collects fresh device fingerprint data.

## 4. Known gaps / inconsistencies (accurate as of this doc, worth fixing if you touch this area)

- **Two `TokenStorage` classes exist**: the real one is `lib/features/authentication/services/token_store.dart` (keys `access_token` / `refresh_token`) — this is what `auth.dart`, `dio_client.dart`, and `TokenDecoder` all import. A second, unused `lib/core/Services/token_store.dart` exists with different key names (`auth_token`, but its `getToken()` actually reads `accessToken`) — it's dead code that isn't imported anywhere in the active flow.
- **Duplicate/inconsistent raw write**: `AuthService.login()` writes the access token to *both* `TokenStorage` (key `access_token`) *and* a raw `SharedPreferences` key `accessToken` directly. Only the `TokenStorage` copy is ever read back by the interceptor/decoder; the raw `accessToken` write appears to be legacy and unused.
- **Refresh endpoint reuses `/auth/login`** in `dio_client.dart`'s `_performRefresh()`, sending `{"refreshToken": ...}` instead of username/password. This only works if the backend's login endpoint is written to also accept a refresh-token payload — confirm with backend docs if refresh ever misbehaves.
- **Role-based routing is not wired up yet**: `AuthController.loadRole()` reads `SharedPreferences["roles"]`, and `RoleMiddleware` / `route.dart` (`routeForRole`, `Routes.DISTRICT_ENGINEER` / `BLOCK_ENGINEER`) exist to redirect by role — but nothing in the current login flow ever writes the `"roles"` key or calls `AuthController.setRole()`. `LoginPage` navigates straight to `Dashboard_Screen()` via `Get.off()`, bypassing the middleware entirely. Role display in the UI currently comes only from `TokenDecoder.getRole()` reading the JWT directly, not from `AuthController`.
