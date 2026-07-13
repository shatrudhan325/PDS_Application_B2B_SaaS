import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pds_app/core/storage/token_store.dart';

import '../models/user_profile.dart';

class ProfileCubit extends Cubit<UserProfile?> {
  ProfileCubit() : super(null) {
    load();
  }

  Future<void> load() async {
    final token = await TokenStore.instance.accessToken();
    if (token == null || token.isEmpty) return;
    try {
      emit(UserProfile.fromToken(token));
    } catch (_) {
      // Undecodable token — leave state null, page shows its loading state.
    }
  }
}
