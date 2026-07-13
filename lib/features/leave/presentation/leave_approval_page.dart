import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import 'package:pds_app/core/network/api_client.dart';
import 'package:pds_app/core/ui/ui.dart';
import 'package:pds_app/features/permissions/cubit/permissions_cubit.dart';
import 'package:pds_app/features/permissions/models/permission_profile.dart';
import 'package:pds_app/features/permissions/widgets/permission_gate.dart';

import '../bloc/leave_approval_bloc.dart';
import '../data/leave_repository.dart';
import '../models/leave_request.dart';

/// Leave approvals — the migrated Bloc version of the legacy GetX screen.
/// Same behavior: scope-filtered list, pending first, confirm dialog with
/// paid/unpaid choice, per-row processing spinner, permission-aware errors.
class LeaveApprovalPage extends StatelessWidget {
  const LeaveApprovalPage({super.key, this.highlightLeaveId});

  /// Leave id from a tapped notification — that card gets highlighted.
  final int? highlightLeaveId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) => LeaveApprovalBloc(LeaveRepository(ctx.read<ApiClient>()))
        ..add(const LeavesRequested()),
      child: _LeaveApprovalView(highlightLeaveId: highlightLeaveId),
    );
  }
}

class _LeaveApprovalView extends StatelessWidget {
  const _LeaveApprovalView({this.highlightLeaveId});

  final int? highlightLeaveId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Leave Approvals')),
      body: BlocConsumer<LeaveApprovalBloc, LeaveApprovalState>(
        listenWhen: (prev, next) =>
            next.notice != null && next.notice != prev.notice,
        listener: (context, state) {
          final notice = state.notice!;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(
              content: Text(notice.message),
              backgroundColor:
                  notice.isError ? PdsColors.destructive : null,
            ));
          if (notice.isForbidden) {
            // A denial may mean grants changed mid-session (or the
            // backend's 403-as-500 quirk) — resync the profile so gated
            // UI hides/shows itself correctly.
            context.read<PermissionsCubit>().load(force: true);
          }
        },
        builder: (context, state) {
          if (state.loading && state.leaves.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.error != null && state.leaves.isEmpty) {
            return PdsEmptyState(
              icon: Icons.lock_outline,
              title: 'Nothing to show',
              message: state.error!,
              primaryAction: PdsButton(
                label: 'Retry',
                variant: PdsButtonVariant.outline,
                onPressed: () => context
                    .read<LeaveApprovalBloc>()
                    .add(const LeavesRequested()),
              ),
            );
          }
          if (state.leaves.isEmpty) {
            return PdsEmptyState(
              icon: Icons.check_circle_outline,
              title: 'All caught up',
              message: 'No leave requests to review.',
              primaryAction: PdsButton(
                label: 'Refresh',
                variant: PdsButtonVariant.outline,
                onPressed: () => context
                    .read<LeaveApprovalBloc>()
                    .add(const LeavesRequested()),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async =>
                context.read<LeaveApprovalBloc>().add(const LeavesRequested()),
            child: ListView.separated(
              padding: PdsSpacing.page,
              itemCount: state.leaves.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: PdsSpacing.md),
              itemBuilder: (context, index) {
                final leave = state.leaves[index];
                return _LeaveCard(
                  leave: leave,
                  highlighted: leave.id == highlightLeaveId,
                  processing: state.processingId == leave.id,
                  onDecision: (status) =>
                      _confirmAndDecide(context, leave, status),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmAndDecide(
    BuildContext context,
    LeaveRequest leave,
    String status,
  ) async {
    final bloc = context.read<LeaveApprovalBloc>();
    final approving = status == 'APPROVED';
    final accent = approving ? PdsColors.accent : PdsColors.destructive;
    String leaveType = 'PAID';

    final dates = leave.endDate == null || leave.endDate == leave.startDate
        ? DateFormat('d MMM y').format(leave.startDate)
        : '${DateFormat('d MMM y').format(leave.startDate)} – '
            '${DateFormat('d MMM y').format(leave.endDate!)}';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(PdsSpacing.xl),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 64,
                  width: 64,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    approving
                        ? Icons.event_available_rounded
                        : Icons.event_busy_rounded,
                    color: accent,
                    size: 30,
                  ),
                ),
                const SizedBox(height: PdsSpacing.lg),
                Text(
                  approving ? 'Approve Leave' : 'Reject Leave',
                  style: PdsType.h3,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: PdsSpacing.sm),
                Text(
                  approving
                      ? 'Confirm you want to approve this leave request.'
                      : 'Confirm you want to reject this leave request.',
                  style: PdsType.muted,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: PdsSpacing.lg),
                PdsCard(
                  color: PdsColors.muted,
                  padding: const EdgeInsets.all(PdsSpacing.lg),
                  child: Column(
                    children: [
                      _infoRow(Icons.person, leave.employeeName, bold: true),
                      const Padding(
                        padding:
                            EdgeInsets.symmetric(vertical: PdsSpacing.sm),
                        child: Divider(),
                      ),
                      _infoRow(Icons.category_outlined, leave.leaveRequestType),
                      const SizedBox(height: PdsSpacing.sm),
                      _infoRow(Icons.calendar_today_rounded, dates),
                      if (leave.reason.isNotEmpty) ...[
                        const SizedBox(height: PdsSpacing.sm),
                        _infoRow(Icons.notes_rounded, leave.reason),
                      ],
                    ],
                  ),
                ),
                if (approving) ...[
                  const SizedBox(height: PdsSpacing.lg),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Leave type', style: PdsType.small),
                  ),
                  const SizedBox(height: PdsSpacing.sm),
                  StatefulBuilder(
                    builder: (context, setState) => Row(
                      children: [
                        _typePill(
                          'Paid',
                          leaveType == 'PAID',
                          accent,
                          () => setState(() => leaveType = 'PAID'),
                        ),
                        const SizedBox(width: PdsSpacing.sm),
                        _typePill(
                          'Unpaid',
                          leaveType == 'UNPAID',
                          accent,
                          () => setState(() => leaveType = 'UNPAID'),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: PdsSpacing.xl),
                Row(
                  children: [
                    Expanded(
                      child: PdsButton(
                        label: 'Cancel',
                        variant: PdsButtonVariant.outline,
                        onPressed: () =>
                            Navigator.of(dialogContext).pop(false),
                      ),
                    ),
                    const SizedBox(width: PdsSpacing.md),
                    Expanded(
                      child: PdsButton(
                        label: approving ? 'Approve' : 'Reject',
                        variant: approving
                            ? PdsButtonVariant.primary
                            : PdsButtonVariant.destructive,
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (confirmed != true) return;
    bloc.add(LeaveDecided(id: leave.id, status: status, leaveType: leaveType));
  }

  Widget _infoRow(IconData icon, String text, {bool bold = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: PdsColors.mutedForeground),
        const SizedBox(width: PdsSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: bold
                ? PdsType.small
                : PdsType.muted.copyWith(fontSize: 13),
          ),
        ),
      ],
    );
  }

  Widget _typePill(
    String label,
    bool selected,
    Color accent,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: PdsSpacing.lg,
          vertical: PdsSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.12)
              : PdsColors.muted,
          borderRadius: PdsRadius.pill,
          border: Border.all(
            color: selected ? accent : PdsColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: selected ? accent : PdsColors.mutedForeground,
          ),
        ),
      ),
    );
  }
}

class _LeaveCard extends StatelessWidget {
  const _LeaveCard({
    required this.leave,
    required this.highlighted,
    required this.processing,
    required this.onDecision,
  });

  final LeaveRequest leave;
  final bool highlighted;
  final bool processing;
  final void Function(String status) onDecision;

  @override
  Widget build(BuildContext context) {
    final dates = leave.endDate == null || leave.endDate == leave.startDate
        ? DateFormat('d MMM y').format(leave.startDate)
        : '${DateFormat('d MMM').format(leave.startDate)} – '
            '${DateFormat('d MMM y').format(leave.endDate!)}';
    final region = [leave.block, leave.district, leave.state]
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .join(', ');

    return Container(
      decoration: highlighted
          ? BoxDecoration(
              borderRadius: PdsRadius.lgBr,
              border: Border.all(color: PdsColors.accent, width: 2),
            )
          : null,
      child: PdsCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(leave.employeeName, style: PdsType.h4),
                ),
                PdsBadge.status(leave.leaveStatus),
              ],
            ),
            const SizedBox(height: PdsSpacing.xs),
            Text('${leave.leaveRequestType} · $dates', style: PdsType.small),
            if (region.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(region, style: PdsType.muted),
            ],
            if (leave.reason.isNotEmpty) ...[
              const SizedBox(height: PdsSpacing.xs),
              Text(leave.reason, style: PdsType.muted),
            ],
            if (leave.isPending)
              PermissionGate(
                object: PermObject.leave,
                action: PermAction.update,
                child: Padding(
                  padding: const EdgeInsets.only(top: PdsSpacing.md),
                  child: processing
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
                              child: PdsButton(
                                label: 'Approve',
                                size: PdsButtonSize.sm,
                                onPressed: () => onDecision('APPROVED'),
                              ),
                            ),
                            const SizedBox(width: PdsSpacing.md),
                            Expanded(
                              child: PdsButton(
                                label: 'Reject',
                                size: PdsButtonSize.sm,
                                variant: PdsButtonVariant.outlineDestructive,
                                onPressed: () => onDecision('REJECTED'),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
