// Kural testleri için ortak yardımcılar.
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, resolve } from 'node:path';
import { initializeTestEnvironment } from '@firebase/rules-unit-testing';
import firebase from 'firebase/compat/app';
import 'firebase/compat/firestore';

const here = dirname(fileURLToPath(import.meta.url));
const rulesPath = resolve(here, '..', '..', 'firestore.rules');

export const { Blob, FieldValue, Timestamp } = firebase.firestore;
export const serverTime = () => FieldValue.serverTimestamp();
export const inHours = (h) => Timestamp.fromMillis(Date.now() + h * 3600 * 1000);

export async function createEnv() {
  return initializeTestEnvironment({
    projectId: 'demo-ilac-takip',
    firestore: {
      rules: readFileSync(rulesPath, 'utf8'),
      host: '127.0.0.1',
      port: 8080,
    },
  });
}

/** Kuralları atlayarak başlangıç verisi yazar. */
export async function seed(env, writer) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await writer(ctx.firestore());
  });
}

/** Testlerde kullanılan hazır senaryo: bir aile, bir üye, bir yabancı. */
export async function seedFamily(env, {
  familyId = 'fam1',
  memberUid = 'ahmet',
  elderUid = null,
} = {}) {
  await seed(env, async (db) => {
    await db.doc(`users/${memberUid}`).set({
      role: 'family', displayName: 'Ahmet', email: 'ahmet@example.com',
      familyIds: [familyId], createdAt: Timestamp.now(),
    });
    await db.doc(`families/${familyId}`).set({
      elderName: 'Fatma', elderUid, memberUids: [memberUid],
      createdBy: memberUid, createdAt: Timestamp.now(),
    });
  });
}

export async function seedInvite(env, code, {
  familyId = 'fam1', type = 'elder', createdBy = 'ahmet',
  expiresAt = inHours(24), usedBy = null,
} = {}) {
  await seed(env, async (db) => {
    await db.doc(`inviteCodes/${code}`).set({
      familyId, elderName: 'Fatma', type, createdBy, createdAt: Timestamp.now(), expiresAt,
      usedBy, usedAt: usedBy ? Timestamp.now() : null,
    });
  });
}
