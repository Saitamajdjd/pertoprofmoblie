// Shared fixtures for the Firestore rules tests. normalizeKey/searchFields mirror
// lib/core/text/search_normalizer.dart and TeacherProfile.searchFields().
const { serverTimestamp } = require('firebase/firestore');

const accents = { á: 'a', à: 'a', â: 'a', ã: 'a', ä: 'a', å: 'a', é: 'e', è: 'e', ê: 'e', ë: 'e',
  í: 'i', ì: 'i', î: 'i', ï: 'i', ó: 'o', ò: 'o', ô: 'o', õ: 'o', ö: 'o', ú: 'u', ù: 'u', û: 'u',
  ü: 'u', ç: 'c', ñ: 'n' };

function normalizeKey(value) {
  return [...value.toLowerCase()].map((c) => accents[c] ?? c).join('').replace(/ +/g, ' ').trim();
}

function priceBand(rate) {
  if (rate <= 50) return 'ate50';
  if (rate <= 100) return '50a100';
  if (rate <= 150) return '100a150';
  if (rate <= 250) return '150a250';
  return 'acima250';
}

// The app stores displayed text with collapsed spaces (cleanText), keeping keys the same length.
const cleanText = (value) => value.replace(/\s+/g, ' ').trim();

function searchFields({ city, state, subjects, hourlyRate, active = true }) {
  const cityNorm = normalizeKey(city);
  const searchKeys = ['*', ...subjects.map(normalizeKey)].flatMap((s) =>
    [`br|${s}`, `uf:${state}|${s}`, `cidade:${state}:${cityNorm}|${s}`]);
  return { active, cityNorm, searchKeys, priceBand: priceBand(hourlyRate) };
}

const user = (role = 'student', uid = 'alice', extra = {}) => ({ uid, fullName: 'Ana Silva',
  email: `${uid}@example.com`, role, city: 'Salvador', state: 'BA', createdAt: serverTimestamp(),
  updatedAt: serverTimestamp(), termsVersion: '2026-10-15', termsAcceptedAt: serverTimestamp(), ...extra });

function teacher(uid = 'alice', change = {}) {
  const base = { userId: uid, publicName: 'Ana Silva', subjects: ['Matemática'],
    education: 'Licenciatura', qualifications: 'Ensino médio',
    bio: 'Aulas personalizadas de matemática para alunos do ensino médio.',
    hourlyRate: 80.5, teachingMode: 'both', availability: 'Segunda à tarde', city: 'Salvador',
    state: 'BA', createdAt: serverTimestamp(), updatedAt: serverTimestamp(), ratingAverage: 0,
    ratingCount: 0, ...change };
  if (typeof base.city === 'string') base.city = cleanText(base.city);
  return { ...base, ...searchFields(base), ...pick(change, ['active']) };
}

const pick = (o, keys) => Object.fromEntries(keys.filter((k) => k in o).map((k) => [k, o[k]]));

module.exports = { normalizeKey, cleanText, priceBand, searchFields, user, teacher };
