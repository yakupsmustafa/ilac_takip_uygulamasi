import 'package:flutter_riverpod/flutter_riverpod.dart';

final elderNameProvider = StreamProvider<String>(
  (_) => const Stream.empty(),
  dependencies: [],
);

final elderFamilyIdProvider = Provider<String>((ref) {
  throw StateError('Aile kimligi tanimlanmadi.');
}, dependencies: []);

final elderUidProvider = Provider<String>((ref) {
  throw StateError('Kullanici kimligi tanimlanmadi.');
}, dependencies: []);
