import 'package:equatable/equatable.dart';

/// Response from GET /v1/m/attendance/getlocationtaginfo.
class LocationTagInfo extends Equatable {
  const LocationTagInfo({
    this.taggedLatitude,
    this.taggedLongitude,
    this.isApproved = false,
    this.isTagged = false,
  });

  final double? taggedLatitude;
  final double? taggedLongitude;
  final bool isApproved;
  final bool isTagged;

  factory LocationTagInfo.fromJson(Map<String, dynamic> json) {
    double? toDouble(Object? v) => (v as num?)?.toDouble();
    // Accept both the documented isApproved/isTagged keys and the legacy
    // approved/tagged fallbacks so behavior can't regress on either shape.
    return LocationTagInfo(
      taggedLatitude: toDouble(json['taggedLatitude']),
      taggedLongitude: toDouble(json['taggedLongitude']),
      isApproved: (json['isApproved'] ?? json['approved'] ?? false) == true,
      isTagged: (json['isTagged'] ?? json['tagged'] ?? false) == true,
    );
  }

  LocationTagInfo copyWith({
    double? taggedLatitude,
    double? taggedLongitude,
    bool? isTagged,
  }) {
    return LocationTagInfo(
      taggedLatitude: taggedLatitude ?? this.taggedLatitude,
      taggedLongitude: taggedLongitude ?? this.taggedLongitude,
      isApproved: isApproved,
      isTagged: isTagged ?? this.isTagged,
    );
  }

  @override
  List<Object?> get props =>
      [taggedLatitude, taggedLongitude, isApproved, isTagged];
}
