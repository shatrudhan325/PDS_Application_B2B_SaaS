# Mock / Fake Location Detection — How It Actually Works

## 1. Why this exists

The whole point of the attendance feature is that a check-in/check-out proves the field engineer was physically at a real GPS location — not one faked by a location-spoofing app or Android's Developer Options "mock location" setting. Every location reading captured by the app carries a boolean `isMock` flag alongside its coordinates, sent to the backend on both attendance actions and location tagging. **What that flag actually is, and how much of the codebase's spoofing-detection machinery is actually reachable, is less obvious than it looks — this doc traces the real path.**

## 2. The signal that is actually used today

There is exactly **one** live signal feeding `isMock` in both places it's sent: `Position.isMocked`, a boolean the `geolocator` plugin reads directly from the OS (Android's `Location.isFromMockProvider()` / the iOS equivalent). It's `true` when the position came from a location provider the OS itself flags as mock/simulated — e.g. Developer Options → "Select mock location app", or a GPX-injecting testing tool.

```
Geolocator.getCurrentPosition()
  -> Position { latitude, longitude, accuracy, isMocked, ... }
  -> AttendanceLocationData(isMock: pos.isMocked, ...)
  -> sent as "isMock": "true" | "false" in the request body
```

Two call sites read and forward this flag:

| Screen | Widget/method | Where `isMock` goes |
|---|---|---|
| Attendance check-in/out | `LiveLocationWidgets._initLocation()` (`features/Location_Get&Finde_Mock/attandenceLocation.dart:76-83`) | `AttendanceService.postAttendance()` → `POST /attendance/mark_attendance` |
| Location tagging | `TagLocationPage._tagLocation()` (`features/Tag Location/Tag_Location_Logic.dart:157`) | `LocationService.sendLocationTag()` → `POST /attendance/setlocationtag` |

## 3. Enforcement is entirely server-side, today

Nothing in the current Flutter code **blocks** a check-in, check-out, or location tag when `isMocked` is `true`. The app captures the flag and ships it — it's the backend's job to decide whether a mocked reading is rejected, flagged for review, or silently accepted. There is no client-side dialog, warning, or disabled button tied to a detected mock location anywhere in the active flow.

```
User taps CHECK IN
  -> lastLocation (already captured, isMock may be true or false)
  -> handleCheckIn() sends it regardless of isMock's value
  -> backend decides what to do with a mocked reading
```

## 4. Machinery that exists in the codebase but is not wired in

This is the part worth knowing before assuming the app is "checking for fake GPS" more thoroughly than it is:

- **`detect_fake_location` (pubspec, `^2.3.0`)** is a real dependency, and there's a whole widget built around it — `LiveLocationWidget` (singular class name) in `features/Location_Get&Finde_Mock/locationservice.dart`. It calls `DetectFakeLocation().detectFakeLocation(ignoreExternalAccessory: true)`, which does a broader spoofing check than `Position.isMocked` alone (this package's underlying native check typically also looks at installed mock-location apps and related signals). **This widget is never instantiated anywhere** — grepping the codebase for `LiveLocationWidget` only turns up its own definition. The screen actually shown during check-in is the differently-named `LiveLocationWidgets` (plural), which does not import or use this package at all.
- **`TokenDecoder.getMockAllowed()`** (`features/authentication/services/token_Decoder.dart:80-84`) reads a `mock` claim off the JWT and returns `true` only if it's exactly boolean `true` — clearly meant to let specific accounts (QA/testing?) bypass mock-location restrictions. **Nothing calls this method.** It's exported and ready to use, but no controller currently reads it, so even a token with `mock: true` has no observable effect anywhere in the app today.
- **`antifakegps: ^0.0.2`** is commented out in `pubspec.yaml` (line 66) — an earlier alternative to `detect_fake_location` that was tried and abandoned in favor of it.

## 5. Net picture

| Layer | Status |
|---|---|
| Capture `isMocked` from Geolocator | **Active** — the only signal actually flowing to the backend |
| Send `isMock` on check-in/out and tag-location | **Active** |
| Client-side blocking on detected mock location | **Not implemented** — server-side only |
| `detect_fake_location` deeper spoof check (`LiveLocationWidget`) | **Built, not wired in** — dead code |
| Per-user "mock allowed" override from JWT (`getMockAllowed()`) | **Built, not wired in** — dead code |
| `antifakegps` package | **Abandoned** — commented out |

If you're asked to "strengthen" fake-GPS detection, the fastest real improvement is not adding a new package — it's wiring the two pieces that already exist: swap (or supplement) `Position.isMocked` with `DetectFakeLocation().detectFakeLocation()` inside `LiveLocationWidgets`, and decide where `TokenDecoder.getMockAllowed()` should actually be consulted (e.g. skip the mock check entirely for accounts flagged `mock: true`). An earlier version of `AttendanceController` had an `isMockAllowedFromToken` field wired to this exact getter before the controller was rewritten — worth checking that old logic (`git log -p` on `Attandence_Controller.dart`) if reviving this.
