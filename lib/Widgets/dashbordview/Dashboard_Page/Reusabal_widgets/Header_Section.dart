import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pds_app/Widgets/Notifications/notification_controller.dart';
import 'package:pds_app/Widgets/Notifications/notification_screen.dart';
import 'package:pds_app/Widgets/dashbordview/Dashboard_Page/Dashboard_Controller.dart';
import 'package:pds_app/Widgets/user profile/profile_c.dart';
// import '../dashboard_controller.dart';

class HeaderSection extends StatelessWidget {
  final double scale;
  final double Function(double) sp;
  final Color blue;
  final double sheetHeight;
  final DashboardController dashboardController;

  const HeaderSection({
    super.key,
    required this.scale,
    required this.sp,
    required this.blue,
    required this.sheetHeight,
    required this.dashboardController,
  });

  @override
  Widget build(BuildContext context) {
    final NotificationController notificationController =
        Get.isRegistered<NotificationController>()
        ? Get.find<NotificationController>()
        : Get.put(NotificationController());

    final double headerHeight = 300 * scale;
    final double overlap = sheetHeight * 0;
    final double totalHeight = headerHeight + overlap;

    return SizedBox(
      height: totalHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            height: headerHeight,
            decoration: BoxDecoration(color: blue),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16 * scale,
                12 * scale,
                16 * scale,
                20 * scale,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Builder(
                        builder: (ctx) => GestureDetector(
                          onTap: () => Scaffold.of(ctx).openDrawer(),
                          child: _roundIcon(
                            icon: Icons.menu,
                            size: 40 * scale,
                            color: Colors.white,
                            bg: Colors.white.withOpacity(0.12),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => Get.to(() => NotificationScreen()),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                _roundIcon(
                                  icon: Icons.notifications_none_rounded,
                                  size: 40 * scale,
                                  color: Colors.white,
                                  bg: Colors.white.withOpacity(0.12),
                                ),
                                Positioned(
                                  top: 6 * scale,
                                  right: 6 * scale,
                                  child: Obx(() {
                                    final count =
                                        notificationController.unreadCount.value;
                                    if (count <= 0) return const SizedBox.shrink();
                                    return Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 4 * scale,
                                      ),
                                      constraints: BoxConstraints(
                                        minWidth: 14 * scale,
                                        minHeight: 14 * scale,
                                      ),
                                      decoration: const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        count > 9 ? '9+' : '$count',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: sp(8),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    );
                                  }),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 10 * scale),
                          GestureDetector(
                            onTap: () => Get.to(() => ProfileScreen()),
                            child: Container(
                              width: 36 * scale,
                              height: 36 * scale,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                              ),
                              alignment: Alignment.center,
                              child: Obx(() {
                                final name = dashboardController.username.value;
                                final letter = (name.isNotEmpty)
                                    ? name[0].toUpperCase()
                                    : 'U';
                                return Text(
                                  letter,
                                  style: TextStyle(
                                    fontSize: sp(16),
                                    fontWeight: FontWeight.bold,
                                    color: blue,
                                  ),
                                );
                              }),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: 24 * scale),
                  Obx(
                    () => Text(
                      dashboardController.greeting,
                      style: TextStyle(
                        fontSize: sp(13),
                        fontWeight: FontWeight.bold,
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ),
                  ),
                  SizedBox(height: 4 * scale),
                  Obx(
                    () => Text(
                      dashboardController.username.value,
                      style: TextStyle(
                        fontSize: sp(22),
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  SizedBox(height: 10 * scale),
                  Row(
                    children: [
                      Obx(
                        () => Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12 * scale,
                            vertical: 6 * scale,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.16),
                            borderRadius: BorderRadius.circular(20 * scale),
                          ),
                          child: Text(
                            dashboardController.role.value.toUpperCase(),
                            style: TextStyle(
                              fontSize: sp(10),
                              letterSpacing: 0.6,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 10 * scale),
                      Obx(
                        () => Text(
                          dashboardController.formattedDate,
                          style: TextStyle(
                            fontSize: sp(11),
                            fontWeight: FontWeight.bold,
                            color: Colors.white.withOpacity(0.9),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0 * scale,
            right: 0 * scale,
            bottom: overlap,
            child: Container(
              height: 20,
              decoration: BoxDecoration(
                color: const Color.fromARGB(255, 239, 236, 236),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 16 * scale,
                    offset: Offset(0, 10 * scale),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundIcon({
    required IconData icon,
    required double size,
    required Color color,
    required Color bg,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Icon(icon, color: color, size: size * 0.6),
    );
  }
}
