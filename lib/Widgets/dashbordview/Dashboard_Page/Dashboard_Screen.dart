// ignore_for_file: camel_case_types

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pds_app/Widgets/Attandence/Attandence_Page/Attandence_Controller.dart';
import 'package:pds_app/Widgets/dashbordview/Dashboard_Page/Dashboard_Controller.dart';
import 'package:pds_app/Widgets/dashbordview/Dashboard_Page/Reusabal_widgets/Attandence_card.dart';
import 'package:pds_app/Widgets/dashbordview/Dashboard_Page/Reusabal_widgets/Footer_Location.dart';
import 'package:pds_app/Widgets/dashbordview/Dashboard_Page/Reusabal_widgets/Header_Section.dart';
import 'package:pds_app/Widgets/dashbordview/Dashboard_Page/Reusabal_widgets/OverView_Section.dart';
import 'package:pds_app/Widgets/dashbordview/Dashboard_Page/Reusabal_widgets/Quick_Action.dart';
import 'package:pds_app/Widgets/dashbordview/Dashboard_Page/Reusabal_widgets/todey_summary.dart';
import 'package:pds_app/features/shell/presentation/app_drawer.dart';

class Dashboard_Screen extends StatelessWidget {
  const Dashboard_Screen({super.key});

  @override
  Widget build(BuildContext context) {
    const double baseWidth = 390.0;

    final double w = Get.width;
    final double h = Get.height;
    final double scale = w / baseWidth;
    double sp(double size) => size * scale;

    const Color kBlue = Color(0xFF1A57D8);
    const Color kLightBg = Color(0xFFF4F5F9);

    final DashboardController dashboardController =
        Get.isRegistered<DashboardController>()
        ? Get.find<DashboardController>()
        : Get.put(DashboardController());

    final AttendanceController attendanceController =
        Get.isRegistered<AttendanceController>()
        ? Get.find<AttendanceController>()
        : Get.put(AttendanceController());

    dashboardController.updateSize(w, h);

    const double sheetHeightLocal = 110.0;
    final double sheetHeight = sheetHeightLocal * scale;

    return Scaffold(
      backgroundColor: kLightBg,
      drawer: const AppDrawer(),
      drawerEnableOpenDragGesture: true,
      drawerEdgeDragWidth: w * 0.5,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              HeaderSection(
                scale: scale,
                sp: sp,
                blue: kBlue,
                sheetHeight: sheetHeight,
                dashboardController: dashboardController,
              ),
              SizedBox(height: (sheetHeight * 0.3)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16 * scale),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'My Attendance',
                      style: TextStyle(
                        fontSize: sp(16),
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF222222),
                      ),
                    ),
                    SizedBox(height: 8 * scale),
                    AttendanceCard(
                      scale: scale,
                      sp: sp,
                      blue: kBlue,
                      dashboardController: dashboardController,
                      attendanceController: attendanceController,
                    ),
                    SizedBox(height: 24 * scale),
                    Text(
                      'Overview',
                      style: TextStyle(
                        fontSize: sp(16),
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF222222),
                      ),
                    ),
                    SizedBox(height: 8 * scale),
                    Obx(
                      () => OverviewRow(
                        scale: scale,
                        sp: sp,
                        totalAttendance:
                            dashboardController.totalAttendance.value,
                      ),
                    ),
                    SizedBox(height: 24 * scale),
                    Text(
                      "Today's Summary",
                      style: TextStyle(
                        fontSize: sp(16),
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF222222),
                      ),
                    ),
                    SizedBox(height: 8 * scale),
                    TodaySummary(scale: scale, sp: sp),
                    SizedBox(height: 24 * scale),
                    Text(
                      "Quick Actions",
                      style: TextStyle(
                        fontSize: sp(16),
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF222222),
                      ),
                    ),
                    SizedBox(height: 8 * scale),
                    QuickActions(
                      scale: scale,
                      sp: sp,
                      attendanceController: attendanceController,
                    ),
                    SizedBox(height: 24 * scale),
                    Text(
                      "Current Location",
                      style: TextStyle(
                        fontSize: sp(16),
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF222222),
                      ),
                    ),
                    SizedBox(height: 8 * scale),
                    FooterLocation(scale: scale),
                    SizedBox(height: 24 * scale),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
