import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import 'package:pds_app/core/network/api_exception.dart';

import '../data/leave_repository.dart';

enum LeaveRequestStatus { idle, submitting, submitted, failure }

class LeaveRequestState extends Equatable {
  const LeaveRequestState({
    this.status = LeaveRequestStatus.idle,
    this.errorMessage,
    this.errorSeq = 0,
  });

  final LeaveRequestStatus status;
  final String? errorMessage;

  /// Increments per failure so the UI can snackbar repeated errors.
  final int errorSeq;

  @override
  List<Object?> get props => [status, errorMessage, errorSeq];
}

class LeaveRequestCubit extends Cubit<LeaveRequestState> {
  LeaveRequestCubit(this._repository) : super(const LeaveRequestState());

  final LeaveRepository _repository;

  Future<void> submit({
    required DateTime startDate,
    required DateTime endDate,
    required String leaveRequestType,
    required String reason,
  }) async {
    if (state.status == LeaveRequestStatus.submitting ||
        state.status == LeaveRequestStatus.submitted) {
      return;
    }
    emit(const LeaveRequestState(status: LeaveRequestStatus.submitting));
    final fmt = DateFormat('yyyy-MM-dd');
    try {
      await _repository.createLeave(
        startDate: fmt.format(startDate),
        endDate: fmt.format(endDate),
        leaveRequestType: leaveRequestType,
        reason: reason,
      );
      emit(const LeaveRequestState(status: LeaveRequestStatus.submitted));
    } on ApiException catch (e) {
      // Surfaces the backend's own message (e.g. a request already exists
      // for this start date) instead of a bare status code.
      emit(LeaveRequestState(
        status: LeaveRequestStatus.failure,
        errorMessage: e is NetworkException
            ? 'Error connecting to server'
            : e.message,
        errorSeq: state.errorSeq + 1,
      ));
    }
  }
}
