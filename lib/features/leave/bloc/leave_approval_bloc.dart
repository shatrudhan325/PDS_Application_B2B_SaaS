import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pds_app/core/network/api_exception.dart';

import '../data/leave_repository.dart';
import '../models/leave_request.dart';

sealed class LeaveApprovalEvent {
  const LeaveApprovalEvent();
}

class LeavesRequested extends LeaveApprovalEvent {
  const LeavesRequested();
}

class LeaveDecided extends LeaveApprovalEvent {
  const LeaveDecided({
    required this.id,
    required this.status,
    this.leaveType = 'PAID',
  });

  final int id;

  /// 'APPROVED' or 'REJECTED'.
  final String status;
  final String leaveType;
}

/// Transient one-shot message for the UI (snackbar). [seq] increments so a
/// BlocListener can tell a new notice from a rebuilt old one.
class LeaveNotice extends Equatable {
  const LeaveNotice(this.seq, this.message,
      {this.isError = false, this.isForbidden = false});

  final int seq;
  final String message;
  final bool isError;
  final bool isForbidden;

  @override
  List<Object?> get props => [seq, message, isError, isForbidden];
}

class LeaveApprovalState extends Equatable {
  const LeaveApprovalState({
    this.leaves = const [],
    this.loading = false,
    this.error,
    this.processingId,
    this.notice,
  });

  final List<LeaveRequest> leaves;
  final bool loading;

  /// Blocking load error (list unavailable). Permission-denied loads carry
  /// the same message the old screen showed.
  final String? error;

  /// Leave id currently being decided (drives the row spinner).
  final int? processingId;
  final LeaveNotice? notice;

  LeaveApprovalState copyWith({
    List<LeaveRequest>? leaves,
    bool? loading,
    String? Function()? error,
    int? Function()? processingId,
    LeaveNotice? notice,
  }) {
    return LeaveApprovalState(
      leaves: leaves ?? this.leaves,
      loading: loading ?? this.loading,
      error: error != null ? error() : this.error,
      processingId: processingId != null ? processingId() : this.processingId,
      notice: notice ?? this.notice,
    );
  }

  @override
  List<Object?> get props => [leaves, loading, error, processingId, notice];
}

class LeaveApprovalBloc extends Bloc<LeaveApprovalEvent, LeaveApprovalState> {
  LeaveApprovalBloc(this._repository) : super(const LeaveApprovalState()) {
    on<LeavesRequested>(_onRequested);
    on<LeaveDecided>(_onDecided);
  }

  final LeaveRepository _repository;
  int _noticeSeq = 0;

  Future<void> _onRequested(
    LeavesRequested event,
    Emitter<LeaveApprovalState> emit,
  ) async {
    emit(state.copyWith(loading: true, error: () => null));
    try {
      final leaves = await _repository.getAllLeaves();
      emit(state.copyWith(leaves: leaves, loading: false));
    } on ForbiddenException {
      emit(state.copyWith(
        loading: false,
        error: () => 'You may not have permission to view leave approvals.',
      ));
    } on ApiException {
      emit(state.copyWith(
        loading: false,
        error: () => "Couldn't load leave requests.",
      ));
    }
  }

  Future<void> _onDecided(
    LeaveDecided event,
    Emitter<LeaveApprovalState> emit,
  ) async {
    emit(state.copyWith(processingId: () => event.id));
    try {
      await _repository.decide(
        id: event.id,
        status: event.status,
        leaveType: event.leaveType,
      );
      final approving = event.status == 'APPROVED';
      final name = state.leaves
          .where((l) => l.id == event.id)
          .map((l) => l.employeeName)
          .firstOrNull;
      emit(state.copyWith(
        leaves: [
          for (final l in state.leaves)
            l.id == event.id ? l.withStatus(event.status) : l,
        ],
        processingId: () => null,
        notice: LeaveNotice(
          ++_noticeSeq,
          'Leave ${approving ? 'approved' : 'rejected'}'
          '${name != null ? ' for $name' : ''}.',
        ),
      ));
    } on ForbiddenException {
      emit(state.copyWith(
        processingId: () => null,
        notice: LeaveNotice(
          ++_noticeSeq,
          'You are not allowed to approve or reject this request.',
          isError: true,
          isForbidden: true,
        ),
      ));
    } on ApiException {
      emit(state.copyWith(
        processingId: () => null,
        notice: LeaveNotice(
          ++_noticeSeq,
          'Request failed. Please try again.',
          isError: true,
        ),
      ));
    }
  }
}
