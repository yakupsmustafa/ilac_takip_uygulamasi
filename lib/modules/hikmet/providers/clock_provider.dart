import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final clockProvider = StreamProvider.autoDispose<DateTime>((ref) {
  return Stream<DateTime>.multi((controller) {
    controller.add(DateTime.now());

    final timer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => controller.add(DateTime.now()),
    );

    controller.onCancel = timer.cancel;
  });
});

final currentDayProvider = Provider.autoDispose<DateTime>((ref) {
  final now = ref.watch(clockProvider).asData?.value ?? DateTime.now();

  return DateTime(now.year, now.month, now.day);
});
