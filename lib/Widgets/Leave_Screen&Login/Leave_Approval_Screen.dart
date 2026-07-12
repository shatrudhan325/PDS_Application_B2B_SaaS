import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:pds_app/core/apiConfig/config.dart';
import 'package:pds_app/core/constants/error_popup.dart';
import 'package:pds_app/features/authentication/services/dio_client.dart';

// 1. DATA MODEL — one row from GET /v1/w/leave/getallleaves
class PendingLeave {
  final int id;
  final String employeeName;
  final DateTime startDate;
  final DateTime? endDate;
  final String leaveRequestType;
  final String reason;
  String leaveStatus;
  final String? block;
  final String? district;
  final String? state;

  PendingLeave({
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
  });

  factory PendingLeave.fromJson(Map<String, dynamic> json) {
    return PendingLeave(
      id: (json['id'] as num).toInt(),
      employeeName: (json['name'] as String?) ?? 'Unknown Employee',
      startDate:
          DateTime.tryParse(json['startDate']?.toString() ?? '') ??
              DateTime.now(),
      endDate: DateTime.tryParse(json['endDate']?.toString() ?? ''),
      leaveRequestType: (json['leaveRequestType'] as String?) ?? '-',
      reason: (json['reason'] as String?) ?? '',
      leaveStatus: (json['leaveStatus'] as String?) ?? 'PENDING',
      block: json['block'] as String?,
      district: json['district'] as String?,
      state: json['state'] as String?,
    );
  }

  bool get isPending => leaveStatus.toUpperCase() == 'PENDING';
}

// 2. CONTROLLER
class LeaveApprovalController extends GetxController {
  final RxList<PendingLeave> leaves = <PendingLeave>[].obs;
  final RxBool isLoading = false.obs;
  final RxnString errorMessage = RxnString();
  final RxnInt processingId = RxnInt();

  Future<void> loadLeaves() async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final response = await DioClient().dio.get(
        '${ApiConfig.webBaseUrl}/leave/getallleaves',
      );
      final data = response.data;
      final list = data is List ? data : <dynamic>[];
      final parsed = list
          .whereType<Map<String, dynamic>>()
          .map(PendingLeave.fromJson)
          .toList()
        // Pending requests first, then newest start date first.
        ..sort((a, b) {
          if (a.isPending != b.isPending) return a.isPending ? -1 : 1;
          return b.startDate.compareTo(a.startDate);
        });
      leaves.assignAll(parsed);
    } on DioException catch (e) {
      // Backend returns 404 (not 200 + []) when there are zero leave
      // requests in the caller's scope — treat as an empty list.
      if (e.response?.statusCode == 404) {
        leaves.clear();
      } else if (e.response?.statusCode == 403 ||
          (e.response?.statusCode == 500 &&
              e.response?.data.toString().trim() ==
                  'An unexpected error occurred')) {
        // 500-with-generic-body is how a failed role check comes back today.
        errorMessage.value =
            'You may not have permission to view leave approvals.';
      } else {
        errorMessage.value = "Couldn't load leave requests.";
      }
    } catch (_) {
      errorMessage.value = "Couldn't load leave requests.";
    } finally {
      isLoading.value = false;
    }
  }

  /// POST /v1/w/leave/approveleave {id, leaveStatus, leaveType}
  Future<bool> decide(PendingLeave leave, String status,
      {String leaveType = 'PAID'}) async {
    processingId.value = leave.id;
    try {
      await DioClient().dio.post(
        '${ApiConfig.webBaseUrl}/leave/approveleave',
        data: {'id': leave.id, 'leaveStatus': status, 'leaveType': leaveType},
      );
      leave.leaveStatus = status;
      leaves.refresh();
      return true;
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      final body = e.response?.data.toString().trim() ?? '';
      if (code == 403 ||
          (code == 500 && body == 'An unexpected error occurred')) {
        errorMessage.value =
            'You are not allowed to approve or reject this request.';
      } else {
        errorMessage.value = 'Request failed. Please try again.';
      }
      return false;
    } finally {
      processingId.value = null;
    }
  }
}

// 3. SCREEN
class LeaveApprovalScreen extends StatelessWidget {
  /// Leave id from a tapped notification — that card gets highlighted.
  final int? highlightLeaveId;

  LeaveApprovalScreen({super.key, this.highlightLeaveId});

  final LeaveApprovalController controller =
      Get.isRegistered<LeaveApprovalController>()
          ? Get.find<LeaveApprovalController>()
          : Get.put(LeaveApprovalController());

  static const Color kBlue = Color(0xFF1A57D8);

  @override
  Widget build(BuildContext context) {
    controller.loadLeaves();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F9),
      appBar: AppBar(
        title: const Text('Leave Approvals'),
        backgroundColor: kBlue,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.leaves.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.errorMessage.value != null &&
            controller.leaves.isEmpty) {
          return _message(
            Icons.lock_outline,
            controller.errorMessage.value!,
          );
        }
        if (controller.leaves.isEmpty) {
          return _message(
            Icons.check_circle_outline,
            'No leave requests to review.',
          );
        }
        return RefreshIndicator(
          onRefresh: controller.loadLeaves,
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: controller.leaves.length,
            itemBuilder: (context, index) {
              final leave = controller.leaves[index];
              return _LeaveCard(
                leave: leave,
                highlighted: leave.id == highlightLeaveId,
                processing: controller.processingId.value == leave.id,
                onDecision: (status) => _confirmAndDecide(leave, status),
              );
            },
          ),
        );
      }),
    );
  }

  Widget _message(IconData icon, String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: const Color(0xFFBDBDBD)),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF666666)),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: controller.loadLeaves,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmAndDecide(PendingLeave leave, String status) async {
    final approving = status == 'APPROVED';
    final accent = approving ? kBlue : const Color(0xFFA13D3D);
    String leaveType = 'PAID';

    final width = Get.width;
    final height = Get.height;
    final scale = Get.textScaleFactor;

    final dates =
        leave.endDate == null || leave.endDate == leave.startDate
        ? DateFormat('d MMM y').format(leave.startDate)
        : '${DateFormat('d MMM y').format(leave.startDate)} – ${DateFormat('d MMM y').format(leave.endDate!)}';

    final confirmed = await Get.dialog<bool>(
      Dialog(
        insetPadding: EdgeInsets.symmetric(
          horizontal: width * 0.08,
          vertical: height * 0.05,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        backgroundColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: EdgeInsets.all(width * 0.05),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 18,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Icon badge
                  Container(
                    height: width * 0.18,
                    width: width * 0.18,
                    constraints: const BoxConstraints(
                      maxHeight: 80,
                      maxWidth: 80,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      approving
                          ? Icons.event_available_rounded
                          : Icons.event_busy_rounded,
                      color: accent,
                      size: width * 0.09,
                    ),
                  ),
                  SizedBox(height: height * 0.02),
                  Text(
                    approving ? 'Approve Leave' : 'Reject Leave',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20 * scale,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                    ),
                  ),
                  SizedBox(height: height * 0.01),
                  Text(
                    approving
                        ? 'Confirm you want to approve this leave request.'
                        : 'Confirm you want to reject this leave request.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14.5 * scale,
                      color: Colors.black54,
                      height: 1.4,
                    ),
                  ),
                  SizedBox(height: height * 0.025),

                  // Info box — employee, type, dates, reason
                  Container(
                    padding: EdgeInsets.all(width * 0.04),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      children: [
                        _infoRow(
                          Icons.person,
                          leave.employeeName,
                          scale,
                          bold: true,
                        ),
                        SizedBox(height: height * 0.01),
                        Divider(color: Colors.grey.shade300, height: 1),
                        SizedBox(height: height * 0.01),
                        _infoRow(
                          Icons.category_outlined,
                          leave.leaveRequestType,
                          scale,
                        ),
                        SizedBox(height: height * 0.01),
                        _infoRow(Icons.calendar_today_rounded, dates, scale),
                        if (leave.reason.isNotEmpty) ...[
                          SizedBox(height: height * 0.01),
                          _infoRow(
                            Icons.notes_rounded,
                            leave.reason,
                            scale,
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Paid / Unpaid selector (approve only)
                  if (approving) ...[
                    SizedBox(height: height * 0.02),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Leave type',
                        style: TextStyle(
                          fontSize: 13 * scale,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                    SizedBox(height: height * 0.01),
                    StatefulBuilder(
                      builder: (context, setState) => Row(
                        children: [
                          _typePill(
                            'Paid',
                            leaveType == 'PAID',
                            accent,
                            scale,
                            () => setState(() => leaveType = 'PAID'),
                          ),
                          const SizedBox(width: 10),
                          _typePill(
                            'Unpaid',
                            leaveType == 'UNPAID',
                            accent,
                            scale,
                            () => setState(() => leaveType = 'UNPAID'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  SizedBox(height: height * 0.03),

                  // Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Get.back(result: false),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.grey.shade700,
                            side: BorderSide(color: Colors.grey.shade300),
                            padding: EdgeInsets.symmetric(
                              vertical: height * 0.018,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            'Cancel',
                            style: TextStyle(
                              fontSize: 16 * scale,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => Get.back(result: true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accent,
                            padding: EdgeInsets.symmetric(
                              vertical: height * 0.018,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            approving ? 'Approve' : 'Reject',
                            style: TextStyle(
                              fontSize: 16 * scale,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      barrierDismissible: true,
    );

    if (confirmed != true) return;
    final ok = await controller.decide(leave, status, leaveType: leaveType);
    if (ok) {
      AppPopup.success(
        title: approving ? 'Approved' : 'Rejected',
        message:
            'Leave ${approving ? 'approved' : 'rejected'} for ${leave.employeeName}.',
      );
    } else {
      AppPopup.error(
        message: controller.errorMessage.value ?? 'Request failed.',
      );
    }
  }

  Widget _infoRow(IconData icon, String text, double scale,
      {bool bold = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade600),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13 * scale,
              fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
              color: Colors.grey.shade700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _typePill(String label, bool selected, Color accent, double scale,
      VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.12) : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: selected ? accent : Colors.grey.shade300,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5 * scale,
            fontWeight: FontWeight.w600,
            color: selected ? accent : Colors.grey.shade600,
          ),
        ),
      ),
    );
  }
}

class _LeaveCard extends StatelessWidget {
  final PendingLeave leave;
  final bool highlighted;
  final bool processing;
  final void Function(String status) onDecision;

  const _LeaveCard({
    required this.leave,
    required this.highlighted,
    required this.processing,
    required this.onDecision,
  });

  @override
  Widget build(BuildContext context) {
    final dates = leave.endDate == null ||
            leave.endDate == leave.startDate
        ? DateFormat('d MMM y').format(leave.startDate)
        : '${DateFormat('d MMM').format(leave.startDate)} – ${DateFormat('d MMM y').format(leave.endDate!)}';
    final region = [leave.block, leave.district, leave.state]
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .join(', ');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: highlighted
            ? Border.all(color: LeaveApprovalScreen.kBlue, width: 2)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  leave.employeeName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _StatusChip(status: leave.leaveStatus),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${leave.leaveRequestType} · $dates',
            style: const TextStyle(fontSize: 13, color: Color(0xFF444444)),
          ),
          if (region.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              region,
              style: const TextStyle(fontSize: 12, color: Color(0xFF888888)),
            ),
          ],
          if (leave.reason.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              leave.reason,
              style: const TextStyle(fontSize: 13, color: Color(0xFF666666)),
            ),
          ],
          if (leave.isPending) ...[
            const SizedBox(height: 12),
            processing
                ? const Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                  )
                : Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: LeaveApprovalScreen.kBlue,
                          ),
                          onPressed: () => onDecision('APPROVED'),
                          child: const Text('Approve'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red.shade700,
                            side: BorderSide(color: Colors.red.shade700),
                          ),
                          onPressed: () => onDecision('REJECTED'),
                          child: const Text('Reject'),
                        ),
                      ),
                    ],
                  ),
          ],
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final s = status.toUpperCase();
    final (bg, fg) = switch (s) {
      'APPROVED' => (const Color(0xFFE3EEE4), const Color(0xFF3F7A4E)),
      'REJECTED' => (const Color(0xFFF2D9D9), const Color(0xFFA13D3D)),
      _ => (const Color(0xFFFDF3D8), const Color(0xFF9A7A1E)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        s,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}
