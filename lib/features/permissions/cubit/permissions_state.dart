part of 'permissions_cubit.dart';

sealed class PermissionsState extends Equatable {
  const PermissionsState();

  /// The best profile available in this state (fresh or stale), if any.
  PermissionProfile? get profile => null;

  @override
  List<Object?> get props => [];
}

class PermissionsInitial extends PermissionsState {
  const PermissionsInitial();
}

class PermissionsLoading extends PermissionsState {
  const PermissionsLoading({this.previous});

  final PermissionProfile? previous;

  @override
  PermissionProfile? get profile => previous;

  @override
  List<Object?> get props => [previous];
}

class PermissionsLoaded extends PermissionsState {
  const PermissionsLoaded(this.loadedProfile);

  final PermissionProfile loadedProfile;

  @override
  PermissionProfile get profile => loadedProfile;

  bool get isStale =>
      DateTime.now().difference(loadedProfile.fetchedAt) >
      PermissionsCubit.staleness;

  @override
  List<Object?> get props => [loadedProfile];
}

class PermissionsFailed extends PermissionsState {
  const PermissionsFailed(this.error, {this.lastKnown});

  final ApiException error;

  /// Profile from earlier in this same session, kept usable while failed.
  final PermissionProfile? lastKnown;

  @override
  PermissionProfile? get profile => lastKnown;

  @override
  List<Object?> get props => [error, lastKnown];
}
