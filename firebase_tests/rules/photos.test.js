// 8. adım: ilaç fotoğrafları (families/{id}/medicationPhotos/{medicationId}).
// MedicationPhotoRepository'nin yaptığı toplu yazmalar kurallarla denenir.
import { after, before, beforeEach, describe, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { Blob, Timestamp, createEnv, seed, seedFamily, serverTime } from './helpers.js';
import { F, jpegBytes, medication, photo } from './fixtures.js';

let env;
before(async () => { env = await createEnv(); });
after(async () => { await env.cleanup(); });
beforeEach(async () => {
  await env.clearFirestore();
  await seedFamily(env, { elderUid: 'fatma' }); // üye: ahmet, yaşlı: fatma
  await seed(env, (db) => db.doc(`${F}/medications/m1`).set(
    medication({ createdAt: Timestamp.now(), updatedAt: Timestamp.now() })));
});

const as = (uid) => env.authenticatedContext(uid).firestore();
const photoPath = 'medicationPhotos/m1';

// savePhoto: fotoğraf + ilaçtaki photoPath tek işlemde.
const savePhoto = (uid, data = photo({ updatedBy: uid }), medId = 'm1') => {
  const db = as(uid);
  return db.batch()
    .set(db.doc(`${F}/medicationPhotos/${medId}`), data)
    .update(db.doc(`${F}/medications/${medId}`), {
      photoPath: `medicationPhotos/${medId}`, updatedAt: serverTime(),
    })
    .commit();
};

describe('fotoğraf kaydetme', () => {
  test('yaşlı ve aile üyesi fotoğraf ekler / değiştirir', async () => {
    await assertSucceeds(savePhoto('fatma'));
    await assertSucceeds(savePhoto('ahmet'));
  });

  test('yabancı fotoğraf ekleyemez, okuyamaz', async () => {
    await assertSucceeds(savePhoto('fatma'));
    await assertFails(savePhoto('mehmet'));
    await assertFails(as('mehmet').doc(`${F}/medicationPhotos/m1`).get());
    await assertSucceeds(as('ahmet').doc(`${F}/medicationPhotos/m1`).get());
  });

  test('olmayan bir ilaca fotoğraf eklenemez', async () => {
    const db = as('fatma');
    await assertFails(db.doc(`${F}/medicationPhotos/yok`).set(photo()));
  });

  test('700 KB sınırı', async () => {
    const big = Blob.fromUint8Array(jpegBytes(700 * 1024 + 1));
    await assertFails(savePhoto('fatma', photo({ data: big })));
    const max = Blob.fromUint8Array(jpegBytes(700 * 1024));
    await assertSucceeds(savePhoto('fatma', photo({ data: max })));
  });

  test('alanlar doğru olmalı', async () => {
    await assertFails(savePhoto('fatma', photo({ data: 'base64metin', sizeBytes: 11 })));
    await assertFails(savePhoto('fatma', photo({ sizeBytes: 1 })));
    await assertFails(savePhoto('fatma', photo({ contentType: 'image/gif' })));
    await assertFails(savePhoto('fatma', photo({ width: 0 })));
    await assertFails(savePhoto('fatma', photo({ exif: 'konum' })));
    await assertFails(savePhoto('fatma', photo({ updatedBy: 'ahmet' })));
    await assertFails(savePhoto('fatma', photo({ updatedAt: Timestamp.now() })));
  });
});

describe('photoPath alanı', () => {
  test('yalnızca kendi fotoğraf belgesini gösterebilir', async () => {
    const ref = as('fatma').doc(`${F}/medications/m1`);
    await assertFails(ref.update({ photoPath: 'medicationPhotos/m2', updatedAt: serverTime() }));
    await assertFails(ref.update({ photoPath: 'https://ornek.com/a.jpg', updatedAt: serverTime() }));
    await assertSucceeds(ref.update({ photoPath, updatedAt: serverTime() }));
  });
});

describe('fotoğraf silme', () => {
  beforeEach(async () => {
    await seed(env, async (db) => {
      await db.doc(`${F}/medicationPhotos/m1`).set(photo({ updatedAt: Timestamp.now() }));
      await db.doc(`${F}/medications/m1`).update({ photoPath });
    });
  });

  const deletePhoto = (uid) => {
    const db = as(uid);
    return db.batch()
      .delete(db.doc(`${F}/medicationPhotos/m1`))
      .update(db.doc(`${F}/medications/m1`), { photoPath: null, updatedAt: serverTime() })
      .commit();
  };

  test('yaşlı ve aile üyesi fotoğrafı kaldırabilir; yabancı kaldıramaz', async () => {
    await assertFails(deletePhoto('mehmet'));
    await assertSucceeds(deletePhoto('fatma'));
  });

  test('aile üyesi ilacı fotoğrafıyla birlikte siler', async () => {
    const db = as('ahmet');
    await assertSucceeds(db.batch()
      .delete(db.doc(`${F}/medicationPhotos/m1`))
      .delete(db.doc(`${F}/medications/m1`))
      .commit());
  });
});
