import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pds_app/core/network/api_exception.dart';

import '../data/auth_repository.dart';

enum ChangePasswordStatus { idle, submitting, success, failure }

class ChangePasswordState extends Equatable {
  const ChangePasswordState({
    this.status = ChangePasswordStatus.idle,
    this.errorMessage,
  });

  final ChangePasswordStatus status;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, errorMessage];
}

class ChangePasswordCubit extends Cubit<ChangePasswordState> {
  ChangePasswordCubit(this._repository) : super(const ChangePasswordState());

  final AuthRepository _repository;

  Future<void> submit({
    required String oldPassword,
    required String newPassword,
    required String confirmNewPassword,
  }) async {
    if (state.status == ChangePasswordStatus.submitting) return;
    emit(const ChangePasswordState(status: ChangePasswordStatus.submitting));
    try {
      await _repository.changePassword(
        oldPassword: oldPassword,
        newPassword: newPassword,
        confirmNewPassword: confirmNewPassword,
      );
      emit(const ChangePasswordState(status: ChangePasswordStatus.success));
    } on ApiException catch (e) {
      emit(ChangePasswordState(
        status: ChangePasswordStatus.failure,
        errorMessage: e is NetworkException
            ? 'Error connecting to server'
            : e.message,
      ));
    }
  }
}
