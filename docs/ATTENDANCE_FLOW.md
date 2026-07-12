# Attendance Flow & Location Tagging

## 1. Attendance screen flow

```
AttendanceTrackingScreen (Attandence_UI.dart)
  -> Get.put/find AttendanceController
  -> onInit(): fetchTodayLog() + _startTimer()

LiveLocationWidgets (attandenceLocation.dart)
  -> reads current GPS position + reverse-geocoded address
  -> reports back via controller.updateLocation(AttendanceLocationData)

User taps CHECK IN / CHECK OUT
  -> AttendanceController.handleCheckIn() / handleCheckOut()
  -> AttendanceService.postAttendance(action, loc)
  -> POST {baseUrl}/attendance/mark_attendance
  -> on success: fetchTodayLog() re-pulls the day's state from the backend
```

### `AttendanceController` (lib/Widgets/Attandence/Attandence_Page/Attandence_Controller.dart)

- Holds one reactive `AttendanceRecord` (`attendanceRecord.obs`) representing **today only** — check-in time, check-out time, `attendanceStatus`, `locationType`.
- `onInit()` calls `fetchTodayLog()` (GET the current day's record from the backend) and starts a 1-second `Timer` that recomputes `elapsedTime` while `isCheckedIn` is true.
- `canCheckInToday` is simply `checkOutTime == null` — once checked out for the day, check-in is blocked client-side until the backend record resets.
- `handleCheckIn()` / `handleCheckOut()` both guard on `_isSending`, require `lastLocation` to already be populated (i.e. `LiveLocationWidgets` must have resolved a GPS fix first), call `AttendanceService.postAttendance()`, and re-fetch on success rather than optimistically updating local state.

### `AttendanceService` (Attandence_Service.dart)

- `postAttendance()` POSTs to `/attendance/mark_attendance` using the raw `http` package (not the shared `Dio` client) with the Bearer token attached manually via `TokenStorage.getToken()`.
- Payload sent:
  ```json
  {
    "myLatitude": "12.34567",
    "myLongitude": "77.65432",
    "isMock": "false",
    "address": "...",
    "accuracy": "8.42",
    "type": "CHECK-IN"
  }
  ```
- `getTodayAttendance()` GETs `/attendance/today` and parses it into `AttendanceRecord.fromJson()`.

### Live location + mock detection actually used

`LiveLocationWidgets` (`features/Location_Get&Finde_Mock/attandenceLocation.dart`) is the widget wired into the attendance screen. It:
1. Requests location permission, gets a one-shot `Geolocator.getCurrentPosition()` fix.
2. Reverse-geocodes it to a street address.
3. Reports `AttendanceLocationData(latitude, longitude, accuracy, isMock: pos.isMocked, address)` back to the controller.

The **only** anti-spoof signal actually flowing into a check-in/check-out call is Geolocator's own `Position.isMocked` flag — see Known Gaps below for the fuller `detect_fake_location` package that exists in the codebase but isn't wired into this screen.

## 2. Location tagging flow

`TagLocationPage` (`lib/features/Tag Location/Tag_Location_Logic.dart`) is a **separate, one-time setup screen** — not part of daily check-in/out — where a user "tags" their assigned office location once, for backend approval.

```
TagLocationPage.initState()
  -> fetchTagInfo()          // GET {baseUrl}/attendance/getlocationtaginfo
       reads: taggedLatitude, taggedLongitude, approved, tagged

User taps "TAG CURRENT LOCATION" (disabled once approved)
  -> _tagLocation()
       -> _determinePosition()      // Geolocator.getCurrentPosition(desiredAccuracy: best)
       -> _reverseGeocode(lat, lng) // geocoding -> "name, street, locality, postalCode, country"
       -> PersistentDeviceIdService.getPersistentDeviceId()
       -> LocationService.sendLocationTag(...)
            -> POST {baseUrl}/attendance/setlocationtag
```

Tag-location payload (note: this one **does** include the device ID, unlike the check-in/out payload):
```json
{
  "myLatitude": "12.34567",
  "myLongitude": "77.65432",
  "isMock": "false",
  "address": "...",
  "accuracy": "6.10",
  "buildNumber": "<persistent device id>",
  "type": ""
}
```

The screen shows three states pulled straight from `getlocationtaginfo`: whether a location has been **tagged** (`userTagged`), whether it's been **approved** by someone on the backend (`approved`), and the tagged lat/long. Once `approved == true` the "tag" action is disabled (button reads "ALREADY VERIFIED").

### What "persistent device ID" actually is

`PersistentDeviceIdService.getPersistentDeviceId()` (`core/Services/Android_id_get.dart`) is **not** a real hardware/Android ID — it's a random string (`timestamp_random_random`) generated once and cached in a small local SQLite table (`device_cache.db`), so it survives app restarts but is not tied to the physical device the way `ANDROID_ID` would be. It's also **Android-only**: it returns `null` on iOS, so `buildNumber` is always empty in tag/login/history calls made from an iPhone.

## 3. Attendance history — two parallel systems

There are **two independent history mechanisms** in this codebase, using two different `AttendanceHistoryRecord` models with two different `RecordStatus` enums:

| | Local (SQLite) | Backend-driven (Calendar) |
|---|---|---|
| File | `attendance_db.dart` + `attendance_history_record.dart` | `AttandencePastRecord.dart` |
| Storage | On-device `attendance.db` table | Fetched live from `/attendance/bymonth` |
| `RecordStatus` values | `complete`, `incomplete` | `present`, `absent`, `late`, `leave`, `weekOff` |
| Used by | `DashboardController.loadAttendanceStats()` (reads only) | `PastRecordsScreen` — the actual "View Past Records" UI, rendered as a `SfCalendar` month view with day-cell status coloring and a tap-to-expand list |
| Written by | Nothing in the active flow (see Known Gaps) | N/A — read-only, sourced from backend |

`PastRecordsScreen` is what users actually see when they tap "View Past Records" from the attendance screen. It fetches the current and previous month in parallel, buckets records by day for the calendar, and color-codes each day (green = present, red = absent, amber = late, blue = leave, grey = week off / Sunday).

## 4. Known gaps / inconsistencies (accurate as of this doc)

- **The local SQLite attendance log is write-less.** `AttendanceDb.instance.checkIn()` / `.checkOut()` exist and would insert/update rows in `attendance.db`, but nothing in the current `AttendanceController` calls them — only `DashboardController.loadAttendanceStats()` reads from it. In practice this means the dashboard's "total attendance" stat (`totalAttendance`) will always resolve to `0`, since the table is never populated.
- **Check-in/out payload is missing the device ID.** `AttendanceService.postAttendance()` sends `myLatitude/myLongitude/isMock/address/accuracy/type` but no `buildNumber`, unlike `LocationService.sendLocationTag()` which does include it. If the backend uses `buildNumber` to correlate a check-in with a known/approved device, that correlation currently only happens at location-tagging time, not at every check-in/out.
- **A more thorough fake-GPS detector exists but is disconnected.** `locationservice.dart` defines `LiveLocationWidget` (singular), which actually calls `DetectFakeLocation().detectFakeLocation()` from the `detect_fake_location` package. It is not referenced anywhere in the active navigation graph — the screen actually shown during check-in (`LiveLocationWidgets`, plural, in `attandenceLocation.dart`) only relies on Geolocator's built-in `Position.isMocked`.
- **Two unrelated `AttendanceHistoryRecord`/`RecordStatus` pairs** (see the table above) live in different files with the same class name but incompatible shapes — easy to import the wrong one by mistake since both are named identically.
- **`PersistentDeviceIdService` device ID is app-generated, not hardware-derived,** and resolves to `null` on iOS — worth knowing before relying on it for device-uniqueness guarantees in anti-fraud logic.
