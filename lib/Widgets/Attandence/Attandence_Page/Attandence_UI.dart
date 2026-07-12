import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pds_app/Widgets/Attandence/Attandence_History/AttandencePastRecord.dart';
import 'package:pds_app/Widgets/Attandence/Attandence_Page/Attandence_Controller.dart';
import 'package:pds_app/Widgets/Attandence/Attandence_Page/Attandence_Model.dart';
import 'package:pds_app/features/Location_Get&Finde_Mock/attandenceLocation.dart';

class AttendanceTrackingScreen extends StatelessWidget {
  const AttendanceTrackingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AttendanceController controller =
        Get.isRegistered<AttendanceController>()
        ? Get.find<AttendanceController>()
        : Get.put(AttendanceController());

    /// Device dimensions for responsive UI scaling.
    final double h = Get.height;
    final double w = Get.width;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A57D8),
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: Color.fromARGB(255, 251, 251, 251),
          ),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'Daily Attendance',
          style: TextStyle(
            fontSize: w * 0.05,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.settings_outlined,
              color: Color.fromARGB(255, 247, 247, 247),
            ),
            onPressed: () => debugPrint('Settings clicked'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(w * 0.045),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// 1. Location Card: Shows live coordinates and address.
            _buildLocationCard(controller, h, w),

            SizedBox(height: h * 0.02),

            /// 2. Primary Action Card: Contains the Check-In/Check-Out button.
            /// Wrapped in Obx to update automatically when the status changes.
            Obx(() => _buildPrimaryActionCard(controller, h, w)),

            SizedBox(height: h * 0.03),

            /// 3. Section Title for the history log.
            _buildSectionTitle("Today's Log", w),

            SizedBox(height: h * 0.015),

            /// 4. Log History Card: Shows specific times and total hours.
            Obx(() => _buildLogHistoryCard(controller, h, w)),

            SizedBox(height: h * 0.03),

            /// 5. Footer: Navigation to past records.
            Center(
              child: TextButton(
                onPressed: () async {
                  debugPrint('View Past Records clicked');
                  await Get.to(() => const PastRecordsScreen());
                },
                child: Text(
                  'View Past Records',
                  style: TextStyle(
                    fontSize: w * 0.042,
                    color: const Color(0xFF007BFF),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            SizedBox(height: h * 0.02),
          ],
        ),
      ),
    );
  }

  /// Builds a card that displays live location. It is collapsible to save space.
  Widget _buildLocationCard(
    AttendanceController controller,
    double h,
    double w,
  ) {
    return Obx(() {
      final expanded = controller.isLocationExpanded.value;

      return AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.all(w * 0.03),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(w * 0.030),
          gradient: const LinearGradient(
            colors: [Color(0xFF4285F3), Color(0xFF1967D2)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            /// Header of the location card.
            InkWell(
              onTap: () => controller.isLocationExpanded.toggle(),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Live Location",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: w * 0.05,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: Colors.white,
                    size: w * 0.075,
                  ),
                ],
              ),
            ),
            SizedBox(height: h * 0.0001),

            /// The collapsible part containing the location coordinates/address.
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 100),
              crossFadeState: expanded
                  ? CrossFadeState.showFirst
                  : CrossFadeState.showSecond,
              firstChild: SizedBox(
                height: h * 0.22,
                child: LiveLocationWidgets(
                  onLocationUpdate: controller.updateLocation,
                ),
              ),
              secondChild: const SizedBox.shrink(),
            ),
          ],
        ),
      );
    });
  }

  /// Builds the main action area (Check-In/Out) with reactive state handling.
  Widget _buildPrimaryActionCard(
    AttendanceController controller,
    double h,
    double w,
  ) {
    final record = controller.attendanceRecord.value;
    final bool isCheckedIn = record.isCheckedIn;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: EdgeInsets.all(w * 0.05),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(w * 0.035),
        gradient: LinearGradient(
          colors: isCheckedIn
              ? [const Color(0xFF1A57D8), const Color(0xFF1A57D8)]
              : [const Color(0xFF4285F4), const Color(0xFF1967D2)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isCheckedIn ? Icons.work_history : Icons.timer_outlined,
                color: Colors.white,
                size: w * 0.06,
              ),
              SizedBox(width: w * 0.03),
              Expanded(
                child: Text(
                  isCheckedIn ? 'Work in Progress' : 'Ready to Start',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: w * 0.048,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: h * 0.01),
          Text(
            isCheckedIn
                ? 'Checked in at ${AttendanceRecord.formatTime(record.checkInTime)}'
                : 'Tap the button to log your attendance.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: w * 0.038,
            ),
          ),
          SizedBox(height: h * 0.03),

          /// Button: Switches between Check-In and Check-Out.
          SizedBox(
            width: double.infinity,
            height: h * 0.065,
            child: Obx(() {
              return ElevatedButton(
                onPressed: controller.isSending
                    ? null // Disable button while a request is in progress.
                    : isCheckedIn
                    ? () {
                        /// Show confirmation dialog before checking out.
                        Get.defaultDialog(
                          title: 'Confirm Check Out',
                          middleText: 'Are you sure you want to check out?',
                          textConfirm: 'Yes',
                          textCancel: 'No',
                          onConfirm: () {
                            Get.back();
                            controller.handleCheckOut();
                          },
                        );
                      }
                    : controller.handleCheckIn,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isCheckedIn
                      ? const Color(0xFFDC3545)
                      : Colors.white,
                  foregroundColor: isCheckedIn
                      ? Colors.white
                      : const Color(0xFF1967D2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(w * 0.02),
                  ),
                  elevation: 4,
                ),
                child: controller.isSending
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(width: 12),
                          Text('Processing...', style: TextStyle(fontSize: 16)),
                        ],
                      )
                    : Text(
                        isCheckedIn ? 'CHECK OUT' : 'CHECK IN',
                        style: TextStyle(
                          fontSize: w * 0.045,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
              );
            }),
          ),
        ],
      ),
    );
  }

  /// Small helper widget for section headers.
  Widget _buildSectionTitle(String title, double w) {
    return Row(
      children: [
        const Icon(
          Icons.description_outlined,
          color: Color(0xFF717182),
          size: 20,
        ),
        SizedBox(width: w * 0.02),
        Text(
          title,
          style: TextStyle(
            fontSize: w * 0.045,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF030213),
          ),
        ),
      ],
    );
  }

  /// Builds the summary list of today's attendance entries.
  Widget _buildLogHistoryCard(
    AttendanceController controller,
    double h,
    double w,
  ) {
    final record = controller.attendanceRecord.value;
    final hasCheckedIn = record.checkInTime != null;
    final hasCheckedOut = record.checkOutTime != null;
    final isOngoing = record.isCheckedIn;

    return Card(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(w * 0.024),
      ),
      child: Padding(
        padding: EdgeInsets.all(w * 0.05),
        child: Column(
          children: [
            /// LogEntryItem for Check-in.
            LogEntryItem(
              icon: hasCheckedIn ? Icons.check_circle : Icons.access_time,
              iconColor: hasCheckedIn
                  ? const Color(0xFF28A745)
                  : const Color(0xFF717182),
              backgroundColor: hasCheckedIn
                  ? const Color(0xFFEFF8F2)
                  : const Color(0xFFECECF0),
              label: 'Check-in',
              value: AttendanceRecord.formatTime(record.checkInTime),
              valueColor: hasCheckedIn
                  ? const Color(0xFF030213)
                  : const Color(0xFF717182),
              statusLabel: hasCheckedIn ? 'Logged' : null,
              statusBackgroundColor: const Color(0xFF28A745).withOpacity(0.1),
              statusTextColor: const Color(0xFF28A745),
            ),
            const Divider(color: Color(0xFFECECF0), height: 30),

            /// LogEntryItem for Check-out.
            LogEntryItem(
              icon: hasCheckedOut ? Icons.cancel : Icons.access_time,
              iconColor: hasCheckedOut
                  ? const Color(0xFFDC3545)
                  : (isOngoing
                        ? const Color(0xFFFFC107)
                        : const Color(0xFF717182)),
              backgroundColor: hasCheckedOut
                  ? const Color(0xFFFCECEC)
                  : const Color(0xFFECECF0),
              label: 'Check-out',
              value: hasCheckedOut
                  ? AttendanceRecord.formatTime(record.checkOutTime)
                  : (isOngoing ? 'Ongoing...' : '—'),
              valueColor: hasCheckedOut
                  ? const Color(0xFF030213)
                  : (isOngoing
                        ? const Color(0xFFFFC107)
                        : const Color(0xFF717182)),
              statusLabel: hasCheckedOut ? 'Logged' : null,
              statusBackgroundColor: const Color(0xFFDC3545).withOpacity(0.1),
              statusTextColor: const Color(0xFFDC3545),
            ),
            const Divider(color: Color(0xFFECECF0), height: 30),

            /// LogEntryItem for Total working hours calculated by the controller.
            Obx(
              () => LogEntryItem(
                icon: Icons.access_time,
                iconColor: const Color(0xFF007BFF),
                backgroundColor: const Color(0xFFEAF2FF),
                label: 'Total Hours',
                value: controller.elapsedTime.value,
                valueColor: const Color(0xFF030213),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- HELPER WIDGET ---
class LogEntryItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final String label;
  final String value;
  final Color valueColor;
  final String? statusLabel;
  final Color? statusBackgroundColor;
  final Color? statusTextColor;

  const LogEntryItem({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    required this.label,
    required this.value,
    required this.valueColor,
    this.statusLabel,
    this.statusBackgroundColor,
    this.statusTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF717182),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: valueColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (statusLabel != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: statusBackgroundColor ?? Colors.grey.shade200,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              statusLabel!,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: statusTextColor ?? Colors.black,
              ),
            ),
          ),
      ],
    );
  }
}
