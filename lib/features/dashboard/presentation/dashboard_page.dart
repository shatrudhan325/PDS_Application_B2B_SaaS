import 'package:flutter/material.dart';

import 'package:pds_app/core/ui/ui.dart';
import 'package:pds_app/features/shell/presentation/app_drawer.dart';

import 'widgets/attendance_status_card.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/footer_location_card.dart';
import 'widgets/overview_row.dart';
import 'widgets/quick_actions_card.dart';
import 'widgets/today_summary_card.dart';

/// The app home screen — migrated from the legacy GetX Dashboard_Screen.
/// Composes the permission-driven drawer with attendance, leave overview,
/// today's summary, quick actions, and a location footer.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const DashboardHeader(),
              Padding(
                padding: PdsSpacing.page,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle('My Attendance'),
                    const SizedBox(height: PdsSpacing.sm),
                    const AttendanceStatusCard(),
                    const SizedBox(height: PdsSpacing.xl),
                    _sectionTitle('Overview'),
                    const SizedBox(height: PdsSpacing.sm),
                    const OverviewRow(),
                    const SizedBox(height: PdsSpacing.xl),
                    _sectionTitle("Today's Summary"),
                    const SizedBox(height: PdsSpacing.sm),
                    const TodaySummaryCard(),
                    const SizedBox(height: PdsSpacing.xl),
                    _sectionTitle('Quick Actions'),
                    const SizedBox(height: PdsSpacing.sm),
                    const QuickActionsCard(),
                    const SizedBox(height: PdsSpacing.xl),
                    _sectionTitle('Current Location'),
                    const SizedBox(height: PdsSpacing.sm),
                    const FooterLocationCard(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(title, style: PdsType.h4);
}
