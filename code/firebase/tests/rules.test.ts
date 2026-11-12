import { describe, test, beforeAll, beforeEach, afterAll, expect } from 'vitest';
import {
  initializeTestEnvironment,
  assertSucceeded,
  assertFails,
  RulesTestEnvironment,
} from '@firebase/rules-unit-testing';
import { doc, getDoc, getDocs, updateDoc, deleteDoc, collection, query, where, runTransaction, serverTimestamp } from 'firebase/firestore';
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
    const user1Db = testEnv.authenticatedContext('user1').firestore();
    const user2Db = testEnv.authenticatedContext('user2').firestore();

    await assertSucceeded(updateDoc(doc(user1Db, 'users', 'user1'), { email: 'user1@wisc.edu' }));
    await assertFails(getDoc(doc(user2Db, 'users', 'user1')));
  });

  test('Users can read and write their own root availability', async () => {
    const user1Db = testEnv.authenticatedContext('user1').firestore();
    const user2Db = testEnv.authenticatedContext('user2').firestore();

    await assertSucceeded(updateDoc(doc(user1Db, 'availability', 'user1'), { slots: [1, 2, 3] }));
    await assertFails(getDoc(doc(user2Db, 'availability', 'user1')));
  });
});

describe('Session Creation and Code Transactions', () => {
  test('A host can atomically create a valid session and matching code document', async () => {
    const hostDb = testEnv.authenticatedContext('user1').firestore();

    await assertSucceeded(
      runTransaction(hostDb, async (transaction) => {
        const sessionRef = doc(hostDb, 'sessions', 'sess1');
        const codeRef = doc(hostDb, 'sessionCodes', 'K7MQ2X');
        transaction.set(sessionRef, validSessionData('sess1', 'user1', 'K7MQ2X'));
        transaction.set(codeRef, { sessionId: 'sess1' });
      })
    );
  });

  test('Creation fails if the code document points to a different session', async () => {
    const hostDb = testEnv.authenticatedContext('user1').firestore();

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
    const hostDb = testEnv.authenticatedContext('user1').firestore();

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
    const hostDb = testEnv.authenticatedContext('user1').firestore();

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
    const hostDb = testEnv.authenticatedContext('user1').firestore();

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

    const userDb = testEnv.authenticatedContext('user1').firestore();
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
    const hostDb = testEnv.authenticatedContext('user1').firestore();
    const nonPartDb = testEnv.authenticatedContext('user3').firestore();
    const unauthDb = testEnv.unauthenticatedContext().firestore();

    await assertSucceeded(getDoc(doc(hostDb, 'sessions', 'sess1')));
    await assertFails(getDoc(doc(nonPartDb, 'sessions', 'sess1')));
    await assertFails(getDoc(doc(unauthDb, 'sessions', 'sess1')));
  });

  test('A joiner can add only themselves to participantIds', async () => {
    const user2Db = testEnv.authenticatedContext('user2').firestore();
    await assertSucceeded(updateDoc(doc(user2Db, 'sessions', 'sess1'), { participantIds: ['user1', 'user2'] }));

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
    const hostDb = testEnv.authenticatedContext('user1').firestore();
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
    const hostDb = testEnv.authenticatedContext('user1').firestore();
    await assertSucceeded(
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
    const hostDb = testEnv.authenticatedContext('user1').firestore();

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
    const user1Db = testEnv.authenticatedContext('user1').firestore();
    const q = query(collection(user1Db, 'sessions'), where('participantIds', 'array-contains', 'user1'));
    await assertSucceeded(getDocs(q));
  });

  test('Listing sessionCodes fails', async () => {
    const user1Db = testEnv.authenticatedContext('user1').firestore();
    await assertFails(getDocs(collection(user1Db, 'sessionCodes')));
  });

  test('Getting a known code document succeeds for signed-in user and fails for signed-out user', async () => {
    const user1Db = testEnv.authenticatedContext('user1').firestore();
    const unauthDb = testEnv.unauthenticatedContext().firestore();

    await assertSucceeded(getDoc(doc(user1Db, 'sessionCodes', 'K7MQ2X')));
    await assertFails(getDoc(doc(unauthDb, 'sessionCodes', 'K7MQ2X')));
  });
});
