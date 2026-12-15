import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart' as design;

class AppTheme {
  static const Color navy = design.AppTheme.navy;
  static const Color blue = design.AppTheme.blue;
  static const Color blueDark = design.AppTheme.blueDark;
  static const Color teal = design.AppTheme.teal;
  static const Color background = design.AppTheme.background;
  static const Color surface = design.AppTheme.surface;
  static const Color surfaceElevated = design.AppTheme.surfaceElevated;
  static const Color border = design.AppTheme.border;
  static const Color textMuted = design.AppTheme.textMuted;
  static const Color success = design.AppTheme.success;
  static const Color warning = design.AppTheme.warning;
  static const Color error = design.AppTheme.error;
  static const Color purple = design.AppTheme.purple;
  static const Color textPrimary = navy;
  static const Color inputFill = background;

  static ThemeData get light => design.AppTheme.themeData;
}
