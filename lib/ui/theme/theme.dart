import 'package:material_ui/material_ui.dart';

import '../../data/app_settings.dart';
import 'color_schemes.dart';

/// The accent colours offered in Settings, each with its own light and dark scheme.
const accentSchemes = <int, (ColorScheme light, ColorScheme dark)>{
  AppSettings.defaultAccent: (blueLightScheme, blueDarkScheme),
  0xFF9C27B0: (purpleLightScheme, purpleDarkScheme),
  0xFFFF9800: (orangeLightScheme, orangeDarkScheme),
  0xFF4CAF50: (greenLightScheme, greenDarkScheme),
  0xFFE91E63: (pinkLightScheme, pinkDarkScheme),
};

/// [wallpaper] is the colour used when the accent is [AppSettings.dynamicAccent].
ThemeData bmusicTheme(int accent, Brightness brightness, {int? wallpaper}) {
  final (light, dark) = accent == AppSettings.dynamicAccent && wallpaper != null
      ? _wallpaperSchemes(wallpaper)
      : accentSchemes[accent] ?? accentSchemes[AppSettings.defaultAccent]!;
  return ThemeData(
    colorScheme: brightness == Brightness.light ? light : dark,
    // Touch-sized rows and buttons on every platform, like the Android app.
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
  );
}

(ColorScheme, ColorScheme) _wallpaperSchemes(int color) => (
  ColorScheme.fromSeed(seedColor: Color(color)),
  ColorScheme.fromSeed(seedColor: Color(color), brightness: Brightness.dark),
);

/// Shorter names for what nearly every widget needs.
extension ThemeContext on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
}
