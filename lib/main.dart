import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

import 'app_services.dart';
import 'l10n/l10n.dart';
import 'platform/desktop.dart';
import 'ui/app_shell.dart';
import 'ui/theme/theme.dart';
import 'utils/window_scaling.dart';

Future<void> main() async {
  WindowScalingBinding.ensureInitialized();
  if (isDesktop) MediaKit.ensureInitialized();
  runApp(WindowScaledMediaQuery(child: BMusicApp(services: await AppServices.create())));
}

class BMusicApp extends StatelessWidget {
  const BMusicApp({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) => AppScope(
    services: services,
    child: ListenableBuilder(
      listenable: Listenable.merge([services.settings, services.android?.wallpaper]),
      builder: (context, _) {
        final settings = services.settings;
        final wallpaper = services.android?.wallpaper.value;
        return MaterialApp(
          title: 'BMusic',
          debugShowCheckedModeBanner: false,
          theme: bmusicTheme(settings.accentColor, Brightness.light, wallpaper: wallpaper),
          darkTheme: bmusicTheme(settings.accentColor, Brightness.dark, wallpaper: wallpaper),
          scrollBehavior: const _AppScrollBehavior(),
          locale: settings.language.isEmpty ? null : Locale(settings.language),
          supportedLocales: [for (final code in L10n.supportedLanguages) Locale(code)],
          localizationsDelegates: const [L10n.delegate, ...GlobalMaterialLocalizations.delegates],
          builder: (context, child) {
            services.mediaSession?.l10n = L10n.of(context);
            services.android?.l10n = L10n.of(context);
            return child!;
          },
          home: const AppShell(),
        );
      },
    ),
  );
}

/// Lets a mouse drag sideways lists too; most mice cannot scroll them.
class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();
}
