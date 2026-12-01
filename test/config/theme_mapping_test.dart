import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/main.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';

void main() {
  test('maps every theme preference to a Material theme mode', () {
    expect(themeModeFor(AppTheme.system), ThemeMode.system);
    expect(themeModeFor(AppTheme.light), ThemeMode.light);
    expect(themeModeFor(AppTheme.dark), ThemeMode.dark);
    for (final theme in AppTheme.values) {
      expect(
        () => themeModeFor(theme),
        returnsNormally,
        reason: '${theme.name} must stay selectable',
      );
    }
  });
}
