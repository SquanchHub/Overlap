// Firestore security rules tests for M2 (T-14 users, T-17 availability).
// Run from code/firebase: npx firebase emulators:exec --only firestore "npm test"
// See design.md §4.2 and §4.8.
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
  type RulesTestEnvironment,
} from "@firebase/rules-unit-testing";
import {
  collection,
  deleteDoc,
  deleteField,
  doc,
  getDoc,
  getDocs,
  serverTimestamp,
  setDoc,
  Timestamp,
} from "firebase/firestore";
import { readFileSync } from "node:fs";
import { afterAll, beforeAll, beforeEach, describe, test } from "vitest";

let env: RulesTestEnvironment;

beforeAll(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-overlap",
    firestore: { rules: readFileSync("firestore.rules", "utf8") },
  });
});

afterAll(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
});

const alice = () => env.authenticatedContext("alice", { email: "alice@wisc.edu" }).firestore();
const bob = () => env.authenticatedContext("bob", { email: "bob@wisc.edu" }).firestore();
const guest = () => env.unauthenticatedContext().firestore();

/** The fields the app writes for one change, as in FirestoreDayMarksStore. */
function marks(userId: string, email: string, days: Record<string, unknown>) {
  return { userId, email, timeZoneID: "America/Chicago", days, updatedAt: serverTimestamp() };
}

async function seedBob() {
  await env.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), "availability/bob"), {
      userId: "bob",
      email: "bob@wisc.edu",
      timeZoneID: "America/Chicago",
      days: { "2026-11-09": [840] },
      updatedAt: Timestamp.now(),
    });
    await setDoc(doc(context.firestore(), "users/bob"), {
      email: "bob@wisc.edu",
      createdAt: Timestamp.now(),
    });
  });
}

describe("users", () => {
  test("owner can create and read their account document", async () => {
    const ref = doc(alice(), "users/alice");
    await assertSucceeds(setDoc(ref, { email: "alice@wisc.edu", createdAt: serverTimestamp() }));
    await assertSucceeds(getDoc(ref));
  });

  test("other users can't read or write someone else's account document", async () => {
    await seedBob();
    await assertFails(getDoc(doc(alice(), "users/bob")));
    await assertFails(setDoc(doc(alice(), "users/bob"), { email: "x@wisc.edu" }));
    await assertFails(getDocs(collection(alice(), "users")));
  });
});

describe("availability", () => {
  test("owner can save their marks, merging one day at a time", async () => {
    const ref = doc(alice(), "availability/alice");
    await assertSucceeds(
      setDoc(ref, marks("alice", "alice@wisc.edu", { "2026-11-09": [540, 600] }), { merge: true }),
    );
    await assertSucceeds(
      setDoc(ref, marks("alice", "alice@wisc.edu", { "2026-11-10": [1200] }), { merge: true }),
    );
    await assertSucceeds(
      setDoc(ref, marks("alice", "alice@wisc.edu", { "2026-11-09": deleteField() }), {
        merge: true,
      }),
    );
  });

  test("owner can delete their document", async () => {
    await assertSucceeds(
      setDoc(doc(alice(), "availability/alice"), marks("alice", "alice@wisc.edu", {})),
    );
    await assertSucceeds(deleteDoc(doc(alice(), "availability/alice")));
  });

  test("any signed-in user can read and list availability for comparison", async () => {
    await seedBob();
    await assertSucceeds(getDoc(doc(alice(), "availability/bob")));
    await assertSucceeds(getDocs(collection(alice(), "availability")));
  });

  test("signed-out users can't read availability", async () => {
    await seedBob();
    await assertFails(getDoc(doc(guest(), "availability/bob")));
    await assertFails(getDocs(collection(guest(), "availability")));
  });

  test("users can't write or delete someone else's availability", async () => {
    await seedBob();
    await assertFails(
      setDoc(doc(alice(), "availability/bob"), marks("bob", "bob@wisc.edu", {}), { merge: true }),
    );
    await assertFails(
      setDoc(doc(alice(), "availability/bob"), marks("alice", "alice@wisc.edu", {}), {
        merge: true,
      }),
    );
    await assertFails(deleteDoc(doc(alice(), "availability/bob")));
  });

  test("the email must be the signed-in account's email", async () => {
    await assertFails(
      setDoc(doc(alice(), "availability/alice"), marks("alice", "bob@wisc.edu", {})),
    );
  });

  test("updatedAt must be the server time", async () => {
    await assertFails(
      setDoc(doc(alice(), "availability/alice"), {
        ...marks("alice", "alice@wisc.edu", {}),
        updatedAt: Timestamp.fromMillis(0),
      }),
    );
  });

  test("unexpected or missing fields are rejected", async () => {
    await assertFails(
      setDoc(doc(alice(), "availability/alice"), {
        ...marks("alice", "alice@wisc.edu", {}),
        phone: "555-0100",
      }),
    );
    const { timeZoneID: _omitted, ...missing } = marks("alice", "alice@wisc.edu", {});
    await assertFails(setDoc(doc(alice(), "availability/alice"), missing));
  });

  test("days must be a map", async () => {
    await assertFails(
      setDoc(doc(alice(), "availability/alice"), {
        ...marks("alice", "alice@wisc.edu", {}),
        days: [540],
      }),
    );
  });
});

describe("everything else", () => {
  test("sessions stay denied until M3", async () => {
    await assertFails(getDoc(doc(alice(), "sessions/any")));
    await assertFails(setDoc(doc(alice(), "sessions/any"), { name: "x" }));
  });
});
