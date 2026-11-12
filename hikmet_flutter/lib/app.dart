import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'providers/settings_provider.dart';
import 'screens/home/home_screen.dart';

class HikmetApp extends ConsumerWidget {
  const HikmetApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    return MaterialApp(
      title: 'Hikmet Yaşlı Asistanı',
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
    );
  }
}

