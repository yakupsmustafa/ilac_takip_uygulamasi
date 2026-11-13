// Uygulamanın (lib/data/models toMap) yazdığı belgelerin örnekleri.
// Her biri kurallara uyan geçerli bir belgedir; testler tek alanı bozarak dener.
import { Blob, serverTime } from './helpers.js';

export const F = 'families/fam1';

export const medication = (over = {}) => ({
  customName: 'Tansiyon', officialName: null, barcode: null, activeIngredient: null,
  purpose: null, dosage: '1 tablet', mealRelation: 'ac', colorTag: 'kirmizi',
  pillShape: 'yuvarlak', visualDescription: null, expiryMonth: '2028-12',
  photoPath: null, notifyFamilyOnTaken: false, note: null, active: true,
  createdBy: 'fatma', createdAt: serverTime(), updatedAt: serverTime(), ...over,
});

export const schedule = (over = {}) => ({
  medicationId: 'm1', time: '08:30', timeSlot: 'sabah', daysOfWeek: [],
  startDate: '2026-11-13', endDate: null, active: true, createdAt: serverTime(), ...over,
});

export const intakeLog = (over = {}) => ({
  medicationId: 'm1', scheduleId: 's1', medicationName: 'Tansiyon',
  scheduledDate: '2026-11-13', scheduledTime: '08:30', status: 'taken',
  takenAt: serverTime(), recordedBy: 'fatma', source: 'elder', ...over,
});

export const contact = (over = {}) => ({
  name: 'Ahmet', relationship: 'Oğlum', phoneNumber: '05550000002',
  isPrimary: true, createdAt: serverTime(), ...over,
});

export const healthRecord = (over = {}) => ({
  measuredAt: serverTime(), systolic: 120, diastolic: 80, note: null, recordedBy: 'fatma', ...over,
});

// Küçük, geçerli bir JPEG başlığı (FF D8 FF) + dolgu.
export const jpegBytes = (size = 2048) => {
  const b = new Uint8Array(size);
  b.set([0xff, 0xd8, 0xff, 0xe0]);
  return b;
};

export const photo = (over = {}) => {
  const data = over.data ?? Blob.fromUint8Array(jpegBytes());
  return {
    data, contentType: 'image/jpeg', sizeBytes: data instanceof Blob ? data.toUint8Array().length : 0,
    width: 800, height: 600, updatedBy: 'fatma', updatedAt: serverTime(), ...over,
  };
};
