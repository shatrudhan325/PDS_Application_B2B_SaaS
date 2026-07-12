part of 'auth_bloc.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// Fired once from the splash screen — attempts session restore.
class AuthAppStarted extends AuthEvent {
  const AuthAppStarted();
}

class AuthLoginRequested extends AuthEvent {
  const AuthLoginRequested({required this.username, required this.password});

  final String username;
  final String password;

  @override
  List<Object?> get props => [username, password];
}

class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

/// Fired by the ApiClient when a token refresh is definitively rejected —
/// forces the app back to the login screen from anywhere.
class AuthSessionInvalidated extends AuthEvent {
  const AuthSessionInvalidated();
}
