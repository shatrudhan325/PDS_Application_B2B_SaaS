part of 'auth_bloc.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  Session? get session => null;

  @override
  List<Object?> get props => [];
}

/// App start, before restore has resolved — router holds on splash.
class AuthUnknown extends AuthState {
  const AuthUnknown();
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated({this.message});

  /// Optional reason shown on the login screen (e.g. "Session expired").
  final String? message;

  @override
  List<Object?> get props => [message];
}

class AuthAuthenticating extends AuthState {
  const AuthAuthenticating();
}

class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.session);

  @override
  final Session session;

  @override
  List<Object?> get props => [session];
}
