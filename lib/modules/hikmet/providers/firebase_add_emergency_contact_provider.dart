import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/emergency_contact.dart' as firebase;
import '../../../data/repositories/care_repositories.dart';
import '../models/emergency_contact.dart';
import 'elder_session_provider.dart';

final firebaseAddEmergencyContactProvider =
    Provider<Future<void> Function(EmergencyContact)>((ref) {
  final familyId = ref.watch(elderFamilyIdProvider);

  return (EmergencyContact contact) async {
    if (familyId.trim().isEmpty) {
      throw StateError('Aile kimligi bos olamaz.');
    }

    final firebaseContact = firebase.EmergencyContact(
      id: '',
      name: contact.name.trim(),
      relationship: contact.relationship.trim(),
      phoneNumber: firebase.EmergencyContact.normalizePhone(
        contact.phoneNumber,
      ),
      isPrimary: contact.isPrimary,
    );

    await EmergencyContactsRepository().addContact(
      familyId,
      firebaseContact,
    );
  };
}, dependencies: [
  elderFamilyIdProvider,
]);
