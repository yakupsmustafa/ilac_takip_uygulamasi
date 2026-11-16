// 7. adım: alt koleksiyonların alan doğrulamaları. Her test geçerli bir
// belgeden (fixtures.js) başlar ve tek bir alanı bozar.
import { after, before, beforeEach, describe, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { Timestamp, createEnv, seed, seedFamily, serverTime } from './helpers.js';
import { F, contact, healthRecord, intakeLog, medication, schedule } from './fixtures.js';

let env;
before(async () => { env = await createEnv(); });
after(async () => { await env.cleanup(); });
beforeEach(async () => {
  await env.clearFirestore();
  await seedFamily(env, { elderUid: 'fatma' }); // üye: ahmet, yaşlı: fatma
});

const as = (uid) => env.authenticatedContext(uid).firestore();
const hoursAgo = (h) => Timestamp.fromMillis(Date.now() - h * 3600 * 1000);
const put = (path, data) => seed(env, (db) => db.doc(path).set(data));

// ---------------------------------------------------------------- medications
describe('ilaç alanları', () => {
  const add = (uid, data, id = 'm1') => as(uid).doc(`${F}/medications/${id}`).set(data);

  test('uygulamanın yazdığı belge geçer (üye ve yaşlı)', async () => {
    await assertSucceeds(add('fatma', medication()));
    await assertSucceeds(add('ahmet', medication({ createdBy: 'ahmet' }), 'm2'));
  });

  test('yalnızca zorunlu alanlarla da geçer', async () => {
    await assertSucceeds(add('fatma', {
      customName: 'Vitamin', active: true, createdBy: 'fatma',
      createdAt: serverTime(), updatedAt: serverTime(),
    }));
  });

  test('başkası adına oluşturulamaz', async () => {
    await assertFails(add('fatma', medication({ createdBy: 'ahmet' })));
  });

  test('bilinmeyen alan reddedilir', async () => {
    await assertFails(add('fatma', medication({ fiyat: 50 })));
  });

  test('ad boş, boşluklu veya çok uzun olamaz', async () => {
    await assertFails(add('fatma', medication({ customName: '' })));
    await assertFails(add('fatma', medication({ customName: '   ' })));
    await assertFails(add('fatma', medication({ customName: 'a'.repeat(101) })));
    await assertSucceeds(add('fatma', medication({ customName: 'a'.repeat(100) })));
  });

  test('kod listesi dışındaki değerler reddedilir', async () => {
    await assertFails(add('fatma', medication({ mealRelation: 'aksam' })));
    await assertFails(add('fatma', medication({ colorTag: 'pembe' })));
    await assertFails(add('fatma', medication({ pillShape: 'iğne' })));
  });

  test('son kullanma ayı YYYY-MM olmalı', async () => {
    await assertFails(add('fatma', medication({ expiryMonth: '2028-13' })));
    await assertFails(add('fatma', medication({ expiryMonth: '12/2028' })));
    await assertSucceeds(add('fatma', medication({ expiryMonth: null })));
  });

  test('tipler doğru olmalı; zaman damgası sunucu saati olmalı', async () => {
    await assertFails(add('fatma', medication({ active: 'evet' })));
    await assertFails(add('fatma', medication({ notifyFamilyOnTaken: 1 })));
    await assertFails(add('fatma', medication({ createdAt: hoursAgo(5) })));
  });

  test('güncelleme: updatedAt yenilenmeli, oluşturan değişmez', async () => {
    await put(`${F}/medications/m1`, medication({ createdAt: hoursAgo(1), updatedAt: hoursAgo(1) }));
    const ref = as('ahmet').doc(`${F}/medications/m1`);
    await assertSucceeds(ref.update({ dosage: '2 tablet', updatedAt: serverTime() }));
    await assertFails(ref.update({ dosage: '3 tablet' }));
    await assertFails(ref.update({ createdBy: 'ahmet', updatedAt: serverTime() }));
    await assertFails(ref.update({ colorTag: 'pembe', updatedAt: serverTime() }));
  });

  test('yaşlı ilacı silemez (pasifleştirir), üye silebilir', async () => {
    await put(`${F}/medications/m1`, medication({ createdAt: hoursAgo(1), updatedAt: hoursAgo(1) }));
    await assertFails(as('fatma').doc(`${F}/medications/m1`).delete());
    await assertSucceeds(as('fatma').doc(`${F}/medications/m1`)
      .update({ active: false, updatedAt: serverTime() }));
    await assertSucceeds(as('ahmet').doc(`${F}/medications/m1`).delete());
  });
});

// ------------------------------------------------------------------ schedules
describe('saat alanları', () => {
  beforeEach(async () => {
    await put(`${F}/medications/m1`, medication({ createdAt: hoursAgo(1), updatedAt: hoursAgo(1) }));
  });
  const add = (data, id = 's1') => as('fatma').doc(`${F}/schedules/${id}`).set(data);

  test('geçerli saat eklenir; günler seçilebilir', async () => {
    await assertSucceeds(add(schedule()));
    await assertSucceeds(add(schedule({ daysOfWeek: [1, 3, 5], endDate: '2026-12-31' }), 's2'));
  });

  test('olmayan bir ilaca saat eklenemez', async () => {
    await assertFails(add(schedule({ medicationId: 'yok' })));
  });

  test('saat SS:dd biçiminde olmalı', async () => {
    await assertFails(add(schedule({ time: '24:00' })));
    await assertFails(add(schedule({ time: '8:30' })));
    await assertFails(add(schedule({ time: '08:60' })));
  });

  test('vakit ve günler geçerli olmalı', async () => {
    await assertFails(add(schedule({ timeSlot: 'kahvalti' })));
    await assertFails(add(schedule({ daysOfWeek: [0] })));
    await assertFails(add(schedule({ daysOfWeek: [8] })));
    await assertFails(add(schedule({ daysOfWeek: [1, 1] })));
    await assertFails(add(schedule({ daysOfWeek: 'her gün' })));
  });

  test('tarihler geçerli olmalı; bitiş başlangıçtan önce olamaz', async () => {
    await assertFails(add(schedule({ startDate: '13.11.2026' })));
    await assertFails(add(schedule({ endDate: '2026-11-12' })));
    await assertSucceeds(add(schedule({ endDate: '2026-11-13' })));
  });

  test('güncelleme: kapatılabilir, günler/bitiş değişebilir; ilaç ve saat sabit', async () => {
    await put(`${F}/schedules/s1`, schedule({ createdAt: hoursAgo(1) }));
    const ref = as('fatma').doc(`${F}/schedules/s1`);
    await assertSucceeds(ref.update({ active: false }));
    await assertSucceeds(ref.update({ daysOfWeek: [6, 7], endDate: '2027-01-01' }));
    await assertFails(ref.update({ time: '09:00' }));
    await assertFails(ref.update({ medicationId: 'm2' }));
  });
});

// ----------------------------------------------------------------- intakeLogs
describe('alım kaydı alanları', () => {
  const add = (uid, data, id = 's1_2026-11-13') => as(uid).doc(`${F}/intakeLogs/${id}`).set(data);

  test('yaşlı kendi adına, aile üyesi "aile" kaynağıyla işaretler', async () => {
    await assertSucceeds(add('fatma', intakeLog()));
    await assertSucceeds(add('ahmet', intakeLog({ scheduleId: 's2', recordedBy: 'ahmet', source: 'family' }),
      's2_2026-11-13'));
  });

  test('belge kimliği saat ve günle uyuşmalı', async () => {
    await assertFails(add('fatma', intakeLog(), 's1_2026-11-14'));
    await assertFails(add('fatma', intakeLog(), 'rastgele'));
  });

  test('başkası adına kayıt yapılamaz', async () => {
    await assertFails(add('fatma', intakeLog({ recordedBy: 'ahmet' })));
  });

  test('kaynak rolle uyumlu olmalı', async () => {
    await assertFails(add('fatma', intakeLog({ source: 'family' })));
    await assertFails(add('ahmet', intakeLog({ recordedBy: 'ahmet', source: 'elder' })));
  });

  test('durum, saat ve zaman geçerli olmalı', async () => {
    await assertFails(add('fatma', intakeLog({ status: 'missed' })));
    await assertFails(add('fatma', intakeLog({ scheduledTime: '8:30' })));
    await assertFails(add('fatma', intakeLog({ takenAt: hoursAgo(3) })));
    await assertFails(add('fatma', intakeLog({ not: 'fazla alan' })));
  });

  test('doz kilidi: "alındı" kaydı değiştirilemez', async () => {
    await put(`${F}/intakeLogs/s1_2026-11-13`, intakeLog({ takenAt: hoursAgo(1) }));
    const ref = as('ahmet').doc(`${F}/intakeLogs/s1_2026-11-13`);
    await assertFails(ref.update({
      status: 'skipped', takenAt: serverTime(), recordedBy: 'ahmet', source: 'family',
    }));
    await assertFails(ref.set(intakeLog({ recordedBy: 'ahmet', source: 'family' })));
  });

  test('"atlandı" kaydı "alındı"ya çevrilebilir; diğer alanlar değişmez', async () => {
    await put(`${F}/intakeLogs/s1_2026-11-13`, intakeLog({ status: 'skipped', takenAt: hoursAgo(1) }));
    const ref = as('fatma').doc(`${F}/intakeLogs/s1_2026-11-13`);
    await assertFails(ref.update({
      status: 'taken', takenAt: serverTime(), recordedBy: 'fatma', source: 'elder', scheduledTime: '09:00',
    }));
    await assertSucceeds(ref.update({
      status: 'taken', takenAt: serverTime(), recordedBy: 'fatma', source: 'elder',
    }));
  });
});

// ---------------------------------------------------------- emergencyContacts
describe('acil kişi alanları', () => {
  const add = (data) => as('fatma').doc(`${F}/emergencyContacts/c1`).set(data);

  test('telefon yalnızca rakam (başta + olabilir), 7–15 hane', async () => {
    await assertSucceeds(add(contact({ phoneNumber: '+905550000002' })));
    await assertFails(add(contact({ phoneNumber: '0555 000 00 02' })));
    await assertFails(add(contact({ phoneNumber: '112' })));
    await assertFails(add(contact({ phoneNumber: '1'.repeat(16) })));
  });

  test('ad boş olamaz; yakınlık en fazla 50 karakter; fazla alan yok', async () => {
    await assertFails(add(contact({ name: ' ' })));
    await assertFails(add(contact({ relationship: 'a'.repeat(51) })));
    await assertFails(add(contact({ email: 'a@b.c' })));
    await assertFails(add(contact({ isPrimary: 'evet' })));
  });

  test('güncelleme: öncelik değişir, oluşturma zamanı değişmez', async () => {
    await put(`${F}/emergencyContacts/c1`, contact({ createdAt: hoursAgo(1) }));
    const ref = as('ahmet').doc(`${F}/emergencyContacts/c1`);
    await assertSucceeds(ref.update({ isPrimary: false }));
    await assertFails(ref.update({ createdAt: serverTime() }));
    await assertFails(ref.update({ phoneNumber: 'yok' }));
  });
});

// -------------------------------------------------------------- healthRecords
describe('sağlık ölçümü alanları', () => {
  const add = (uid, data) => as(uid).doc(`${F}/healthRecords/r1`).set(data);
  const only = (values) => ({ measuredAt: serverTime(), note: null, recordedBy: 'fatma', ...values });

  test('geçerli ölçümler: tansiyon, yalnız nabız, yalnız şeker, geçmiş tarih', async () => {
    await assertSucceeds(add('fatma', healthRecord()));
    await assertSucceeds(add('fatma', only({ pulse: 72 })));
    await assertSucceeds(add('fatma', only({ bloodSugar: 110, measuredAt: hoursAgo(48) })));
  });

  test('en az bir değer olmalı; tansiyon iki değerle girilir', async () => {
    await assertFails(add('fatma', only({})));
    await assertFails(add('fatma', only({ systolic: 120 })));
    await assertFails(add('fatma', only({ diastolic: 80 })));
  });

  test('değerler aralıkta, tam sayı ve mantıklı olmalı', async () => {
    await assertFails(add('fatma', healthRecord({ systolic: 400 })));
    await assertFails(add('fatma', healthRecord({ diastolic: 10 })));
    await assertFails(add('fatma', healthRecord({ systolic: 80, diastolic: 120 })));
    await assertFails(add('fatma', healthRecord({ systolic: 120.5 })));
    await assertFails(add('fatma', only({ pulse: 300 })));
    await assertFails(add('fatma', only({ bloodSugar: '110' })));
  });

  test('ileri tarihli ölçüm ve başkası adına kayıt reddedilir', async () => {
    await assertFails(add('fatma', healthRecord({
      measuredAt: Timestamp.fromMillis(Date.now() + 3 * 3600 * 1000),
    })));
    await assertFails(add('fatma', healthRecord({ recordedBy: 'ahmet' })));
  });

  test('güncellemede kaydeden kişi değişmez', async () => {
    await put(`${F}/healthRecords/r1`, healthRecord({ measuredAt: hoursAgo(1) }));
    const ref = as('ahmet').doc(`${F}/healthRecords/r1`);
    await assertSucceeds(ref.update({ note: 'Yemekten sonra' }));
    await assertFails(ref.update({ recordedBy: 'ahmet' }));
  });
});
