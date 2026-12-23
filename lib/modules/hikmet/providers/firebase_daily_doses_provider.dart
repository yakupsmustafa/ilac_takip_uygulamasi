import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import '../../../data/repositories/intake_repository.dart';
import 'elder_session_provider.dart';

final firebaseDailyDosesProvider =
    StreamProvider.autoDispose<List<DoseItem>>(
  (ref) {
    final familyId = ref.watch(elderFamilyIdProvider);

    if (familyId.trim().isEmpty) {
      throw StateError('Aile kimligi bos olamaz.');
    }

    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    final timer = Timer(midnight.difference(now), ref.invalidateSelf);
    ref.onDispose(timer.cancel);
    return IntakeRepository().watchDosesForDay(familyId, now);
  },
  dependencies: [elderFamilyIdProvider],
);
