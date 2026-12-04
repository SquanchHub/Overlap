import { describe, test, beforeAll, beforeEach, afterAll, expect } from 'vitest';
import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
  RulesTestEnvironment,
} from '@firebase/rules-unit-testing';
import { doc, getDoc, getDocs, setDoc, updateDoc, deleteDoc, deleteField, arrayUnion, collection, query, where, runTransaction, serverTimestamp, writeBatch } from 'firebase/firestore';
import * as fs from 'fs';
import * as path from 'path';
import { fileURLToPath } from 'url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

let testEnv: RulesTestEnvironment;

const validGrid = {
  timeZoneID: 'America/Chicago',
  startDate: '2026-11-01',
  dayCount: 7,
  dayStartMinute: 480,
  dayEndMinute: 1320,
  slotMinutes: 30,
};

// AI assistance: see docs/ai-assistance/2026-11-12-kush-arora-main-firebase-consistency.md.
function calendarMarks(days: Record<string, unknown>) {
  return {
    userId: 'user1', email: 'user1@wisc.edu', timeZoneID: 'America/Chicago',
    days, updatedAt: serverTimestamp(),
  };
}

function validSessionData(id: string, hostId: string, code = 'K7MQ2X') {
  return {
    id,
    name: 'Team Sync',
    code,
    hostId,
    participantIds: [hostId],
    grid: validGrid,
    createdAt: new Date(),
  };
}

beforeAll(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: 'demo-overlap',
    firestore: {
      rules: fs.readFileSync(path.resolve(__dirname, '../firestore.rules'), 'utf8'),
      host: '127.0.0.1',
      port: 8080,
    },
  });
});

beforeEach(async () => {
  await testEnv.clearFirestore();
});

afterAll(async () => {
  await testEnv.cleanup();
});

describe('User Accounts and Availability Rules', () => {
  test('Users can read and write their own user profile', async () => {
    const user1Db = testEnv.authenticatedContext('user1', { email: 'user1@wisc.edu' }).firestore();
    const user2Db = testEnv.authenticatedContext('user2').firestore();

    await assertSucceeds(setDoc(doc(user1Db, 'users', 'user1'), { email: 'user1@wisc.edu', createdAt: serverTimestamp() }));
    await assertFails(getDoc(doc(user2Db, 'users', 'user1')));
  });

  test('Users can read and write their own root availability', async () => {
    const user1Db = testEnv.authenticatedContext('user1', { email: 'user1@wisc.edu' }).firestore();
    const user2Db = testEnv.authenticatedContext('user2').firestore();

    await assertSucceeds(setDoc(doc(user1Db, 'availability', 'user1'), calendarMarks({ '2026-11-16': [540, 600] })));
    await assertFails(getDoc(doc(user2Db, 'availability', 'user1')));
  });
});

describe('Session Creation and Code Transactions', () => {
  test('A host can atomically create a valid session and matching code document', async () => {
    const hostDb = testEnv.authenticatedContext('user1', { email: 'user1@wisc.edu' }).firestore();

    await assertSucceeds(
      runTransaction(hostDb, async (transaction) => {
        const sessionRef = doc(hostDb, 'sessions', 'sess1');
        const codeRef = doc(hostDb, 'sessionCodes', 'K7MQ2X');
        transaction.set(sessionRef, validSessionData('sess1', 'user1', 'K7MQ2X'));
        transaction.set(codeRef, { sessionId: 'sess1' });
      })
    );
  });

  test('Creation fails if the code document points to a different session', async () => {
    const hostDb = testEnv.authenticatedContext('user1', { email: 'user1@wisc.edu' }).firestore();

    await assertFails(
      runTransaction(hostDb, async (transaction) => {
        const sessionRef = doc(hostDb, 'sessions', 'sess1');
        const codeRef = doc(hostDb, 'sessionCodes', 'K7MQ2X');
        transaction.set(sessionRef, validSessionData('sess1', 'user1', 'K7MQ2X'));
        transaction.set(codeRef, { sessionId: 'other_sess' });
      })
    );
  });

  test('Creation fails if code document ID does not match session code', async () => {
    const hostDb = testEnv.authenticatedContext('user1', { email: 'user1@wisc.edu' }).firestore();

    await assertFails(
      runTransaction(hostDb, async (transaction) => {
        const sessionRef = doc(hostDb, 'sessions', 'sess1');
        const codeRef = doc(hostDb, 'sessionCodes', 'WRONG1');
        transaction.set(sessionRef, validSessionData('sess1', 'user1', 'K7MQ2X'));
        transaction.set(codeRef, { sessionId: 'sess1' });
      })
    );
  });

  test('Creation fails when session host is not the authenticated user', async () => {
    const hostDb = testEnv.authenticatedContext('user1', { email: 'user1@wisc.edu' }).firestore();

    await assertFails(
      runTransaction(hostDb, async (transaction) => {
        const sessionRef = doc(hostDb, 'sessions', 'sess1');
        const codeRef = doc(hostDb, 'sessionCodes', 'K7MQ2X');
        transaction.set(sessionRef, validSessionData('sess1', 'user2', 'K7MQ2X'));
        transaction.set(codeRef, { sessionId: 'sess1' });
      })
    );
  });

  test('Creation fails with invalid grid or participant list', async () => {
    const hostDb = testEnv.authenticatedContext('user1', { email: 'user1@wisc.edu' }).firestore();

    await assertFails(
      runTransaction(hostDb, async (transaction) => {
        const sessionRef = doc(hostDb, 'sessions', 'sess1');
        const codeRef = doc(hostDb, 'sessionCodes', 'K7MQ2X');
        const badSession = {
          ...validSessionData('sess1', 'user1', 'K7MQ2X'),
          participantIds: ['user1', 'user2'],
        };
        transaction.set(sessionRef, badSession);
        transaction.set(codeRef, { sessionId: 'sess1' });
      })
    );
  });

  test('Existing code documents cannot be updated or deleted', async () => {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      await db.doc('sessionCodes/K7MQ2X').set({ sessionId: 'sess1' });
    });

    const userDb = testEnv.authenticatedContext('user1', { email: 'user1@wisc.edu' }).firestore();
    await assertFails(updateDoc(doc(userDb, 'sessionCodes', 'K7MQ2X'), { sessionId: 'sess2' }));
    await assertFails(deleteDoc(doc(userDb, 'sessionCodes', 'K7MQ2X')));
  });
});

describe('Session Access and Joining', () => {
  beforeEach(async () => {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      await db.doc('sessions/sess1').set(validSessionData('sess1', 'user1', 'K7MQ2X'));
      await db.doc('sessionCodes/K7MQ2X').set({ sessionId: 'sess1' });
    });
  });

  test('Host and participants can read session; non-participants and signed-out users cannot', async () => {
    const hostDb = testEnv.authenticatedContext('user1', { email: 'user1@wisc.edu' }).firestore();
    const nonPartDb = testEnv.authenticatedContext('user3').firestore();
    const unauthDb = testEnv.unauthenticatedContext().firestore();

    await assertSucceeds(getDoc(doc(hostDb, 'sessions', 'sess1')));
    await assertFails(getDoc(doc(nonPartDb, 'sessions', 'sess1')));
    await assertFails(getDoc(doc(unauthDb, 'sessions', 'sess1')));
  });

  test('A joiner can add only themselves to participantIds', async () => {
    const user2Db = testEnv.authenticatedContext('user2').firestore();
    await assertSucceeds(updateDoc(doc(user2Db, 'sessions', 'sess1'), { participantIds: ['user1', 'user2'] }));

    // Non-participant trying to add user3
    const user3Db = testEnv.authenticatedContext('user3').firestore();
    await assertFails(updateDoc(doc(user3Db, 'sessions', 'sess1'), { participantIds: ['user1', 'user2', 'user4'] }));
  });

  test('Duplicate participants and removing participants are rejected', async () => {
    const user2Db = testEnv.authenticatedContext('user2').firestore();
    await assertFails(updateDoc(doc(user2Db, 'sessions', 'sess1'), { participantIds: ['user1', 'user2', 'user2'] }));
    await assertFails(updateDoc(doc(user2Db, 'sessions', 'sess1'), { participantIds: ['user2'] }));
  });

  test('Non-host users cannot change session metadata or grid', async () => {
    const user2Db = testEnv.authenticatedContext('user2').firestore();
    await assertFails(updateDoc(doc(user2Db, 'sessions', 'sess1'), { name: 'Hacked Name' }));
  });

  test('Session deletion is denied', async () => {
    const hostDb = testEnv.authenticatedContext('user1', { email: 'user1@wisc.edu' }).firestore();
    await assertFails(deleteDoc(doc(hostDb, 'sessions', 'sess1')));
  });
});

describe('Final Slot Authorization', () => {
  beforeEach(async () => {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      await db.doc('sessions/sess1').set({
        ...validSessionData('sess1', 'user1', 'K7MQ2X'),
        participantIds: ['user1', 'user2'],
      });
    });
  });

  test('Host can set in-range finalSlot with server timestamp', async () => {
    const hostDb = testEnv.authenticatedContext('user1', { email: 'user1@wisc.edu' }).firestore();
    await assertSucceeds(
      updateDoc(doc(hostDb, 'sessions', 'sess1'), {
        finalSlot: 10,
        finalizedAt: serverTimestamp(),
      })
    );
  });

  test('Non-host cannot set finalSlot', async () => {
    const user2Db = testEnv.authenticatedContext('user2').firestore();
    await assertFails(
      updateDoc(doc(user2Db, 'sessions', 'sess1'), {
        finalSlot: 10,
        finalizedAt: serverTimestamp(),
      })
    );
  });

  test('Out-of-range, negative, or non-server timestamp values are rejected', async () => {
    const hostDb = testEnv.authenticatedContext('user1', { email: 'user1@wisc.edu' }).firestore();

    // Out of range slot (> 196)
    await assertFails(
      updateDoc(doc(hostDb, 'sessions', 'sess1'), {
        finalSlot: 1000,
        finalizedAt: serverTimestamp(),
      })
    );

    // Negative slot
    await assertFails(
      updateDoc(doc(hostDb, 'sessions', 'sess1'), {
        finalSlot: -1,
        finalizedAt: serverTimestamp(),
      })
    );

    // Client timestamp
    await assertFails(
      updateDoc(doc(hostDb, 'sessions', 'sess1'), {
        finalSlot: 10,
        finalizedAt: new Date(),
      })
    );
  });
});

describe('Home Query and Code Enumeration', () => {
  beforeEach(async () => {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      await db.doc('sessions/sess1').set(validSessionData('sess1', 'user1', 'K7MQ2X'));
      await db.doc('sessionCodes/K7MQ2X').set({ sessionId: 'sess1' });
    });
  });

  test('Query with array-contains participantIds succeeds for authenticated user', async () => {
    const user1Db = testEnv.authenticatedContext('user1', { email: 'user1@wisc.edu' }).firestore();
    const q = query(collection(user1Db, 'sessions'), where('participantIds', 'array-contains', 'user1'));
    await assertSucceeds(getDocs(q));
  });

  test('Listing sessionCodes fails', async () => {
    const user1Db = testEnv.authenticatedContext('user1', { email: 'user1@wisc.edu' }).firestore();
    await assertFails(getDocs(collection(user1Db, 'sessionCodes')));
  });

  test('Getting a known code document succeeds for signed-in user and fails for signed-out user', async () => {
    const user1Db = testEnv.authenticatedContext('user1', { email: 'user1@wisc.edu' }).firestore();
    const unauthDb = testEnv.unauthenticatedContext().firestore();

    await assertSucceeds(getDoc(doc(user1Db, 'sessionCodes', 'K7MQ2X')));
    await assertFails(getDoc(doc(unauthDb, 'sessionCodes', 'K7MQ2X')));
  });
});

// Calendar records retain their existing shape and privacy when session rules are added.
describe('Calendar storage compatibility', () => {
  const owner = () => testEnv.authenticatedContext('user1', { email: 'user1@wisc.edu' }).firestore();

  test('day merges and clears preserve other dates', async () => {
    const ref = doc(owner(), 'availability', 'user1');
    await assertSucceeds(setDoc(ref, calendarMarks({ '2026-11-16': [540, 600] })));
    await assertSucceeds(setDoc(ref, calendarMarks({ '2026-11-17': [840] }), { merge: true }));
    let snapshot = await getDoc(ref);
    expect(snapshot.data()?.days).toEqual({ '2026-11-16': [540, 600], '2026-11-17': [840] });
    await assertSucceeds(setDoc(ref, calendarMarks({ '2026-11-16': deleteField() }), { merge: true }));
    snapshot = await getDoc(ref);
    expect(snapshot.data()?.days).toEqual({ '2026-11-17': [840] });
    await assertSucceeds(deleteDoc(ref));
  });

  test('other users cannot write or delete calendar records', async () => {
    await setDoc(doc(owner(), 'availability', 'user1'), calendarMarks({}));
    const other = testEnv.authenticatedContext('user2').firestore();
    await assertFails(setDoc(doc(other, 'availability', 'user1'), calendarMarks({})));
    await assertFails(deleteDoc(doc(other, 'availability', 'user1')));
  });

  test('signed-out reads and collection-wide comparison stay denied', async () => {
    await setDoc(doc(owner(), 'availability', 'user1'), calendarMarks({}));
    const guest = testEnv.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(guest, 'availability', 'user1')));
    await assertFails(getDocs(collection(owner(), 'availability')));
  });

  test.each([
    ['legacy slots-only shape', { slots: [1, 2, 3] }],
    ['spoofed owner', { ...calendarMarks({}), userId: 'user2' }],
    ['spoofed email', { ...calendarMarks({}), email: 'other@wisc.edu' }],
    ['non-map days', { ...calendarMarks({}), days: [540] }],
    ['extra fields', { ...calendarMarks({}), eventTitle: 'private event title' }],
    ['client timestamp', { ...calendarMarks({}), updatedAt: new Date(0) }],
    ['oversized time zone', { ...calendarMarks({}), timeZoneID: 'x'.repeat(65) }],
  ])('rejects %s', async (_name, fields) => {
    await assertFails(setDoc(doc(owner(), 'availability', 'user1'), fields));
  });

  test('missing required metadata is rejected', async () => {
    const { timeZoneID: _omitted, ...fields } = calendarMarks({});
    await assertFails(setDoc(doc(owner(), 'availability', 'user1'), fields));
  });

  test('a malformed update cannot corrupt a valid saved calendar', async () => {
    const ref = doc(owner(), 'availability', 'user1');
    await setDoc(ref, calendarMarks({ '2026-11-16': [540] }));
    await assertFails(updateDoc(ref, { days: 'invalid', updatedAt: serverTimestamp() }));
    expect((await getDoc(ref)).data()?.days).toEqual({ '2026-11-16': [540] });
  });
});

describe('Atomic session and grid consistency', () => {
  test('a session cannot be created without its matching code document', async () => {
    const db = testEnv.authenticatedContext('user1').firestore();
    await assertFails(setDoc(doc(db, 'sessions', 'orphan'), validSessionData('orphan', 'user1')));
  });

  test.each([
    ['unsupported duration', { ...validGrid, slotMinutes: 0 }],
    ['non-divisible duration', { ...validGrid, dayEndMinute: 1300 }],
    ['too many days', { ...validGrid, dayCount: 15 }],
    ['empty time zone', { ...validGrid, timeZoneID: '' }],
    ['oversized time zone', { ...validGrid, timeZoneID: 'x'.repeat(65) }],
    ['malformed civil date', { ...validGrid, startDate: 'next monday' }],
  ])('rejects %s', async (_name, grid) => {
    const db = testEnv.authenticatedContext('user1').firestore();
    await assertFails(runTransaction(db, async (transaction) => {
      transaction.set(doc(db, 'sessions', 'sess1'), { ...validSessionData('sess1', 'user1'), grid });
      transaction.set(doc(db, 'sessionCodes', 'K7MQ2X'), { sessionId: 'sess1' });
    }));
  });

  test('code characters must match the Core model alphabet', async () => {
    const db = testEnv.authenticatedContext('user1').firestore();
    await assertFails(runTransaction(db, async (transaction) => {
      transaction.set(doc(db, 'sessions', 'sess1'), validSessionData('sess1', 'user1', 'O0O0O0'));
      transaction.set(doc(db, 'sessionCodes', 'O0O0O0'), { sessionId: 'sess1' });
    }));
  });

  test('the 201st participant is denied and an existing member can rejoin', async () => {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      const members = ['user1', ...Array.from({ length: 199 }, (_, i) => `member${i}`)];
      await context.firestore().doc('sessions/full').set({ ...validSessionData('full', 'user1'), participantIds: members });
    });
    const newcomer = testEnv.authenticatedContext('newcomer').firestore();
    await assertFails(updateDoc(doc(newcomer, 'sessions', 'full'), { participantIds: arrayUnion('newcomer') }));
    const host = testEnv.authenticatedContext('user1').firestore();
    await assertSucceeds(updateDoc(doc(host, 'sessions', 'full'), { participantIds: arrayUnion('user1') }));
  });
});

// AI assistance: see docs/ai-assistance/2026-11-18-arsalan-ahmad-t21-session-availability.md.
describe('Session availability (T-21)', () => {
  function sessionAvailability(userId: string, overrides: Record<string, unknown> = {}) {
    return { userId, slots: [0, 1, 2], confirmedAt: new Date(), source: 'manual', ...overrides };
  }

  beforeEach(async () => {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      await db.doc('sessions/sess1').set({
        ...validSessionData('sess1', 'user1', 'K7MQ2X'),
        participantIds: ['user1', 'user2'],
      });
      await db.doc('sessions/sess1/availability/user1').set(sessionAvailability('user1'));
    });
  });

  test('a participant can create and re-confirm their own availability', async () => {
    const user2Db = testEnv.authenticatedContext('user2').firestore();
    const ref = doc(user2Db, 'sessions', 'sess1', 'availability', 'user2');
    await assertSucceeds(setDoc(ref, sessionAvailability('user2')));
    await assertSucceeds(setDoc(ref, sessionAvailability('user2', { slots: [5], source: 'calendar' })));
  });

  test('an empty confirm is allowed', async () => {
    const user2Db = testEnv.authenticatedContext('user2').firestore();
    await assertSucceeds(setDoc(doc(user2Db, 'sessions', 'sess1', 'availability', 'user2'),
      sessionAvailability('user2', { slots: [] })));
  });

  test('participants can get and list everyone\'s availability in the session', async () => {
    const user2Db = testEnv.authenticatedContext('user2').firestore();
    await assertSucceeds(getDoc(doc(user2Db, 'sessions', 'sess1', 'availability', 'user1')));
    await assertSucceeds(getDocs(collection(user2Db, 'sessions', 'sess1', 'availability')));
  });

  test('non-participants and signed-out users cannot read it', async () => {
    const user3Db = testEnv.authenticatedContext('user3').firestore();
    const guestDb = testEnv.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(user3Db, 'sessions', 'sess1', 'availability', 'user1')));
    await assertFails(getDocs(collection(user3Db, 'sessions', 'sess1', 'availability')));
    await assertFails(getDoc(doc(guestDb, 'sessions', 'sess1', 'availability', 'user1')));
  });

  test('a participant cannot write another participant\'s availability', async () => {
    const user2Db = testEnv.authenticatedContext('user2').firestore();
    const ref = doc(user2Db, 'sessions', 'sess1', 'availability', 'user1');
    await assertFails(setDoc(ref, sessionAvailability('user1')));
    await assertFails(setDoc(ref, sessionAvailability('user2')));
  });

  test('the userId field must match the signed-in user', async () => {
    const user2Db = testEnv.authenticatedContext('user2').firestore();
    await assertFails(setDoc(doc(user2Db, 'sessions', 'sess1', 'availability', 'user2'),
      sessionAvailability('user1')));
  });

  test('non-participants cannot write, even their own document', async () => {
    const user3Db = testEnv.authenticatedContext('user3').firestore();
    await assertFails(setDoc(doc(user3Db, 'sessions', 'sess1', 'availability', 'user3'),
      sessionAvailability('user3')));
  });

  test('availability for a session that does not exist is denied', async () => {
    const user2Db = testEnv.authenticatedContext('user2').firestore();
    await assertFails(setDoc(doc(user2Db, 'sessions', 'missing', 'availability', 'user2'),
      sessionAvailability('user2')));
  });

  test.each([
    ['an extra field', { note: 'hi' }],
    ['slots that are not a list', { slots: 'all of them' }],
    ['more than 1344 slots', { slots: Array.from({ length: 1345 }, (_, i) => i) }],
    ['a confirmedAt that is not a timestamp', { confirmedAt: '2026-11-18' }],
    ['an unknown source', { source: 'guess' }],
  ])('rejects %s', async (_name, overrides) => {
    const user2Db = testEnv.authenticatedContext('user2').firestore();
    await assertFails(setDoc(doc(user2Db, 'sessions', 'sess1', 'availability', 'user2'),
      sessionAvailability('user2', overrides)));
  });

  test('rejects a missing field', async () => {
    const user2Db = testEnv.authenticatedContext('user2').firestore();
    const { source: _omitted, ...missing } = sessionAvailability('user2');
    await assertFails(setDoc(doc(user2Db, 'sessions', 'sess1', 'availability', 'user2'), missing));
  });

  test('accepts the largest allowed grid (1344 slots)', async () => {
    const user2Db = testEnv.authenticatedContext('user2').firestore();
    await assertSucceeds(setDoc(doc(user2Db, 'sessions', 'sess1', 'availability', 'user2'),
      sessionAvailability('user2', { slots: Array.from({ length: 1344 }, (_, i) => i) })));
  });

  test('nobody can delete availability, including its owner', async () => {
    const user1Db = testEnv.authenticatedContext('user1').firestore();
    await assertFails(deleteDoc(doc(user1Db, 'sessions', 'sess1', 'availability', 'user1')));
  });
});

// T-25a (AC-14): calendar import may upload only free slot numbers, never event details.
// AI assistance: Claude Code (Claude Opus 5.5); see docs/ai-assistance/2026-11-29-vincent-zhou-t25a-calendar-import.md.
describe('Calendar import uploads only free slots (T-25a, AC-14)', () => {
  function calendarAvailability(overrides: Record<string, unknown> = {}) {
    return { userId: 'user2', slots: [2, 3, 4], confirmedAt: new Date(), source: 'calendar', ...overrides };
  }

  beforeEach(async () => {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await context.firestore().doc('sessions/sess1').set({
        ...validSessionData('sess1', 'user1', 'K7MQ2X'),
        participantIds: ['user1', 'user2'],
      });
    });
  });

  test('a calendar import with only the four availability fields is accepted', async () => {
    const user2Db = testEnv.authenticatedContext('user2').firestore();
    await assertSucceeds(setDoc(doc(user2Db, 'sessions', 'sess1', 'availability', 'user2'),
      calendarAvailability()));
  });

  test.each([
    ['event titles', { titles: ['Dentist'] }],
    ['a location', { location: 'Room 1240' }],
    ['notes', { notes: 'Bring forms' }],
    ['busy slots', { busySlots: [0, 1] }],
    ['busy intervals', { busy: [{ start: new Date(), end: new Date() }] }],
    ['whole events', { events: [{ title: 'Dentist', start: new Date(), end: new Date() }] }],
  ])('a calendar import that also uploads %s is rejected', async (_name, extra) => {
    const user2Db = testEnv.authenticatedContext('user2').firestore();
    await assertFails(setDoc(doc(user2Db, 'sessions', 'sess1', 'availability', 'user2'),
      calendarAvailability(extra)));
  });

  test('event details cannot be added later with a merge', async () => {
    const user2Db = testEnv.authenticatedContext('user2').firestore();
    const ref = doc(user2Db, 'sessions', 'sess1', 'availability', 'user2');
    await assertSucceeds(setDoc(ref, calendarAvailability()));
    await assertFails(setDoc(ref, { titles: ['Dentist'] }, { merge: true }));
  });
});

describe('private busy calendar', () => {
  test('the owner can persist busy blocks without exposing them to another participant', async () => {
    const owner = doc(testEnv.authenticatedContext('user1', { email: 'user1@wisc.edu' }).firestore(), 'busyAvailability/user1');
    const guest = doc(testEnv.authenticatedContext('user2', { email: 'user2@wisc.edu' }).firestore(), 'busyAvailability/user1');
    await assertSucceeds(setDoc(owner, calendarMarks({ '2026-11-01': [540] })));
    await assertSucceeds(getDoc(owner));
    await assertFails(getDoc(guest));
    await assertFails(deleteDoc(guest));
  });
});

describe('push device registrations', () => {
  test('only the owner can register, read, and remove their device', async () => {
    const owner = doc(testEnv.authenticatedContext('user1').firestore(), 'users/user1/pushDevices/device1');
    const guest = doc(testEnv.authenticatedContext('user2').firestore(), 'users/user1/pushDevices/device1');
    await assertSucceeds(setDoc(owner, { token: 'test-token' }));
    await assertSucceeds(getDoc(owner));
    await assertFails(getDoc(guest));
    await assertFails(setDoc(guest, { token: 'other-token' }));
    await assertFails(deleteDoc(guest));
    await assertSucceeds(deleteDoc(owner));
  });

  test('rejects empty tokens and additional fields', async () => {
    const owner = doc(testEnv.authenticatedContext('user1').firestore(), 'users/user1/pushDevices/device1');
    await assertFails(setDoc(owner, { token: '' }));
    await assertFails(setDoc(owner, { token: 'test-token', other: true }));
  });
});

// T-35: display names, email lookup, friends, and hosts adding friends to sessions (design.md §4.10).
// AI assistance: see docs/ai-assistance/2026-12-03-arsalan-ahmad-t35-friends.md.
describe('Friends and display names (T-35)', () => {
  const db = (uid: string) =>
    testEnv.authenticatedContext(uid, { email: `${uid}@wisc.edu` }).firestore();

  async function seedProfiles(...uids: string[]) {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      for (const uid of uids) {
        await setDoc(doc(context.firestore(), 'profiles', uid), { userId: uid, displayName: uid.toUpperCase() });
      }
    });
  }

  function addFriendBatch(from: string, to: string) {
    const fromDb = db(from);
    const batch = writeBatch(fromDb);
    batch.set(doc(fromDb, 'users', from, 'friends', to), { friendId: to, addedAt: serverTimestamp() });
    batch.set(doc(fromDb, 'users', to, 'friends', from), { friendId: from, addedAt: serverTimestamp() });
    return batch.commit();
  }

  test('Users write only their own profile, with a 1-40 character name', async () => {
    await assertSucceeds(setDoc(doc(db('user1'), 'profiles', 'user1'), { userId: 'user1', displayName: 'Arsalan' }));
    await assertSucceeds(updateDoc(doc(db('user1'), 'profiles', 'user1'), { displayName: 'Arsalan Ahmad' }));
    await assertFails(setDoc(doc(db('user2'), 'profiles', 'user1'), { userId: 'user1', displayName: 'Mallory' }));
    await assertFails(setDoc(doc(db('user1'), 'profiles', 'user1'), { userId: 'user1', displayName: '' }));
    await assertFails(setDoc(doc(db('user1'), 'profiles', 'user1'), { userId: 'user1', displayName: 'x'.repeat(41) }));
    await assertFails(setDoc(doc(db('user1'), 'profiles', 'user1'), { userId: 'user1', displayName: 'A', email: 'user1@wisc.edu' }));
    await assertFails(deleteDoc(doc(db('user1'), 'profiles', 'user1')));
  });

  test('Signed-in users can read one profile but not list them', async () => {
    await seedProfiles('user1');
    await assertSucceeds(getDoc(doc(db('user2'), 'profiles', 'user1')));
    await assertFails(getDocs(collection(db('user2'), 'profiles')));
    await assertFails(getDoc(doc(testEnv.unauthenticatedContext().firestore(), 'profiles', 'user1')));
  });

  test('The email index holds only your own lowercased sign-in email', async () => {
    const mixedCase = testEnv.authenticatedContext('user1', { email: 'User1@Wisc.edu' }).firestore();
    await assertSucceeds(setDoc(doc(mixedCase, 'emailIndex', 'user1@wisc.edu'), { userId: 'user1' }));
    await assertFails(setDoc(doc(mixedCase, 'emailIndex', 'User1@Wisc.edu'), { userId: 'user1' }));
    await assertFails(setDoc(doc(db('user2'), 'emailIndex', 'user1@wisc.edu'), { userId: 'user2' }));
    await assertFails(setDoc(doc(db('user2'), 'emailIndex', 'user2@wisc.edu'), { userId: 'user1' }));
    await assertFails(setDoc(doc(db('user2'), 'emailIndex', 'user2@wisc.edu'), { userId: 'user2', name: 'x' }));
  });

  test('Anyone signed in can look up one email, but nobody can list the index', async () => {
    await assertSucceeds(setDoc(doc(db('user1'), 'emailIndex', 'user1@wisc.edu'), { userId: 'user1' }));
    await assertSucceeds(getDoc(doc(db('user2'), 'emailIndex', 'user1@wisc.edu')));
    await assertSucceeds(getDoc(doc(db('user2'), 'emailIndex', 'nobody@wisc.edu')));
    await assertFails(getDocs(collection(db('user2'), 'emailIndex')));
    await assertFails(deleteDoc(doc(db('user2'), 'emailIndex', 'user1@wisc.edu')));
    await assertSucceeds(deleteDoc(doc(db('user1'), 'emailIndex', 'user1@wisc.edu')));
  });

  test('Adding a friend writes both lists in one batch', async () => {
    await seedProfiles('user1', 'user2');
    await assertSucceeds(addFriendBatch('user1', 'user2'));
    await assertSucceeds(getDoc(doc(db('user1'), 'users', 'user1', 'friends', 'user2')));
    await assertSucceeds(getDocs(collection(db('user2'), 'users', 'user2', 'friends')));
    await assertFails(getDocs(collection(db('user3'), 'users', 'user1', 'friends')));
  });

  test('You cannot put yourself in someone else\'s list without your side of the batch', async () => {
    await seedProfiles('user1', 'user2');
    await assertFails(setDoc(doc(db('user1'), 'users', 'user2', 'friends', 'user1'), { friendId: 'user1', addedAt: serverTimestamp() }));
    // Nor write a third person's list, or link two other people.
    await assertFails(setDoc(doc(db('user3'), 'users', 'user1', 'friends', 'user2'), { friendId: 'user2', addedAt: serverTimestamp() }));
  });

  test('Friends must have a profile, and you cannot friend yourself', async () => {
    await seedProfiles('user1');
    await assertFails(addFriendBatch('user1', 'ghost'));
    await assertFails(setDoc(doc(db('user1'), 'users', 'user1', 'friends', 'user1'), { friendId: 'user1', addedAt: serverTimestamp() }));
  });

  test('Friend links have exactly the expected fields and cannot be edited', async () => {
    await seedProfiles('user1', 'user2');
    await assertFails(setDoc(doc(db('user1'), 'users', 'user1', 'friends', 'user2'), { friendId: 'user2', addedAt: new Date(0) }));
    await assertFails(setDoc(doc(db('user1'), 'users', 'user1', 'friends', 'user2'), { friendId: 'user3', addedAt: serverTimestamp() }));
    await assertFails(setDoc(doc(db('user1'), 'users', 'user1', 'friends', 'user2'), { friendId: 'user2', addedAt: serverTimestamp(), name: 'x' }));
    await assertSucceeds(addFriendBatch('user1', 'user2'));
    await assertFails(updateDoc(doc(db('user1'), 'users', 'user1', 'friends', 'user2'), { addedAt: serverTimestamp() }));
  });

  test('Either friend can remove both sides', async () => {
    await seedProfiles('user1', 'user2');
    await assertSucceeds(addFriendBatch('user1', 'user2'));
    await assertSucceeds(deleteDoc(doc(db('user2'), 'users', 'user2', 'friends', 'user1')));
    await assertSucceeds(deleteDoc(doc(db('user2'), 'users', 'user1', 'friends', 'user2')));
    await assertFails(deleteDoc(doc(db('user3'), 'users', 'user1', 'friends', 'user2')));
  });

  describe('Hosts adding friends to a session', () => {
    beforeEach(async () => {
      await seedProfiles('host', 'friend1', 'friend2', 'stranger', 'guest');
      await testEnv.withSecurityRulesDisabled(async (context) => {
        const admin = context.firestore();
        await setDoc(doc(admin, 'sessions', 's1'), { ...validSessionData('s1', 'host'), participantIds: ['host', 'guest'] });
        for (const friend of ['friend1', 'friend2']) {
          await setDoc(doc(admin, 'users', 'host', 'friends', friend), { friendId: friend, addedAt: new Date() });
          await setDoc(doc(admin, 'users', friend, 'friends', 'host'), { friendId: 'host', addedAt: new Date() });
        }
        await setDoc(doc(admin, 'users', 'guest', 'friends', 'friend1'), { friendId: 'friend1', addedAt: new Date() });
      });
    });

    test('The host adds a friend, who can then read the session', async () => {
      await assertFails(getDoc(doc(db('friend1'), 'sessions', 's1')));
      await assertSucceeds(updateDoc(doc(db('host'), 'sessions', 's1'), { participantIds: arrayUnion('friend1') }));
      await assertSucceeds(getDoc(doc(db('friend1'), 'sessions', 's1')));
      await assertSucceeds(getDocs(query(collection(db('friend1'), 'sessions'), where('participantIds', 'array-contains', 'friend1'))));
      await assertSucceeds(updateDoc(doc(db('host'), 'sessions', 's1'), { participantIds: arrayUnion('friend2') }));
    });

    test('Only friends, one at a time, and only by the host', async () => {
      await assertFails(updateDoc(doc(db('host'), 'sessions', 's1'), { participantIds: arrayUnion('stranger') }));
      await assertFails(updateDoc(doc(db('host'), 'sessions', 's1'), { participantIds: arrayUnion('friend1', 'friend2') }));
      await assertFails(updateDoc(doc(db('guest'), 'sessions', 's1'), { participantIds: arrayUnion('friend1') }));
      await assertFails(updateDoc(doc(db('host'), 'sessions', 's1'), { participantIds: ['friend1', 'host', 'guest'] }));
      await assertFails(updateDoc(doc(db('host'), 'sessions', 's1'), { participantIds: ['host', 'friend1'] }));
      await assertFails(updateDoc(doc(db('host'), 'sessions', 's1'), { participantIds: arrayUnion('friend1'), name: 'Renamed' }));
    });

    test('Joining with the code still works alongside friend invites', async () => {
      await assertSucceeds(updateDoc(doc(db('host'), 'sessions', 's1'), { participantIds: arrayUnion('friend1') }));
      await assertSucceeds(updateDoc(doc(db('stranger'), 'sessions', 's1'), { participantIds: arrayUnion('stranger') }));
    });
  });
});

describe('session deletion and leaving', () => {
  const sessionId = 'removable';
  const code = 'K7MQ2X';

  async function seed(participants: string[]) {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      const batch = writeBatch(db);
      batch.set(doc(db, 'sessions', sessionId), {
        ...validSessionData(sessionId, 'host', code), participantIds: participants,
      });
      batch.set(doc(db, 'sessionCodes', code), { sessionId });
      batch.set(doc(db, 'sessions', sessionId, 'availability', 'guest'), {
        userId: 'guest', slots: [1], confirmedAt: new Date(), source: 'manual',
      });
      await batch.commit();
    });
  }

  test('a participant leaves only themselves and removes their availability together', async () => {
    await seed(['host', 'guest', 'other']);
    const db = testEnv.authenticatedContext('guest').firestore();
    const session = doc(db, 'sessions', sessionId);
    const availability = doc(session, 'availability', 'guest');
    await assertFails(updateDoc(session, { participantIds: ['host', 'other'] }));
    await assertFails(deleteDoc(availability));
    const invalid = writeBatch(db);
    invalid.update(session, { participantIds: ['host'] });
    invalid.delete(availability);
    await assertFails(invalid.commit());

    const leave = writeBatch(db);
    leave.update(session, { participantIds: ['host', 'other'] });
    leave.delete(availability);
    await assertSucceeds(leave.commit());
    await assertFails(getDoc(session));

    const host = testEnv.authenticatedContext('host').firestore();
    const hostSession = doc(host, 'sessions', sessionId);
    expect((await getDoc(hostSession)).data()?.participantIds).toEqual(['host', 'other']);
    expect((await getDoc(doc(hostSession, 'availability', 'guest'))).exists()).toBe(false);
    expect((await getDoc(doc(db, 'sessionCodes', code))).exists()).toBe(true);
  });

  test('only the host can delete the session and code, including a full session', async () => {
    const participants = ['host', 'guest', ...Array.from({ length: 198 }, (_, i) => `member-${i}`)];
    await seed(participants);
    const guest = testEnv.authenticatedContext('guest').firestore();
    const denied = writeBatch(guest);
    denied.delete(doc(guest, 'sessions', sessionId));
    denied.delete(doc(guest, 'sessionCodes', code));
    await assertFails(denied.commit());

    const host = testEnv.authenticatedContext('host').firestore();
    const session = doc(host, 'sessions', sessionId);
    const joinCode = doc(host, 'sessionCodes', code);
    await assertFails(deleteDoc(session));
    await assertFails(deleteDoc(joinCode));
    await assertFails(updateDoc(session, { participantIds: participants.slice(1) }));
    const remove = writeBatch(host);
    for (const userId of participants) remove.delete(doc(session, 'availability', userId));
    remove.delete(joinCode);
    remove.delete(session);
    await assertSucceeds(remove.commit());
    expect((await getDoc(joinCode)).exists()).toBe(false);
    await testEnv.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      expect((await getDoc(doc(db, 'sessions', sessionId))).exists()).toBe(false);
      expect((await getDoc(doc(db, 'sessions', sessionId, 'availability', 'guest'))).exists()).toBe(false);
    });
  });
});
