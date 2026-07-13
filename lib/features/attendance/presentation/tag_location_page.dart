import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pds_app/core/device/device_identity.dart';
import 'package:pds_app/core/network/api_client.dart';
import 'package:pds_app/core/ui/ui.dart';

import '../bloc/tag_location_cubit.dart';
import '../data/attendance_repository.dart';

/// Base-location tagging — migrated from the legacy raw-http screen.
/// One-time tag of the user's office location; server binds the device and
/// an admin approves it. Behavior preserved: fetch on open, refresh action,
/// tag-current-location with geofence position + reverse geocode.
class TagLocationPage extends StatelessWidget {
  const TagLocationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) => TagLocationCubit(
        AttendanceRepository(ctx.read<ApiClient>()),
        DeviceIdentity(),
      ),
      child: const _TagLocationView(),
    );
  }
}

class _TagLocationView extends StatelessWidget {
  const _TagLocationView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Location Tagging'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<TagLocationCubit>().fetchInfo(),
          ),
        ],
      ),
      body: BlocConsumer<TagLocationCubit, TagLocationState>(
        listenWhen: (prev, next) =>
            next.notice != null && next.noticeSeq != prev.noticeSeq,
        listener: (context, state) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(
              content: Text(state.notice!),
              backgroundColor:
                  state.noticeIsError ? PdsColors.destructive : PdsColors.success,
            ));
        },
        builder: (context, state) {
          if (state.loadStatus == TagLoadStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.loadStatus == TagLoadStatus.failure) {
            return PdsEmptyState(
              icon: Icons.location_off_outlined,
              title: 'Could not load',
              message: "We couldn't fetch your location tag status.",
              primaryAction: PdsButton(
                label: 'Retry',
                variant: PdsButtonVariant.outline,
                onPressed: () => context.read<TagLocationCubit>().fetchInfo(),
              ),
            );
          }
          return _content(context, state);
        },
      ),
    );
  }

  Widget _content(BuildContext context, TagLocationState state) {
    final info = state.info;
    return SingleChildScrollView(
      padding: PdsSpacing.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PdsCard(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(PdsSpacing.md),
                  decoration: const BoxDecoration(
                    color: PdsColors.accentSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.business_rounded,
                      size: 36, color: PdsColors.accent),
                ),
                const SizedBox(height: PdsSpacing.md),
                const Text('Assigned Office Location', style: PdsType.h4),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: PdsSpacing.lg),
                  child: Divider(),
                ),
                _dataRow(
                  Icons.explore_outlined,
                  'Latitude',
                  info.taggedLatitude?.toStringAsFixed(5) ?? 'Not set',
                ),
                _dataRow(
                  Icons.explore_outlined,
                  'Longitude',
                  info.taggedLongitude?.toStringAsFixed(5) ?? 'Not set',
                ),
                _dataRow(
                  info.isTagged
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked,
                  'Tagged',
                  info.isTagged ? 'Yes' : 'No',
                  valueColor: info.isTagged ? PdsColors.success : PdsColors.warning,
                ),
                _dataRow(
                  info.isApproved
                      ? Icons.verified_user_rounded
                      : Icons.pending_actions_rounded,
                  'Approval',
                  info.isApproved ? 'Approved' : 'Awaiting approval',
                  valueColor:
                      info.isApproved ? PdsColors.success : PdsColors.warning,
                ),
              ],
            ),
          ),
          const SizedBox(height: PdsSpacing.xl),
          PdsButton(
            label: info.isApproved
                ? 'Already verified'
                : 'Tag current location',
            size: PdsButtonSize.lg,
            expand: true,
            icon: info.isApproved ? Icons.verified : Icons.add_location_alt,
            loading: state.tagging,
            onPressed: (info.isApproved || state.tagging)
                ? null
                : () => context.read<TagLocationCubit>().tagCurrentLocation(),
          ),
          const SizedBox(height: PdsSpacing.lg),
          PdsAlert(
            variant: info.isTagged
                ? PdsAlertVariant.success
                : PdsAlertVariant.warning,
            message: info.isTagged
                ? 'Location tagging is complete.'
                : 'Please stand at your office to tag your location.',
          ),
        ],
      ),
    );
  }

  Widget _dataRow(IconData icon, String label, String value,
      {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: PdsSpacing.sm + 2),
      child: Row(
        children: [
          Icon(icon, size: 20, color: PdsColors.mutedForeground),
          const SizedBox(width: PdsSpacing.md),
          Text(label, style: PdsType.muted),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: valueColor ?? PdsColors.foreground,
            ),
          ),
        ],
      ),
    );
  }
}
