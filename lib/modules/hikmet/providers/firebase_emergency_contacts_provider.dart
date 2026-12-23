import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/repositories/care_repositories.dart';
import '../models/emergency_contact.dart';
import 'elder_session_provider.dart';

final firebaseEmergencyContactsProvider =
    StreamProvider.autoDispose<List<EmergencyContact>>(
  (ref) {
    final familyId = ref.watch(elderFamilyIdProvider);

    if (familyId.trim().isEmpty) {
      throw StateError('Aile kimligi bos olamaz.');
    }

    return EmergencyContactsRepository()
        .watchContacts(familyId)
        .map((contacts) {
      return contacts.map((contact) {
        return EmergencyContact(
          id: contact.id,
          name: contact.name,
          relationship: contact.relationship,
          phoneNumber: contact.phoneNumber,
          isPrimary: contact.isPrimary,
        );
      }).toList();
    });
  },
  dependencies: [elderFamilyIdProvider],
);
