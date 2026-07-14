import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pds_app/core/network/api_exception.dart';
import 'package:pds_app/core/session/session.dart';
import 'package:pds_app/features/auth/data/auth_repository.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// Owns the session lifecycle. Everything that needs to react to auth
/// (router redirect, permission fetches, FCM registration) listens to this
/// bloc — no screen navigates imperatively on login/logout.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._repository) : super(const AuthUnknown()) {
    on<AuthAppStarted>(_onAppStarted);
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthSessionInvalidated>(_onSessionInvalidated);
  }

  final AuthRepository _repository;

  Future<void> _onAppStarted(
    AuthAppStarted event,
    Emitter<AuthState> emit,
  ) async {
    final session = await _repository.restoreSession();
    if (session != null) {
      emit(AuthAuthenticated(session));
    } else {
      emit(const AuthUnauthenticated());
    }
  }

  Future<void> _onLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthAuthenticating());
    try {
      final session = await _repository.login(
        username: event.username,
        password: event.password,
      );
      emit(AuthAuthenticated(session));
    } on ApiException catch (e) {
      emit(AuthUnauthenticated(message: e.message));
    } catch (_) {
      emit(const AuthUnauthenticated(
          message: 'Login failed. Please try again.'));
    }
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _repository.logout();
    emit(const AuthUnauthenticated());
  }

  Future<void> _onSessionInvalidated(
    AuthSessionInvalidated event,
    Emitter<AuthState> emit,
  ) async {
    // Already logged out (e.g. duplicate invalidation) — nothing to do.
    if (state is AuthUnauthenticated || state is AuthUnknown) return;
    await _repository.wipeLocalSession();
    emit(AuthUnauthenticated(
        message: event.message ?? 'Your session expired. Please log in again.'));
  }
}
