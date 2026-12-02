import assert from "node:assert/strict";
import { test } from "node:test";
import { formatFinalSlot, notificationRecipients } from "./recipients.js";

const session = { hostId: "host", participantIds: ["host", "guest", "guest"], finalizedAt: {} };

test("includes each participant once and excludes the host when slot zero is set", () => {
  assert.deepEqual(notificationRecipients(session, { ...session, finalSlot: 0 }), ["guest"]);
});

test("sends again when the host changes the final slot", () => {
  assert.deepEqual(
    notificationRecipients({ ...session, finalSlot: 0 }, { ...session, finalSlot: 1 }),
    ["guest"],
  );
});

test("ignores unrelated updates and cleared slots", () => {
  const finalized = { ...session, finalSlot: 1 };
  assert.deepEqual(notificationRecipients(finalized, finalized), []);
  assert.deepEqual(notificationRecipients(finalized, { ...session, finalSlot: null }), []);
});

test("formats the chosen wall time across a day boundary and rejects out-of-range slots", () => {
  const grid = {
    timeZoneID: "America/Chicago", startDate: "2026-10-31", dayCount: 2,
    dayStartMinute: 480, dayEndMinute: 540, slotMinutes: 30,
  };
  assert.match(formatFinalSlot(grid, 3), /Sun, Nov 1, 8:30 AM/);
  assert.equal(formatFinalSlot(grid, 4), null);
});
