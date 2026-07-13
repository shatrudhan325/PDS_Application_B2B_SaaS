// UNUSED — commented out 2026-07-13, no remaining imports anywhere in the app.
// Superseded during the GetX -> flutter_bloc re-architecture. Safe to delete;
// kept here (disabled) for reference. See MEMORY.md / pds-app-rearchitecture notes.
/*
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class AppPopup {
  // Error popup (Logic unchanged)
  static void error({
    required String message,
    String? username,
    String title = 'ERROR',
  }) {
    _show(
      title: title,
      message: message,
      username: username,
      icon: Icons.error_outline,
      iconColor: Colors.red,
    );
  }

  // Success popup (Logic unchanged)
  static void success({
    required String message,
    String? username,
    String title = 'Success',
  }) {
    _show(
      title: title,
      message: message,
      username: username,
      icon: Icons.check_circle_outline,
      iconColor: Colors.green,
    );
  }

  // Common dialog (UI Responsive)
  static void _show({
    required String title,
    required String message,
    String? username,
    required IconData icon,
    required Color iconColor,
  }) {
    final dateTime = DateFormat('dd MMM yyyy • hh:mm a').format(DateTime.now());

    final double width = Get.width;
    final double height = Get.height;
    final double scale = Get.textScaleFactor;

    Get.dialog(
      Dialog(
        insetPadding: EdgeInsets.symmetric(
          horizontal: width * 0.08,
          vertical: height * 0.05,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        backgroundColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 420, // tablet/web friendly
          ),
          child: Container(
            padding: EdgeInsets.all(width * 0.05),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.12),
                  blurRadius: 18,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon
                Container(
                  height: width * 0.18,
                  width: width * 0.18,
                  constraints: const BoxConstraints(
                    maxHeight: 80,
                    maxWidth: 80,
                  ),
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: iconColor, size: width * 0.09),
                ),
                SizedBox(height: height * 0.02),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20 * scale,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
                SizedBox(height: height * 0.01),

                // Message
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14.5 * scale,
                    color: Colors.black54,
                    height: 1.4,
                  ),
                ),
                SizedBox(height: height * 0.025),

                // Info Box
                Container(
                  padding: EdgeInsets.all(width * 0.04),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      if (username != null && username.isNotEmpty) ...[
                        Row(
                          children: [
                            Icon(
                              Icons.person,
                              size: 16,
                              color: Colors.grey.shade600,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'User: $username',
                                style: TextStyle(
                                  fontSize: 13 * scale,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: height * 0.01),
                        Divider(color: Colors.grey.shade300),
                        SizedBox(height: height * 0.01),
                      ],
                      Row(
                        children: [
                          Icon(
                            Icons.access_time_rounded,
                            size: 16,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            dateTime,
                            style: TextStyle(
                              fontSize: 13 * scale,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: height * 0.03),

                // Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: Get.back,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: iconColor,
                      padding: EdgeInsets.symmetric(vertical: height * 0.018),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'OK',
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
          ),
        ),
      ),
      barrierDismissible: false,
    );
  }
}
*/
