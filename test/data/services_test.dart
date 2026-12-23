import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:its/data/models/models.dart';
import 'package:its/data/services/auth_service.dart';
import 'package:its/data/services/family_service.dart';
import 'package:its/data/services/service_exception.dart';

void main() {
  late FakeFirebaseFirestore db;
  late DateTime now;
  late FamilyService families;

  setUp(() {
    db = FakeFirebaseFirestore();
    now = DateTime(2026, 11, 13, 10, 0);
    families = FamilyService(firestore: db, clock: () => now);
  });

  Future<void> addFamilyUser(String uid, {List<String> familyIds = const []}) =>
      db.collection('users').doc(uid).set(AppUser(
            uid: uid,
            role: UserRole.family,
            displayName: uid,
            familyIds: familyIds,
            createdAt: now,
          ).toMap());

  Matcher throwsCode(String code) =>
      throwsA(isA<ServiceException>().having((e) => e.code, 'code', code));

  group('FamilyService.createFamily', () {
    test('aile, kullanıcı listesi ve yaşlı davet kodu birlikte oluşur', () async {
      await addFamilyUser('ahmet');
      final (family, invite) =
          await families.createFamily(uid: 'ahmet', elderName: '  Fatma  ');

      expect(family.elderName, 'Fatma');
      expect(family.memberUids, ['ahmet']);
      expect(family.elderUid, isNull);

      final famDoc = await db.collection('families').doc(family.id).get();
      expect(famDoc.exists, isTrue);
      final userDoc = await db.collection('users').doc('ahmet').get();
      expect(userDoc.data()!['familyIds'], [family.id]);

      expect(invite.type, InviteType.elder);
      expect(invite.elderName, 'Fatma');
      expect(InviteCode.isValidFormat(invite.code), isTrue);
      expect(invite.expiresAt, now.add(const Duration(hours: 24)));
      final inviteDoc = await db.collection('inviteCodes').doc(invite.code).get();
      expect(inviteDoc.data()!['familyId'], family.id);
      expect(inviteDoc.data()!['usedBy'], isNull);
    });

    test('boş yaşlı adı reddedilir', () async {
      await addFamilyUser('ahmet');
      expect(families.createFamily(uid: 'ahmet', elderName: '  '),
          throwsCode('invalid-name'));
    });
  });

  test('aynı yaşlı yeniden bağlanınca oluşturma zamanı korunur', () async {
    await addFamilyUser('ahmet');
    final (family, first) = await families.createFamily(uid: 'ahmet', elderName: 'Fatma');
    await families.joinAsElder(uid: 'fatma', code: first.code);
    final profile = db.doc('users/fatma');
    final before = (await profile.get()).data()!['createdAt'];
    final next = await families.createInvite(
      uid: 'ahmet', familyId: family.id, type: InviteType.elder,
    );
    await expectLater(families.joinAsElder(uid: 'ahmet', code: next.code),
        throwsCode('profile-conflict'));
    await families.joinAsElder(uid: 'fatma', code: next.code);
    expect((await profile.get()).data()!['createdAt'], before);
  });

  group('FamilyService.checkInvite', () {
    late InviteCode invite;

    setUp(() async {
      await addFamilyUser('ahmet');
      (_, invite) = await families.createFamily(uid: 'ahmet', elderName: 'Fatma');
    });

    test('küçük harf ve boşlukla yazılan kod kabul edilir', () async {
      final spaced =
          '${invite.code.substring(0, 3)} ${invite.code.substring(3)}'.toLowerCase();
      final found = await families.checkInvite(spaced);
      expect(found.code, invite.code);
    });

    test('hatalı biçim, olmayan, süresi dolmuş ve yanlış türdeki kod', () async {
      await expectLater(families.checkInvite('ABC'), throwsCode('invite-invalid'));
      await expectLater(
          families.checkInvite('ZZZZZZ'), throwsCode('invite-not-found'));
      await expectLater(
          families.checkInvite(invite.code, expectedType: InviteType.member),
          throwsCode('invite-wrong-type'));

      now = now.add(const Duration(hours: 25));
      await expectLater(
          families.checkInvite(invite.code), throwsCode('invite-expired'));
    });
  });

  group('Koda katılma', () {
    test('yaşlı bağlanır, kod kullanıldı olur, ikinci kez kullanılamaz', () async {
      await addFamilyUser('ahmet');
      final (family, invite) =
          await families.createFamily(uid: 'ahmet', elderName: 'Fatma');

      final joined = await families.joinAsElder(uid: 'fatma', code: invite.code);
      expect(joined.elderUid, 'fatma');

      final famDoc = await db.collection('families').doc(family.id).get();
      expect(famDoc.data()!['elderUid'], 'fatma');
      expect(famDoc.data()!['joinedWithCode'], invite.code);

      final elderDoc = await db.collection('users').doc('fatma').get();
      expect(elderDoc.data()!['role'], 'elder');
      expect(elderDoc.data()!['familyIds'], [family.id]);
      expect(elderDoc.data()!['displayName'], 'Fatma');

      final inviteDoc = await db.collection('inviteCodes').doc(invite.code).get();
      expect(inviteDoc.data()!['usedBy'], 'fatma');

      expect(families.joinAsElder(uid: 'baska', code: invite.code),
          throwsCode('invite-used'));
    });

    test('yeni aile üyesi "member" koduyla katılır', () async {
      await addFamilyUser('ahmet');
      await addFamilyUser('zeynep');
      final (family, _) =
          await families.createFamily(uid: 'ahmet', elderName: 'Fatma');
      final memberInvite = await families.createInvite(
          uid: 'ahmet', familyId: family.id, type: InviteType.member);
      expect(memberInvite.elderName, 'Fatma');

      final fid = await families.joinAsMember(uid: 'zeynep', code: memberInvite.code);
      expect(fid, family.id);

      final famDoc = await db.collection('families').doc(family.id).get();
      expect(famDoc.data()!['memberUids'], ['ahmet', 'zeynep']);
      final userDoc = await db.collection('users').doc('zeynep').get();
      expect(userDoc.data()!['familyIds'], [family.id]);
    });

    test('yaşlı kodu üye olarak kullanılamaz', () async {
      await addFamilyUser('ahmet');
      await addFamilyUser('zeynep');
      final (_, elderInvite) =
          await families.createFamily(uid: 'ahmet', elderName: 'Fatma');
      expect(families.joinAsMember(uid: 'zeynep', code: elderInvite.code),
          throwsCode('invite-wrong-type'));
    });
  });

  group('Okuma ve silme', () {
    test('üyenin aileleri ve açık kodlar dinlenir', () async {
      await addFamilyUser('ahmet');
      final (family, invite) =
          await families.createFamily(uid: 'ahmet', elderName: 'Fatma');

      final list = await families.watchFamiliesOfMember('ahmet').first;
      expect(list.map((f) => f.id), [family.id]);

      final open = await families.watchOpenInvites(family.id).first;
      expect(open.map((c) => c.code), [invite.code]);

      await families.joinAsElder(uid: 'fatma', code: invite.code);
      expect(await families.watchOpenInvites(family.id).first, isEmpty);
    });

    test('aile silinince alt koleksiyonlar ve kodlar da silinir', () async {
      await addFamilyUser('ahmet');
      final (family, _) =
          await families.createFamily(uid: 'ahmet', elderName: 'Fatma');
      final famRef = db.collection('families').doc(family.id);
      for (final sub in FamilyService.subcollections) {
        await famRef.collection(sub).add({'x': 1});
      }

      await families.deleteFamily(uid: 'ahmet', familyId: family.id);

      expect((await famRef.get()).exists, isFalse);
      for (final sub in FamilyService.subcollections) {
        expect((await famRef.collection(sub).get()).docs, isEmpty, reason: sub);
      }
      final invites = await db
          .collection('inviteCodes')
          .where('familyId', isEqualTo: family.id)
          .get();
      expect(invites.docs, isEmpty);
      final userDoc = await db.collection('users').doc('ahmet').get();
      expect(userDoc.data()!['familyIds'], isEmpty);
    });

    test('üye aileden ayrılır', () async {
      await addFamilyUser('ahmet');
      final (family, _) =
          await families.createFamily(uid: 'ahmet', elderName: 'Fatma');
      await families.leaveFamily(uid: 'ahmet', familyId: family.id);
      final famDoc = await db.collection('families').doc(family.id).get();
      expect(famDoc.data()!['memberUids'], isEmpty);
    });
  });

  group('AuthService', () {
    test('aile üyesi kaydı profil oluşturur, giriş profili döndürür', () async {
      final auth = MockFirebaseAuth();
      final service = AuthService(auth: auth, firestore: db, familyService: families);

      final user = await service.registerFamilyMember(
          email: ' ahmet@example.com ', password: 'sifre123', displayName: 'Ahmet');
      expect(user.role, UserRole.family);
      expect(user.email, 'ahmet@example.com');

      final doc = await db.collection('users').doc(user.uid).get();
      expect(doc.data()!['role'], 'family');
      expect(doc.data()!['familyIds'], isEmpty);

      final profile = await service.getAppUser(user.uid);
      expect(profile!.displayName, 'Ahmet');
    });

    test('kayıtta boş ad reddedilir', () async {
      final service = AuthService(
          auth: MockFirebaseAuth(), firestore: db, familyService: families);
      expect(
          service.registerFamilyMember(
              email: 'a@x.com', password: 'sifre123', displayName: ' '),
          throwsCode('invalid-name'));
    });

    test('yaşlı koduyla giriş: anonim oturum açılır ve aileye bağlanır', () async {
      await addFamilyUser('ahmet');
      final (family, invite) =
          await families.createFamily(uid: 'ahmet', elderName: 'Fatma');
      final auth = MockFirebaseAuth();
      final service = AuthService(auth: auth, firestore: db, familyService: families);

      final (user, joined) = await service.signInElderWithCode(invite.code);
      expect(auth.currentUser!.isAnonymous, isTrue);
      expect(user.role, UserRole.elder);
      expect(joined.id, family.id);
      expect(joined.elderUid, auth.currentUser!.uid);
    });

    test('yaşlı koduyla giriş başarısızsa oturum kapanır', () async {
      final auth = MockFirebaseAuth();
      final service = AuthService(auth: auth, firestore: db, familyService: families);
      await expectLater(
          service.signInElderWithCode('ZZZZZZ'), throwsCode('invite-not-found'));
      expect(auth.currentUser, isNull);
    });
  });
}
