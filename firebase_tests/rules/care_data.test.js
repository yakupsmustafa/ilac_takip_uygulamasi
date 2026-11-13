// 6. adım: repository'lerin yaptığı okuma/yazma işlemlerinin kurallarla denenmesi.
import { after, before, beforeEach, describe, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { Timestamp, createEnv, seed, seedFamily, serverTime } from './helpers.js';

let env;
before(async () => { env = await createEnv(); });
after(async () => { await env.cleanup(); });
beforeEach(async () => {
  await env.clearFirestore();
  await seedFamily(env, { elderUid: 'fatma' }); // üye: ahmet, yaşlı: fatma
});

const as = (uid) => env.authenticatedContext(uid).firestore();
const F = 'families/fam1';

const medication = (over = {}) => ({
  customName: 'Tansiyon', officialName: null, barcode: null, activeIngredient: null,
  purpose: null, dosage: '1 tablet', mealRelation: 'ac', colorTag: 'kirmizi',
  pillShape: 'yuvarlak', visualDescription: null, expiryMonth: '2028-12',
  photoPath: null, notifyFamilyOnTaken: false, note: null, active: true,
  createdBy: 'fatma', createdAt: serverTime(), updatedAt: serverTime(), ...over,
});
const schedule = (over = {}) => ({
  medicationId: 'm1', time: '08:30', timeSlot: 'sabah', daysOfWeek: [],
  startDate: '2026-11-13', endDate: null, active: true, createdAt: serverTime(), ...over,
});
const intakeLog = (over = {}) => ({
  medicationId: 'm1', scheduleId: 's1', medicationName: 'Tansiyon',
  scheduledDate: '2026-11-13', scheduledTime: '08:30', status: 'taken',
  takenAt: serverTime(), recordedBy: 'fatma', source: 'elder', ...over,
});

describe('ilaçlar ve saatler', () => {
  test('yaşlı ilacı saatleriyle tek işlemde ekler (saveWithTimes)', async () => {
    const db = as('fatma');
    const batch = db.batch();
    batch.set(db.doc(`${F}/medications/m1`), medication());
    batch.set(db.doc(`${F}/schedules/s1`), schedule());
    batch.set(db.doc(`${F}/schedules/s2`), schedule({ time: '20:00', timeSlot: 'aksam' }));
    await assertSucceeds(batch.commit());
  });

  test('yaşlı saati pasifleştirir ama silemez; üye silebilir', async () => {
    await seed(env, async (db) => {
      await db.doc(`${F}/schedules/s1`).set({ ...schedule(), createdAt: Timestamp.now() });
    });
    await assertSucceeds(as('fatma').doc(`${F}/schedules/s1`).update({ active: false }));
    await assertFails(as('fatma').doc(`${F}/schedules/s1`).delete());
    await assertSucceeds(as('ahmet').doc(`${F}/schedules/s1`).delete());
  });

  test('ilacın saatleri sorgulanır (getSchedulesOf)', async () => {
    await assertSucceeds(as('fatma').collection(`${F}/schedules`)
      .where('medicationId', '==', 'm1').get());
    await assertFails(as('mehmet').collection(`${F}/schedules`)
      .where('medicationId', '==', 'm1').get());
  });
});

describe('alım kayıtları', () => {
  test('yaşlı "aldım" der (işlem içinde oku + yaz)', async () => {
    const db = as('fatma');
    const ref = db.doc(`${F}/intakeLogs/s1_2026-11-13`);
    await assertSucceeds(db.runTransaction(async (tx) => {
      const snap = await tx.get(ref);
      if (!snap.exists) tx.set(ref, intakeLog());
    }));
  });

  test('yabancı işaretleme yapamaz ve okuyamaz', async () => {
    await assertFails(as('mehmet').doc(`${F}/intakeLogs/s1_2026-11-13`)
      .set(intakeLog({ recordedBy: 'mehmet' })));
    await assertFails(as('mehmet').collection(`${F}/intakeLogs`)
      .where('scheduledDate', '==', '2026-11-13').get());
  });

  test('geri alma: yaşlı kendi kaydını siler, ailenin kaydını silemez', async () => {
    await seed(env, async (db) => {
      await db.doc(`${F}/intakeLogs/s1_2026-11-13`).set({ ...intakeLog(), takenAt: Timestamp.now() });
      await db.doc(`${F}/intakeLogs/s2_2026-11-13`).set({
        ...intakeLog({ scheduleId: 's2', recordedBy: 'ahmet', source: 'family' }), takenAt: Timestamp.now(),
      });
    });
    await assertSucceeds(as('fatma').doc(`${F}/intakeLogs/s1_2026-11-13`).delete());
    await assertFails(as('fatma').doc(`${F}/intakeLogs/s2_2026-11-13`).delete());
    await assertSucceeds(as('ahmet').doc(`${F}/intakeLogs/s2_2026-11-13`).delete());
  });

  test('geçmiş sorgusu (son 30 gün) üye ve yaşlıya açık', async () => {
    const q = (db) => db.collection(`${F}/intakeLogs`).where('scheduledDate', '>=', '2026-10-14').get();
    await assertSucceeds(q(as('ahmet')));
    await assertSucceeds(q(as('fatma')));
  });
});

describe('acil kişiler ve sağlık ölçümleri', () => {
  test('yaşlı acil kişi ekler; öncelikli kişiler sorgulanır', async () => {
    await assertSucceeds(as('fatma').doc(`${F}/emergencyContacts/c1`).set({
      name: 'Ahmet', relationship: 'Oğlum', phoneNumber: '05550000002',
      isPrimary: true, createdAt: serverTime(),
    }));
    await assertSucceeds(as('ahmet').collection(`${F}/emergencyContacts`)
      .where('isPrimary', '==', true).get());
    await assertFails(as('mehmet').collection(`${F}/emergencyContacts`).get());
  });

  test('ölçümler tarihe göre sıralı okunur; yabancı okuyamaz', async () => {
    await assertSucceeds(as('fatma').doc(`${F}/healthRecords/r1`).set({
      measuredAt: Timestamp.now(), systolic: 120, diastolic: 80, note: null, recordedBy: 'fatma',
    }));
    const q = (db) => db.collection(`${F}/healthRecords`).orderBy('measuredAt', 'desc').limit(1).get();
    await assertSucceeds(q(as('ahmet')));
    await assertFails(q(as('mehmet')));
  });
});
