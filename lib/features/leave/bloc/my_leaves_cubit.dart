import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pds_app/core/network/api_exception.dart';

import '../data/leave_repository.dart';
import '../models/leave_request.dart';

class MyLeavesState extends Equatable {
  const MyLeavesState({
    this.leaves = const [],
    this.loading = false,
    this.error,
  });

  final List<LeaveRequest> leaves;
  final bool loading;
  final String? error;

  @override
  List<Object?> get props => [leaves, loading, error];
}

class MyLeavesCubit extends Cubit<MyLeavesState> {
  MyLeavesCubit(this._repository) : super(const MyLeavesState()) {
    load();
  }

  final LeaveRepository _repository;

  Future<void> load() async {
    emit(MyLeavesState(leaves: state.leaves, loading: true));
    try {
      final leaves = await _repository.getMyLeaves();
      emit(MyLeavesState(leaves: leaves));
    } on ApiException {
      emit(MyLeavesState(leaves: state.leaves, error: 'Failed to sync data'));
    }
  }
}
