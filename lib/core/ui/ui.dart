/// PDS design system — import this one file to build any screen.
///
/// Tokens (colors/spacing/radius/type) + the component kit. Rules:
/// - No hardcoded colors, radii, or font sizes in feature code.
/// - Buttons are always [PdsButton]/[PdsIconButton].
/// - Boxed surfaces are always [PdsCard].
/// - Form fields are always [PdsInput].
/// - Status text is always a [PdsBadge] (use PdsBadge.status for backend
///   status strings so PENDING/APPROVED/REJECTED color identically app-wide).
/// - Inline notices are always [PdsAlert]; full-screen voids are
///   [PdsEmptyState]; list rows are [PdsListTile] under a [PdsSectionLabel].
library;

export '../theme/pds_theme.dart';
export '../theme/pds_theme_controller.dart';
export '../theme/pds_tokens.dart';
export 'pds_alert.dart';
export 'pds_badge.dart';
export 'pds_button.dart';
export 'pds_card.dart';
export 'pds_empty_state.dart';
export 'pds_input.dart';
export 'pds_list_tile.dart';
