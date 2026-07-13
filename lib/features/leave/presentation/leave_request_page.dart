import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import 'package:pds_app/core/network/api_client.dart';
import 'package:pds_app/core/ui/ui.dart';

import '../bloc/leave_request_cubit.dart';
import '../data/leave_repository.dart';

/// Submit-own-leave form — migrated from the legacy raw-http screen.
/// Same rules: casual/sick type, max 2-day period, required reason
/// (250 chars max), POST /v1/m/leave/create_leave.
class LeaveRequestPage extends StatelessWidget {
  const LeaveRequestPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) =>
          LeaveRequestCubit(LeaveRepository(ctx.read<ApiClient>())),
      child: const _LeaveRequestView(),
    );
  }
}

class _LeaveRequestView extends StatefulWidget {
  const _LeaveRequestView();

  @override
  State<_LeaveRequestView> createState() => _LeaveRequestViewState();
}

class _LeaveRequestViewState extends State<_LeaveRequestView> {
  final _formKey = GlobalKey<FormState>();
  final _periodController = TextEditingController();
  final _noteController = TextEditingController();

  String? _leaveType;
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void dispose() {
    _periodController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickPeriod() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
      initialDateRange: DateTimeRange(
        start: now,
        end: now.add(const Duration(days: 1)),
      ),
    );
    if (picked == null || !mounted) return;

    // Business rule preserved from the original screen: max 2 days.
    if (picked.end.difference(picked.start).inDays > 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You can select a maximum of 2 days.')),
      );
      return;
    }

    final fmt = DateFormat('yyyy-MM-dd');
    setState(() {
      _startDate = picked.start;
      _endDate = picked.end;
      _periodController.text =
          '${fmt.format(picked.start)} → ${fmt.format(picked.end)}';
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a leave period.')),
      );
      return;
    }
    context.read<LeaveRequestCubit>().submit(
          startDate: _startDate!,
          endDate: _endDate!,
          leaveRequestType: _leaveType!,
          reason: _noteController.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Request Leave')),
      body: BlocConsumer<LeaveRequestCubit, LeaveRequestState>(
        listener: (context, state) {
          if (state.status == LeaveRequestStatus.submitted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                backgroundColor: PdsColors.success,
                content: Text('Leave submitted successfully'),
              ),
            );
          } else if (state.status == LeaveRequestStatus.failure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: PdsColors.destructive,
                content: Text(state.errorMessage ?? 'Submission failed'),
              ),
            );
          }
        },
        builder: (context, state) {
          final submitting = state.status == LeaveRequestStatus.submitting;
          final submitted = state.status == LeaveRequestStatus.submitted;
          return SingleChildScrollView(
            padding: PdsSpacing.page,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PdsCard(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const PdsCardHeader(
                          title: 'Leave Request Form',
                          description:
                              'Pick a type, period and reason for your leave.',
                        ),
                        const SizedBox(height: PdsSpacing.lg),
                        const Text('Leave Type', style: PdsType.label),
                        const SizedBox(height: PdsSpacing.sm),
                        DropdownButtonFormField<String>(
                          initialValue: _leaveType,
                          decoration:
                              const InputDecoration(hintText: 'Select type'),
                          items: const [
                            DropdownMenuItem(
                              value: 'CASUAL_LEAVE',
                              child: Text('Casual Leave'),
                            ),
                            DropdownMenuItem(
                              value: 'SICK_LEAVE',
                              child: Text('Sick Leave'),
                            ),
                          ],
                          onChanged: submitted
                              ? null
                              : (v) => setState(() => _leaveType = v),
                          validator: (v) =>
                              v == null ? 'Please select a leave type' : null,
                        ),
                        const SizedBox(height: PdsSpacing.lg),
                        PdsInput(
                          label: 'Period',
                          hint: 'Select dates',
                          controller: _periodController,
                          prefixIcon: Icons.calendar_today_rounded,
                          validator: (v) => v == null || v.isEmpty
                              ? 'Please select period'
                              : null,
                          readOnly: true,
                          onTap: submitted ? null : _pickPeriod,
                          enabled: !submitted,
                        ),
                        const SizedBox(height: PdsSpacing.lg),
                        PdsInput(
                          label: 'Note / Reason',
                          hint: 'Why do you need this leave?',
                          controller: _noteController,
                          maxLines: 3,
                          enabled: !submitted,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Please enter reason';
                            }
                            if (v.trim().length > 250) {
                              return 'Reason must be 250 characters or less';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: PdsSpacing.xl),
                PdsButton(
                  label: submitted ? '✔ Submitted' : 'Submit',
                  size: PdsButtonSize.lg,
                  expand: true,
                  loading: submitting,
                  onPressed: (submitting || submitted) ? null : _submit,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
