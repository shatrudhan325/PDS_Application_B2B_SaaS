// UNUSED — commented out 2026-07-13, no remaining imports anywhere in the app.
// Superseded during the GetX -> flutter_bloc re-architecture. Safe to delete;
// kept here (disabled) for reference. See MEMORY.md / pds-app-rearchitecture notes.
/*
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pds_app/features/permissions/cubit/permissions_cubit.dart';

import 'api_exception.dart';

/// Runs a permission-guarded server action with the codified handling of
/// the backend's 403-as-500 quirk:
///
/// UI is optimistic (if `can()` said yes, the button was enabled). If the
/// call still fails with a ForbiddenException — including generic 500s on
/// requests marked `authz` — the user sees a permission snackbar and the
/// profile is force-refetched, so gates hide reactively if the grant was
/// really revoked. Other ApiExceptions surface their own message.
///
/// Returns null when the action failed.
Future<T?> runGuarded<T>(
  BuildContext context,
  Future<T> Function() action,
) async {
  try {
    return await action();
  } on ForbiddenException catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(
            e.confident
                ? e.message
                : 'You may not have permission for this action',
          ),
        ));
      // Resync: either confirms the denial (menus update) or clears a
      // false positive from the 403-as-500 mapping.
      context.read<PermissionsCubit>().load(force: true);
    }
    return null;
  } on ApiException catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
    return null;
  }
}
*/
