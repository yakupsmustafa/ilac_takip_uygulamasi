// Firebase Emulator'a örnek veri yükler (gerçek Firebase'e DOKUNMAZ).
//
// Kullanım (README "Örnek veri" bölümü):
//   1. terminal:  firebase emulators:start
//   2. terminal:  npm --prefix firebase_tests run seed
//   Uygulama:     flutter run -d chrome -t lib/main_auth_demo.dart --dart-define=USE_EMULATOR=true
//
// Yüklenenler: bir aile üyesi hesabı, "Ayşe Teyze" ailesi, 3 ilaç (5 saat),
// son 7 günün alım kayıtları, 2 acil kişi, 5 tansiyon/nabız ölçümü ve
// yaşlının telefonunu bağlamak için geçerli bir davet kodu.
// Her çalıştırmada emülatördeki eski veriler silinip yeniden yüklenir.
import { initializeTestEnvironment } from '@firebase/rules-unit-testing';
import firebase from 'firebase/compat/app';
import 'firebase/compat/firestore';

const { Timestamp } = firebase.firestore;

// Uygulama emülatöre bu proje kimliğiyle bağlanır (.firebaserc).
const PROJECT_ID = process.env.SEED_PROJECT_ID ?? 'ilac-takip-46e1d';
const presentation = process.argv.includes('--presentation');
if (presentation && PROJECT_ID !== 'demo-ilac-takip') {
  throw new Error('Sunum yalnızca demo-ilac-takip projesinde çalışır.');
}
const HOST = '127.0.0.1'; // yalnızca bu bilgisayardaki emülatör
const AUTH_PORT = 9099;
const FIRESTORE_PORT = 8080;

// Yalnızca emülatörde geçerli deneme hesabı (gerçek bir hesap değildir).
const DEMO_EMAIL = 'aile@demo.test';
const DEMO_PASSWORD = 'demo1234';
const DEMO_NAME = 'Ahmet (deneme)';
const FAMILY_ID = 'demo-aile';
const ELDER_NAME = 'Ayşe Teyze';
const INVITE_CODE = 'DEMA27'; // karışıklık yaratan 0, O, 1, I, L yok

const authUrl = (path) => `http://${HOST}:${AUTH_PORT}${path}`;

async function checkEmulators() {
  try {
    await fetch(`http://${HOST}:${FIRESTORE_PORT}/`);
    await fetch(authUrl('/'));
  } catch {
    console.error('Emülatörler çalışmıyor. Önce başka bir terminalde: firebase emulators:start');
    process.exit(1);
  }
}

async function resetAuth() {
  await fetch(authUrl(`/emulator/v1/projects/${PROJECT_ID}/accounts`), { method: 'DELETE' });
}

async function createDemoUser() {
  const res = await fetch(
    authUrl('/identitytoolkit.googleapis.com/v1/accounts:signUp?key=emulator'),
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email: DEMO_EMAIL, password: DEMO_PASSWORD, returnSecureToken: true }),
    },
  );
  const body = await res.json();
  if (!res.ok) throw new Error(`Hesap oluşturulamadı: ${JSON.stringify(body)}`);
  return body.localId;
}

// Uygulamadaki Formats.dayKey ile aynı: yerel saate göre "YYYY-MM-DD".
const pad = (n) => String(n).padStart(2, '0');
const dayKey = (d) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
const daysAgo = (n, hour = 12, minute = 0) => {
  const d = new Date();
  d.setDate(d.getDate() - n);
  d.setHours(hour, minute, 0, 0);
  return d;
};
const ts = (d) => Timestamp.fromDate(d);
const timeSlot = (hour) => (hour >= 5 && hour <= 10 ? 'sabah'
  : hour >= 11 && hour <= 15 ? 'ogle'
    : hour >= 16 && hour <= 20 ? 'aksam' : 'gece');

const MEDICATIONS = [
  {
    id: 'tansiyon', times: ['08:00', '20:00'],
    data: {
      customName: 'Tansiyon ilacı', officialName: null, dosage: '1 tablet', mealRelation: 'tok',
      colorTag: 'kirmizi', pillShape: 'yuvarlak', purpose: 'Yüksek tansiyon',
      visualDescription: 'Küçük beyaz yuvarlak hap', expiryMonth: '2027-06',
      notifyFamilyOnTaken: true, note: null,
    },
  },
  {
    id: 'seker', times: ['08:30', '13:00', '19:30'],
    data: {
      customName: 'Şeker ilacı', officialName: null, dosage: '1 tablet', mealRelation: 'tok',
      colorTag: 'mavi', pillShape: 'yuvarlak', purpose: 'Diyabet',
      visualDescription: 'Mavi kutu', expiryMonth: '2027-02',
      notifyFamilyOnTaken: false, note: 'Yemekle birlikte',
    },
  },
  {
    id: 'vitamin', times: ['10:00'],
    data: {
      customName: 'D vitamini', officialName: null, dosage: '5 damla', mealRelation: 'farketmez',
      colorTag: 'sari', pillShape: 'damla', purpose: null,
      visualDescription: 'Sarı damlalık şişe', expiryMonth: '2026-12',
      notifyFamilyOnTaken: false, note: null,
    },
  },
];

async function seedFirestore(uid) {
  const env = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: { host: HOST, port: FIRESTORE_PORT },
  });
  if (!presentation) await env.clearFirestore();

  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    const F = `families/${FAMILY_ID}`;
    const batch = db.batch();
    const set = (path, data) => batch.set(db.doc(path), data);
    const weekAgo = ts(daysAgo(8));

    set(`users/${uid}`, {
      role: 'family', displayName: DEMO_NAME, email: DEMO_EMAIL,
      familyIds: [FAMILY_ID], createdAt: weekAgo,
    });
    set(F, {
      elderName: ELDER_NAME, elderUid: null, memberUids: [uid], createdBy: uid, createdAt: weekAgo,
    });

    // İlaçlar ve saatleri; son 7 günün kayıtları (bazıları atlanmış/unutulmuş).
    let logCount = 0;
    for (const [mi, med] of MEDICATIONS.entries()) {
      set(`${F}/medications/${med.id}`, {
        barcode: null, activeIngredient: null, photoPath: null, active: true,
        ...med.data, createdBy: uid, createdAt: weekAgo, updatedAt: weekAgo,
      });
      for (const time of med.times) {
        const [h, m] = time.split(':').map(Number);
        const scheduleId = `${med.id}-${time.replace(':', '')}`;
        set(`${F}/schedules/${scheduleId}`, {
          medicationId: med.id, time, timeSlot: timeSlot(h), daysOfWeek: [],
          startDate: dayKey(daysAgo(8)), endDate: null, active: true, createdAt: weekAgo,
        });
        for (let n = 7; n >= 1; n--) {
          const k = (n + mi + h) % 9;
          if (k === 0) continue; // unutulmuş doz (kayıt yok → "alınmadı")
          const status = k === 1 ? 'skipped' : 'taken';
          const day = daysAgo(n, h, m);
          set(`${F}/intakeLogs/${scheduleId}_${dayKey(day)}`, {
            medicationId: med.id, scheduleId, medicationName: med.data.customName,
            scheduledDate: dayKey(day), scheduledTime: time, status,
            takenAt: ts(new Date(day.getTime() + (5 + k) * 60000)),
            recordedBy: uid, source: 'family',
          });
          logCount++;
        }
      }
    }

    set(`${F}/emergencyContacts/oglu`, {
      name: 'Ahmet', relationship: 'Oğlu', phoneNumber: '05550000001', isPrimary: true, createdAt: weekAgo,
    });
    set(`${F}/emergencyContacts/komsu`, {
      name: 'Fatma Hanım', relationship: 'Komşu', phoneNumber: '05550000002', isPrimary: false, createdAt: weekAgo,
    });

    const readings = [[128, 82, 74], [135, 85, 78], [122, 79, 70], [140, 88, 80], [126, 80, 72]];
    readings.forEach(([systolic, diastolic, pulse], i) => {
      set(`${F}/healthRecords/olcum-${i + 1}`, {
        measuredAt: ts(daysAgo(i + 1, 9, 15)), systolic, diastolic, pulse,
        note: i === 3 ? 'Sabah biraz baş ağrısı vardı' : null, recordedBy: uid,
      });
    });

    set(`inviteCodes/${INVITE_CODE}`, {
      familyId: FAMILY_ID, elderName: ELDER_NAME, type: 'elder', createdBy: uid,
      createdAt: Timestamp.now(), expiresAt: Timestamp.fromMillis(Date.now() + 24 * 3600 * 1000),
      usedBy: null, usedAt: null,
    });

    await batch.commit();
    console.log(`  ${MEDICATIONS.length} ilaç, ${logCount} alım kaydı, 2 acil kişi, ${readings.length} ölçüm`);
  });
  await env.cleanup();
}

await checkEmulators();
if (presentation) {
  const res = await fetch(
    `http://${HOST}:${FIRESTORE_PORT}/v1/projects/${PROJECT_ID}/databases/(default)/documents:listCollectionIds`,
    { method: 'POST', headers: { Authorization: 'Bearer owner', 'Content-Type': 'application/json' }, body: '{}' },
  );
  if (!res.ok || (await res.json()).collectionIds?.length) {
    throw new Error('Boş bir demo veritabanı gerekli.');
  }
} else {
  await resetAuth();
}
const uid = await createDemoUser();
console.log(`Emülatöre örnek veri yükleniyor (proje: ${PROJECT_ID})`);
await seedFirestore(uid);
console.log(`
Hazır.
  Aile üyesi girişi : ${DEMO_EMAIL} / ${DEMO_PASSWORD}
  Yaşlı davet kodu  : ${INVITE_CODE} (24 saat geçerli)
  Verileri görmek   : http://localhost:4000/firestore
`);
