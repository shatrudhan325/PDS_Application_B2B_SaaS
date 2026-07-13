/// A resolved GPS fix used for attendance check-in/out and base-location
/// tagging. Produced by the live-location widget, consumed by the
/// attendance repository.
class AttendanceLocationData {
  final double latitude;
  final double longitude;
  final double accuracy;
  final bool isMock;
  final String address;

  AttendanceLocationData({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.isMock,
    required this.address,
  });
}
