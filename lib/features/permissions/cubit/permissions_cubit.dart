import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pds_app/core/network/api_exception.dart';

import '../data/permission_repository.dart';
import '../models/permission_profile.dart';

part 'permissions_state.dart';

/// Holds the user's resolved permission profile — memory only, never
/// persisted (tenant/user scoped).
///
/// Degrade policy when the fetch fails and there is no cached profile:
/// the user stays authenticated but only sees the self-service floor
/// (destinations that require authentication only); anything requiring an
/// authority stays hidden until a profile loads.
class PermissionsCubit extends Cubit<PermissionsState> {
  PermissionsCubit(this._repository) : super(const PermissionsInitial());

  final PermissionRepository _repository;

  /// Backend evicts its own authority cache instantly on grant changes, so
  /// client staleness is the only lag — keep it short.
  static const staleness = Duration(minutes: 10);

  Future<void> load({bool force = false}) async {
    final current = state;
    if (!force && current is PermissionsLoaded && !current.isStale) return;
    if (current is PermissionsLoading) return;

    emit(PermissionsLoading(previous: current.profile));
    try {
      final profile = await _repository.fetchMyPermissions();
      emit(PermissionsLoaded(profile));
    } on ApiException catch (e) {
      emit(PermissionsFailed(e, lastKnown: current.profile));
    } catch (e) {
      emit(PermissionsFailed(
        ServerException(e.toString()),
        lastKnown: current.profile,
      ));
    }
  }

  /// Refetch if the profile is older than [staleness] — call on app resume.
  Future<void> refreshIfStale() async {
    final current = state;
    if (current is PermissionsLoaded && current.isStale) {
      await load(force: true);
    }
  }

  bool can(PermObject object, PermAction action) =>
      state.profile?.can(object, action) ?? false;

  bool hasAuthority(String authority) =>
      state.profile?.hasAuthority(authority) ?? false;

  /// On logout / user switch.
  void clear() => emit(const PermissionsInitial());
}
