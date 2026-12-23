// 5. adım: kullanıcı profili, aile oluşturma ve davet koduyla katılma kuralları.
import { after, before, beforeEach, describe, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { strict as assert } from 'node:assert';
import { medication, schedule, intakeLog } from './fixtures.js';
import {
  Timestamp, createEnv, inHours, seedFamily, seedInvite, serverTime,
} from './helpers.js';

let env;
before(async () => { env = await createEnv(); });
after(async () => { await env.cleanup(); });
beforeEach(async () => { await env.clearFirestore(); });

const as = (uid) => env.authenticatedContext(uid).firestore();
const anon = () => env.unauthenticatedContext().firestore();

// ----------------------------------------------------------------- users
describe('users', () => {
  test('aile üyesi kendi profilini oluşturur', async () => {
    await assertSucceeds(as('ahmet').doc('users/ahmet').set({
      role: 'family', displayName: 'Ahmet', email: 'a@x.com',
      familyIds: [], createdAt: serverTime(),
    }));
  });

  test('başkasının profilini oluşturamaz / okuyamaz', async () => {
    await assertFails(as('ahmet').doc('users/mehmet').set({
      role: 'family', displayName: 'X', familyIds: [], createdAt: serverTime(),
    }));
    await seedFamily(env);
    await assertFails(as('mehmet').doc('users/ahmet').get());
    await assertFails(anon().doc('users/ahmet').get());
  });

  test('kendini aileye ekleyerek kayıt olamaz', async () => {
    await seedFamily(env);
    await assertFails(as('mehmet').doc('users/mehmet').set({
      role: 'family', displayName: 'M', familyIds: ['fam1'], createdAt: serverTime(),
    }));
  });

  test('davet kodu olmadan yaşlı profili oluşturamaz', async () => {
    await seedFamily(env);
    await assertFails(as('fatma').doc('users/fatma').set({
      role: 'elder', displayName: 'Fatma', familyIds: ['fam1'], createdAt: serverTime(),
    }));
  });

  test('rolünü değiştiremez, üyesi olmadığı aileyi listesine ekleyemez', async () => {
    await seedFamily(env);
    await seedFamily(env, { familyId: 'fam2', memberUid: 'zeynep' });
    const db = as('ahmet');
    await assertFails(db.doc('users/ahmet').update({ role: 'elder' }));
    await assertFails(db.doc('users/ahmet').update({
      familyIds: ['fam1', 'fam2'],
    }));
    await assertSucceeds(db.doc('users/ahmet').update({ displayName: 'Ahmet Y.' }));
  });
});

// --------------------------------------------------------------- families
describe('families', () => {
  test('aile oluşturma (aile + profil + davet kodu tek işlemde)', async () => {
    await seedFamily(env, { familyId: 'eski' }); // ahmet profili var
    const db = as('ahmet');
    const batch = db.batch();
    batch.set(db.doc('families/yeni'), {
      elderName: 'Fatma', elderUid: null, memberUids: ['ahmet'],
      createdBy: 'ahmet', createdAt: serverTime(),
    });
    batch.update(db.doc('users/ahmet'), {
      familyIds: ['eski', 'yeni'],
    });
    batch.set(db.doc('inviteCodes/K7M2QX'), {
      familyId: 'yeni', elderName: 'Fatma', type: 'elder', createdBy: 'ahmet', createdAt: serverTime(),
      expiresAt: inHours(24), usedBy: null, usedAt: null,
    });
    await assertSucceeds(batch.commit());
  });

  test('aileye başkasını üye yazarak oluşturamaz', async () => {
    await assertFails(as('ahmet').doc('families/x').set({
      elderName: 'Fatma', elderUid: null, memberUids: ['ahmet', 'mehmet'],
      createdBy: 'ahmet', createdAt: serverTime(),
    }));
    await assertFails(as('ahmet').doc('families/x').set({
      elderName: 'Fatma', elderUid: 'ahmet', memberUids: ['ahmet'],
      createdBy: 'ahmet', createdAt: serverTime(),
    }));
  });

  test('üye ve yaşlı okur, yabancı okuyamaz', async () => {
    await seedFamily(env, { elderUid: 'fatma' });
    await assertSucceeds(as('ahmet').doc('families/fam1').get());
    await assertSucceeds(as('fatma').doc('families/fam1').get());
    await assertFails(as('mehmet').doc('families/fam1').get());
    await assertFails(anon().doc('families/fam1').get());
  });

  test('üye kendi ailelerini sorgulayabilir, başkasınınkini sorgulayamaz', async () => {
    await seedFamily(env);
    await assertSucceeds(as('ahmet').collection('families')
      .where('memberUids', 'array-contains', 'ahmet').get());
    await assertFails(as('mehmet').collection('families')
      .where('memberUids', 'array-contains', 'ahmet').get());
    await assertFails(as('mehmet').collection('families').get());
  });

  test('üye yaşlının adını değiştirir ama oluşturanı değiştiremez', async () => {
    await seedFamily(env);
    await assertSucceeds(as('ahmet').doc('families/fam1').update({ elderName: 'Fatma Y.' }));
    await assertFails(as('ahmet').doc('families/fam1').update({ createdBy: 'mehmet' }));
    await assertFails(as('mehmet').doc('families/fam1').update({ elderName: 'X' }));
  });

  test('üye kendini çıkarır, başkasını çıkaramaz', async () => {
    await seedFamily(env);
    await seedFamily(env, { memberUid: 'zeynep' }); // aynı aile, üye: zeynep
    await env.withSecurityRulesDisabled(async (ctx) => {
      await ctx.firestore().doc('families/fam1').update({ memberUids: ['ahmet', 'zeynep'] });
    });
    await assertFails(as('ahmet').doc('families/fam1').update({ memberUids: ['ahmet'] }));
    await assertSucceeds(as('ahmet').doc('families/fam1').update({ memberUids: ['zeynep'] }));
  });

  test('aileyi sadece üye siler', async () => {
    await seedFamily(env, { elderUid: 'fatma' });
    await assertFails(as('fatma').doc('families/fam1').delete());
    await assertFails(as('mehmet').doc('families/fam1').delete());
    await assertSucceeds(as('ahmet').doc('families/fam1').delete());
  });
});

// ------------------------------------------------------------ inviteCodes
describe('inviteCodes', () => {
  const invite = (over = {}) => ({
    familyId: 'fam1', elderName: 'Fatma', type: 'member', createdBy: 'ahmet', createdAt: serverTime(),
    expiresAt: inHours(24), usedBy: null, usedAt: null, ...over,
  });

  test('üye kod üretir; yabancı üretemez', async () => {
    await seedFamily(env);
    await assertSucceeds(as('ahmet').doc('inviteCodes/K7M2QX').set(invite()));
    await assertFails(as('mehmet').doc('inviteCodes/P4R8ST').set(invite({ createdBy: 'mehmet' })));
  });

  test('geçersiz kod biçimi, uzun süre veya kullanılmış kod üretilemez', async () => {
    await seedFamily(env);
    const db = as('ahmet');
    await assertFails(db.doc('inviteCodes/K7M2Q0').set(invite())); // 0 yok
    await assertFails(db.doc('inviteCodes/K7M2QXX').set(invite())); // 7 karakter
    await assertFails(db.doc('inviteCodes/K7M2QX').set(invite({ expiresAt: inHours(72) })));
    await assertFails(db.doc('inviteCodes/K7M2QX').set(invite({ usedBy: 'ahmet' })));
  });

  test('oturum açan herkes tek kodu okur; giriş yapmayan okuyamaz', async () => {
    await seedFamily(env);
    await seedInvite(env, 'K7M2QX');
    await assertSucceeds(as('yabanci').doc('inviteCodes/K7M2QX').get());
    await assertSucceeds(as('yabanci').doc('inviteCodes/YOKKOD').get()); // olmayan kod
    await assertFails(anon().doc('inviteCodes/K7M2QX').get());
  });

  test('kodları sadece ailenin üyesi listeler', async () => {
    await seedFamily(env);
    await seedInvite(env, 'K7M2QX');
    await assertSucceeds(as('ahmet').collection('inviteCodes')
      .where('familyId', '==', 'fam1').where('usedBy', '==', null).get());
    await assertFails(as('mehmet').collection('inviteCodes')
      .where('familyId', '==', 'fam1').get());
    await assertFails(as('ahmet').collection('inviteCodes').get());
  });
});

// ---------------------------------------------------- Koda katılma akışı
describe('davet koduyla katılma', () => {
  function elderJoin(db, uid, code, familyId = 'fam1') {
    const batch = db.batch();
    batch.update(db.doc(`inviteCodes/${code}`), { usedBy: uid, usedAt: serverTime() });
    batch.update(db.doc(`families/${familyId}`), { elderUid: uid, joinedWithCode: code });
    batch.set(db.doc(`users/${uid}`), {
      role: 'elder', displayName: 'Fatma', familyIds: [familyId], createdAt: serverTime(),
    });
    return batch.commit();
  }

  function memberJoin(db, uid, code, members, familyId = 'fam1') {
    const batch = db.batch();
    batch.update(db.doc(`inviteCodes/${code}`), { usedBy: uid, usedAt: serverTime() });
    batch.update(db.doc(`families/${familyId}`), { memberUids: members, joinedWithCode: code });
    batch.update(db.doc(`users/${uid}`), { familyIds: [familyId] });
    return batch.commit();
  }

  test('yaşlı geçerli kodla bağlanır ve sonra aileyi okuyabilir', async () => {
    await seedFamily(env);
    await seedInvite(env, 'K7M2QX', { type: 'elder' });
    await assertSucceeds(elderJoin(as('fatma'), 'fatma', 'K7M2QX'));
    await assertSucceeds(as('fatma').doc('families/fam1').get());
    await assertSucceeds(as('fatma').doc('users/fatma').get());
  });

  test('eski yaşlı aynı aileye yeniden bağlanırken createdAt değişemez', async () => {
    await seedFamily(env);
    await seedInvite(env, 'K7M2QX');
    const db = as('fatma');
    await assertSucceeds(elderJoin(db, 'fatma', 'K7M2QX'));
    await seedInvite(env, 'P4R8ST');
    await assertFails(elderJoin(db, 'fatma', 'P4R8ST'));
    const batch = db.batch();
    batch.update(db.doc('inviteCodes/P4R8ST'), { usedBy: 'fatma', usedAt: serverTime() });
    batch.update(db.doc('families/fam1'), { elderUid: 'fatma', joinedWithCode: 'P4R8ST' });
    batch.update(db.doc('users/fatma'), { displayName: 'Fatma' });
    await assertSucceeds(batch.commit());
    await assertSucceeds(db.collection('families/fam1/healthRecords').get());
  });

  test('aile ilacı yaşlıya, alındı kaydı aileye canlı ulaşır', {timeout: 15000}, async () => {
    await seedFamily(env);
    await seedInvite(env, 'K7M2QX');
    const elder = as('fatma'), family = as('ahmet');
    await elderJoin(elder, 'fatma', 'K7M2QX');
    function watch(db, path) {
      return new Promise((resolve, reject) => {
        const stop = db.doc('families/fam1/' + path).onSnapshot(snap => {
          if (snap.exists && !snap.metadata.fromCache) {
            stop();
            resolve(snap.data());
          }
        }, reject);
      });
    }
    const med = watch(elder, 'medications/m1');
    const time = watch(elder, 'schedules/s1');
    const batch = family.batch();
    batch.set(family.doc('families/fam1/medications/m1'), medication({ createdBy: 'ahmet' }));
    batch.set(family.doc('families/fam1/schedules/s1'), schedule());
    await assertSucceeds(batch.commit());
    assert.equal((await med).customName, 'Tansiyon');
    assert.equal((await time).time, '08:30');
    const path = 'intakeLogs/s1_2026-11-13';
    const log = watch(family, path);
    await assertSucceeds(elder.doc('families/fam1/' + path).set(intakeLog()));
    assert.equal((await log).status, 'taken');
  });

  test('yaşlı bağlanmadan önce aileyi okuyamaz (adını koddan öğrenir)', async () => {
    await seedFamily(env);
    await seedInvite(env, 'K7M2QX', { type: 'elder' });
    await assertFails(as('fatma').doc('families/fam1').get());
    await assertSucceeds(as('fatma').doc('inviteCodes/K7M2QX').get());
  });

  test('yaşlının telefonu değişince yeni kodla yeni telefon bağlanır', async () => {
    await seedFamily(env, { elderUid: 'eski_telefon' });
    await seedInvite(env, 'K7M2QX', { type: 'elder' });
    await assertSucceeds(elderJoin(as('yeni_telefon'), 'yeni_telefon', 'K7M2QX'));
  });

  test('süresi dolmuş, kullanılmış veya yanlış türdeki kodla bağlanamaz', async () => {
    await seedFamily(env);
    await seedInvite(env, 'AAAAAA', { type: 'elder', expiresAt: inHours(-1) });
    await seedInvite(env, 'BBBBBB', { type: 'elder', usedBy: 'baskasi' });
    await seedInvite(env, 'CCCCCC', { type: 'member' });
    await assertFails(elderJoin(as('fatma'), 'fatma', 'AAAAAA'));
    await assertFails(elderJoin(as('fatma'), 'fatma', 'BBBBBB'));
    await assertFails(elderJoin(as('fatma'), 'fatma', 'CCCCCC'));
  });

  test('başka ailenin koduyla bu aileye bağlanamaz', async () => {
    await seedFamily(env);
    await seedFamily(env, { familyId: 'fam2', memberUid: 'zeynep' });
    await seedInvite(env, 'K7M2QX', { type: 'elder', familyId: 'fam2' });
    await assertFails(elderJoin(as('fatma'), 'fatma', 'K7M2QX', 'fam1'));
  });

  test('kodu kullanmadan aileye kendini yaşlı olarak yazamaz', async () => {
    await seedFamily(env);
    await seedInvite(env, 'K7M2QX', { type: 'elder' });
    await assertFails(as('fatma').doc('families/fam1').update({
      elderUid: 'fatma', joinedWithCode: 'K7M2QX',
    }));
  });

  test('kodu başkası adına kullanamaz', async () => {
    await seedFamily(env);
    await seedInvite(env, 'K7M2QX', { type: 'elder' });
    await assertFails(as('fatma').doc('inviteCodes/K7M2QX').update({
      usedBy: 'baskasi', usedAt: serverTime(),
    }));
  });

  test('yeni aile üyesi "member" koduyla katılır', async () => {
    await seedFamily(env);
    await seedInvite(env, 'P4R8ST', { type: 'member' });
    await env.withSecurityRulesDisabled(async (ctx) => {
      await ctx.firestore().doc('users/zeynep').set({
        role: 'family', displayName: 'Zeynep', familyIds: [], createdAt: Timestamp.now(),
      });
    });
    await assertSucceeds(memberJoin(as('zeynep'), 'zeynep', 'P4R8ST', ['ahmet', 'zeynep']));
    await assertSucceeds(as('zeynep').doc('families/fam1').get());
  });

  test('katılırken başkasını da üye yapamaz', async () => {
    await seedFamily(env);
    await seedInvite(env, 'P4R8ST', { type: 'member' });
    await env.withSecurityRulesDisabled(async (ctx) => {
      await ctx.firestore().doc('users/zeynep').set({
        role: 'family', displayName: 'Zeynep', familyIds: [], createdAt: Timestamp.now(),
      });
    });
    await assertFails(memberJoin(as('zeynep'), 'zeynep', 'P4R8ST', ['ahmet', 'zeynep', 'mehmet']));
  });
});

// Alt koleksiyonlara erişim ve alan doğrulamaları: care_data.test.js ve
// validation.test.js.
