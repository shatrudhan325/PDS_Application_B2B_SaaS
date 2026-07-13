import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import 'package:pds_app/core/network/api_client.dart';
import 'package:pds_app/core/ui/ui.dart';

import '../bloc/my_leaves_cubit.dart';
import '../data/leave_repository.dart';
import '../models/leave_request.dart';

/// The caller's own leave history — migrated from the legacy GetX screen.
class MyLeavesPage extends StatelessWidget {
  const MyLeavesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) => MyLeavesCubit(LeaveRepository(ctx.read<ApiClient>())),
      child: const _MyLeavesView(),
    );
  }
}

class _MyLeavesView extends StatelessWidget {
  const _MyLeavesView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Leave Status')),
      body: BlocConsumer<MyLeavesCubit, MyLeavesState>(
        listenWhen: (prev, next) => next.error != null && !next.loading,
        listener: (context, state) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(
              content: Text(state.error!),
              backgroundColor: PdsColors.destructive,
            ));
        },
        builder: (context, state) {
          if (state.loading && state.leaves.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.leaves.isEmpty) {
            return PdsEmptyState(
              icon: Icons.event_note_outlined,
              title: 'No leave requests',
              message: "You haven't requested any leave yet.",
              primaryAction: PdsButton(
                label: 'Refresh',
                variant: PdsButtonVariant.outline,
                onPressed: () => context.read<MyLeavesCubit>().load(),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () => context.read<MyLeavesCubit>().load(),
            child: ListView.separated(
              padding: PdsSpacing.page,
              itemCount: state.leaves.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: PdsSpacing.md),
              itemBuilder: (context, i) => _LeaveCard(leave: state.leaves[i]),
            ),
          );
        },
      ),
    );
  }
}

class _LeaveCard extends StatelessWidget {
  const _LeaveCard({required this.leave});

  final LeaveRequest leave;

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('MMM dd, yyyy');
    return PdsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(leave.employeeName, style: PdsType.h4)),
              PdsBadge.status(leave.leaveStatus),
            ],
          ),
          const SizedBox(height: PdsSpacing.md),
          Row(
            children: [
              const Icon(Icons.date_range,
                  size: 16, color: PdsColors.mutedForeground),
              const SizedBox(width: PdsSpacing.xs + 2),
              Text(df.format(leave.startDate), style: PdsType.small),
              const Spacer(),
              PdsBadge(
                label: leave.leaveRequestType.replaceAll('_', ' '),
                variant: PdsBadgeVariant.secondary,
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: PdsSpacing.md),
            child: Divider(),
          ),
          const Text('REASON', style: PdsType.overline),
          const SizedBox(height: PdsSpacing.xs),
          Text(
            leave.reason.isEmpty ? 'No reason provided' : leave.reason,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: PdsType.small,
          ),
          if (leave.leaveStatus.toUpperCase() == 'APPROVED' &&
              leave.approvedBy != null) ...[
            const SizedBox(height: PdsSpacing.md),
            Container(
              padding: const EdgeInsets.all(PdsSpacing.sm),
              decoration: BoxDecoration(
                color: PdsColors.successSoft,
                borderRadius: PdsRadius.smBr,
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified_user,
                      size: 14, color: PdsColors.success),
                  const SizedBox(width: PdsSpacing.xs + 2),
                  Expanded(
                    child: Text(
                      'Approved by ${leave.approvedBy!.split('@')[0].toUpperCase()}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: PdsColors.success,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
