// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:intl/intl.dart';
// import 'package:pds_app/Widgets/Attandence/Attandence_Page/Attandence_Controller.dart';
// import 'package:pds_app/Widgets/Attandence/Attandence_Page/Attandence_Model.dart';
// import 'package:pds_app/Widgets/Attandence/Attandence_Page/Attandence_UI.dart';
// import 'package:pds_app/Widgets/dashbordview/Dashboard_Page/Dashboard_Controller.dart';
// // import '../dashboard_controller.dart';
//
// class AttendanceCard extends StatelessWidget {
//   final double scale;
//   final double Function(double) sp;
//   final Color blue;
//   final DashboardController dashboardController;
//   final AttendanceController attendanceController;
//
//   const AttendanceCard({
//     super.key,
//     required this.scale,
//     required this.sp,
//     required this.blue,
//     required this.dashboardController,
//     required this.attendanceController,
//   });
//
//   String _formatDateTime(DateTime t) {
//     return DateFormat.jm().format(t);
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Obx(() {
//       final now = dashboardController.currentDateTime.value;
//       final record = attendanceController.attendanceRecord.value;
//       final hasCheckedOut = record.checkOutTime != null;
//       final bool isCheckedIn = record.isCheckedIn;
//
//       String mainStatus;
//       String subStatus;
//       Color statusColor;
//
//       if (isCheckedIn) {
//         mainStatus = 'Checked In';
//         subStatus =
//             'Since ${AttendanceRecord.formatTime(record.checkInTime)} • ${attendanceController.elapsedTime.value}';
//         statusColor = const Color(0xFF1AAA55);
//       } else if (hasCheckedOut) {
//         mainStatus = 'Checked Out';
//         subStatus = 'At ${AttendanceRecord.formatTime(record.checkOutTime)}';
//         statusColor = Colors.orangeAccent;
//       } else {
//         mainStatus = 'Attendance Not Marked';
//         subStatus = 'Tap Check In to mark your attendance';
//         statusColor = Colors.redAccent;
//       }
//
//       return Container(
//         padding: EdgeInsets.all(16 * scale),
//         decoration: BoxDecoration(
//           color: Colors.white,
//           borderRadius: BorderRadius.circular(16 * scale),
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withOpacity(0.04),
//               blurRadius: 10 * scale,
//               offset: Offset(0, 4 * scale),
//             ),
//           ],
//         ),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Row(
//               children: [
//                 Container(
//                   width: 44 * scale,
//                   height: 44 * scale,
//                   decoration: BoxDecoration(
//                     color: const Color(0xFFF3F4F6),
//                     borderRadius: BorderRadius.circular(12 * scale),
//                   ),
//                   child: Icon(
//                     Icons.access_time,
//                     color: Colors.grey.shade600,
//                     size: 22 * scale,
//                   ),
//                 ),
//                 SizedBox(width: 12 * scale),
//                 Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       'Current Time • ${_formatDateTime(now)}',
//                       style: TextStyle(
//                         fontSize: sp(11),
//                         color: Colors.grey.shade600,
//                       ),
//                     ),
//                     SizedBox(height: 2 * scale),
//                     Text(
//                       mainStatus,
//                       style: TextStyle(
//                         fontSize: sp(18),
//                         fontWeight: FontWeight.w700,
//                         color: const Color(0xFF222222),
//                       ),
//                     ),
//                     SizedBox(height: 4 * scale),
//                     Text(
//                       subStatus,
//                       style: TextStyle(
//                         fontSize: sp(11),
//                         color: Colors.grey.shade600,
//                       ),
//                     ),
//                   ],
//                 ),
//                 const Spacer(),
//                 Text(
//                   isCheckedIn
//                       ? 'Active'
//                       : (hasCheckedOut ? 'Completed' : 'Inactive'),
//                   style: TextStyle(
//                     fontSize: sp(12),
//                     color: statusColor,
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//               ],
//             ),
//             SizedBox(height: 14 * scale),
//             SizedBox(
//               width: double.infinity,
//               height: 46 * scale,
//               child: ElevatedButton.icon(
//                 onPressed: () => Get.to(() => const AttendanceTrackingScreen()),
//                 icon: Icon(
//                   isCheckedIn ? Icons.visibility_rounded : Icons.login_rounded,
//                   size: 20 * scale,
//                   color: Colors.white,
//                 ),
//                 label: Text(
//                   isCheckedIn ? 'View Details' : 'Check In',
//                   style: TextStyle(
//                     fontSize: sp(17),
//                     color: Colors.white,
//                     fontWeight: FontWeight.w700,
//                   ),
//                 ),
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: blue,
//                   elevation: 0,
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(12 * scale),
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       );
//     });
//   }
// }

//updated code
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:pds_app/Widgets/dashbordview/Dashboard_Page/Dashboard_Controller.dart';

import '../../../Attandence/Attandence_Page/Attandence_Controller.dart';
import '../../../Attandence/Attandence_Page/Attandence_Model.dart';
import '../../../Attandence/Attandence_Page/Attandence_UI.dart';

class AttendanceCard extends StatelessWidget {
  final double scale;
  final double Function(double) sp;
  final Color blue;
  final DashboardController dashboardController;
  final AttendanceController attendanceController;

  const AttendanceCard({
    super.key,
    required this.scale,
    required this.sp,
    required this.blue,
    required this.dashboardController,
    required this.attendanceController,
  });

  String _formatDateTime(DateTime t) {
    return DateFormat.jm().format(t);
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final now = dashboardController.currentDateTime.value;
      final record = attendanceController.attendanceRecord.value;

      final bool isCheckedIn = record.isCheckedIn;
      final bool hasCheckedOut = record.checkOutTime != null;

      String mainStatus;
      String subStatus;
      Color statusColor;

      if (isCheckedIn) {
        mainStatus = 'Checked In';
        subStatus =
        'Since ${AttendanceRecord.formatTime(record.checkInTime)} • ${record.elapsedTime}';
        statusColor = const Color(0xFF1AAA55);
      } else if (hasCheckedOut) {
        mainStatus = 'Checked Out';
        subStatus =
        'At ${AttendanceRecord.formatTime(record.checkOutTime)}';
        statusColor = Colors.orangeAccent;
      } else {
        mainStatus = 'Attendance Not Marked';
        subStatus = 'Tap Check In to mark your attendance';
        statusColor = Colors.redAccent;
      }

      return Container(
        padding: EdgeInsets.all(16 * scale),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16 * scale),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10 * scale,
              offset: Offset(0, 4 * scale),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44 * scale,
                  height: 44 * scale,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(12 * scale),
                  ),
                  child: Icon(
                    Icons.access_time,
                    color: Colors.grey.shade600,
                    size: 22 * scale,
                  ),
                ),
                SizedBox(width: 12 * scale),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Current Time • ${_formatDateTime(now)}',
                      style: TextStyle(
                        fontSize: sp(11),
                        color: Colors.grey.shade600,
                      ),
                    ),
                    SizedBox(height: 2 * scale),
                    Text(
                      mainStatus,
                      style: TextStyle(
                        fontSize: sp(18),
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF222222),
                      ),
                    ),
                    SizedBox(height: 4 * scale),
                    Text(
                      subStatus,
                      style: TextStyle(
                        fontSize: sp(11),
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  isCheckedIn
                      ? 'Active'
                      : (hasCheckedOut ? 'Completed' : 'Inactive'),
                  style: TextStyle(
                    fontSize: sp(12),
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            SizedBox(height: 14 * scale),
            SizedBox(
              width: double.infinity,
              height: 46 * scale,
              child: ElevatedButton.icon(
                onPressed: () =>
                    Get.to(() => const AttendanceTrackingScreen()),
                icon: Icon(
                  isCheckedIn
                      ? Icons.visibility_rounded
                      : Icons.login_rounded,
                  size: 20 * scale,
                  color: Colors.white,
                ),
                label: Text(
                  isCheckedIn ? 'View Details' : 'Check In',
                  style: TextStyle(
                    fontSize: sp(17),
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: blue,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12 * scale),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}
