import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;

import 'core/constants/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'providers/settings_provider.dart';
import 'screens/home/home_screen.dart';

class HikmetApp extends ConsumerStatefulWidget {
  const HikmetApp({super.key});

  @override
  ConsumerState<HikmetApp> createState() => _HikmetAppState();
}

class _HikmetAppState extends ConsumerState<HikmetApp> {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);

    return NavigatorPopHandler<Object?>(
      onPopWithResult: (result) => _navigator.currentState?.pop(result),
      child: MaterialApp(
        navigatorKey: _navigator,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('tr', 'TR'), Locale('en', 'US')],
        title: AppStrings.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme(),
        darkTheme: AppTheme.highContrastTheme(),
        themeMode: settings.isHighContrast ? ThemeMode.dark : ThemeMode.light,
        builder: (context, child) {
          // Yaşlı kullanıcının seçtiği yazı büyüklük ölçeğini tüm uygulamaya zorunlu uygula
          final mediaQueryData = MediaQuery.of(context);
          return MediaQuery(
            data: mediaQueryData.copyWith(
              textScaler: TextScaler.linear(settings.textScaleFactor),
            ),
            child: child!,
          );
        },
        home: const HomeScreen(),
      ),
    );
  }
}
