import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/services/notification_service.dart';
import 'core/services/storage_service.dart';
import 'core/services/tts_service.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Türkçe tarih formatı yerelleştirmesini başlat
  try {
    await initializeDateFormatting('tr_TR', null);
  } catch (_) {}

  // Çevrimdışı yerel depolama servisini başlat
  await StorageService().initialize();

  // İnternetsiz çalışan yerel zamanlanmış bildirim servisini başlat
  await NotificationService().initialize();

  // Yaşlılar için sesli okuma servisini başlat
  await TtsService().initialize();

  runApp(
    const ProviderScope(
      child: HikmetApp(),
    ),
  );
}
