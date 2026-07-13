import 'package:equatable/equatable.dart';

/// One row from GET /v1/w/leave/getallleaves.
class LeaveRequest extends Equatable {
  const LeaveRequest({
    required this.id,
    required this.employeeName,
    required this.startDate,
    required this.endDate,
    required this.leaveRequestType,
    required this.reason,
    required this.leaveStatus,
    this.block,
    this.district,
    this.state,
    this.approvedBy,
    this.approvedOn,
  });

  final int id;
  final String employeeName;
  final DateTime startDate;
  final DateTime? endDate;
  final String leaveRequestType;
  final String reason;
  final String leaveStatus;
  final String? block;
  final String? district;
  final String? state;
  final String? approvedBy;
  final DateTime? approvedOn;

  bool get isPending => leaveStatus.toUpperCase() == 'PENDING';

  LeaveRequest withStatus(String status) => LeaveRequest(
        id: id,
        employeeName: employeeName,
        startDate: startDate,
        endDate: endDate,
        leaveRequestType: leaveRequestType,
        reason: reason,
        leaveStatus: status,
        block: block,
        district: district,
        state: state,
        approvedBy: approvedBy,
        approvedOn: approvedOn,
      );

  factory LeaveRequest.fromJson(Map<String, dynamic> json) {
    return LeaveRequest(
      id: (json['id'] as num).toInt(),
      employeeName: (json['name'] as String?) ?? 'Unknown Employee',
      startDate: DateTime.tryParse(json['startDate']?.toString() ?? '') ??
          DateTime.now(),
      endDate: DateTime.tryParse(json['endDate']?.toString() ?? ''),
      leaveRequestType: (json['leaveRequestType'] as String?) ?? '-',
      reason: (json['reason'] as String?) ?? '',
      leaveStatus: (json['leaveStatus'] as String?) ?? 'PENDING',
      block: json['block'] as String?,
      district: json['district'] as String?,
      state: json['state'] as String?,
      approvedBy: json['approvedBy'] as String?,
      approvedOn: DateTime.tryParse(json['approvedOn']?.toString() ?? ''),
    );
  }

  @override
  List<Object?> get props => [
        id, employeeName, startDate, endDate, leaveRequestType,
        reason, leaveStatus, block, district, state, approvedBy, approvedOn,
      ];
}
