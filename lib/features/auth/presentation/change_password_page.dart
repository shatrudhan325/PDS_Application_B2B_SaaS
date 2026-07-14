import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pds_app/core/device/device_identity.dart';
import 'package:pds_app/core/network/api_client.dart';
import 'package:pds_app/core/ui/ui.dart';

import '../bloc/change_password_cubit.dart';
import '../data/auth_repository.dart';

/// Change-password form — POST /v1/m/session/change-password.
/// Reachable from Profile; pops back to the caller on success.
class ChangePasswordPage extends StatelessWidget {
  const ChangePasswordPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) => ChangePasswordCubit(
        AuthRepository(ctx.read<ApiClient>(), DeviceIdentity()),
      ),
      child: const _ChangePasswordView(),
    );
  }
}

class _ChangePasswordView extends StatefulWidget {
  const _ChangePasswordView();

  @override
  State<_ChangePasswordView> createState() => _ChangePasswordViewState();
}

class _ChangePasswordViewState extends State<_ChangePasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _oldController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _oldController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.isEmpty) return 'Required';
    return null;
  }

  String? _newPasswordValidator(String? value) {
    if (value == null || value.isEmpty) return 'Required';
    if (value.length < 6) return 'Must be at least 6 characters';
    return null;
  }

  String? _confirmValidator(String? value) {
    if (value == null || value.isEmpty) return 'Required';
    if (value != _newController.text) return 'Passwords do not match';
    return null;
  }

  void _submit() {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;
    context.read<ChangePasswordCubit>().submit(
          oldPassword: _oldController.text,
          newPassword: _newController.text,
          confirmNewPassword: _confirmController.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Change Password')),
      body: BlocConsumer<ChangePasswordCubit, ChangePasswordState>(
        listener: (context, state) {
          if (state.status == ChangePasswordStatus.success) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: PdsColors.success,
                content: const Text('Password changed successfully'),
              ),
            );
            Navigator.of(context).pop();
          } else if (state.status == ChangePasswordStatus.failure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: PdsColors.destructive,
                content: Text(state.errorMessage ?? 'Password change failed'),
              ),
            );
          }
        },
        builder: (context, state) {
          final submitting = state.status == ChangePasswordStatus.submitting;
          return SingleChildScrollView(
            padding: PdsSpacing.page,
            child: PdsCard(
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const PdsCardHeader(
                      title: 'Change Password',
                      description:
                          'Enter your current password and choose a new one.',
                    ),
                    const SizedBox(height: PdsSpacing.lg),
                    PdsInput(
                      label: 'Current Password',
                      controller: _oldController,
                      obscureText: _obscureOld,
                      validator: _requiredValidator,
                      prefixIcon: Icons.lock_outline,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureOld ? Icons.visibility : Icons.visibility_off,
                          size: 20,
                          color: PdsColors.mutedForeground,
                        ),
                        onPressed: () =>
                            setState(() => _obscureOld = !_obscureOld),
                      ),
                    ),
                    const SizedBox(height: PdsSpacing.lg),
                    PdsInput(
                      label: 'New Password',
                      controller: _newController,
                      obscureText: _obscureNew,
                      validator: _newPasswordValidator,
                      prefixIcon: Icons.lock_reset,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureNew ? Icons.visibility : Icons.visibility_off,
                          size: 20,
                          color: PdsColors.mutedForeground,
                        ),
                        onPressed: () =>
                            setState(() => _obscureNew = !_obscureNew),
                      ),
                    ),
                    const SizedBox(height: PdsSpacing.lg),
                    PdsInput(
                      label: 'Confirm New Password',
                      controller: _confirmController,
                      obscureText: _obscureConfirm,
                      validator: _confirmValidator,
                      prefixIcon: Icons.lock_reset,
                      onFieldSubmitted: (_) {
                        if (!submitting) _submit();
                      },
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirm
                              ? Icons.visibility
                              : Icons.visibility_off,
                          size: 20,
                          color: PdsColors.mutedForeground,
                        ),
                        onPressed: () =>
                            setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                    ),
                    const SizedBox(height: PdsSpacing.xl),
                    PdsButton(
                      label: 'Update Password',
                      size: PdsButtonSize.lg,
                      expand: true,
                      loading: submitting,
                      onPressed: submitting ? null : _submit,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
