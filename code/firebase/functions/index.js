// AI assistance: docs/ai-assistance/2026-12-02-kush-arora-t33-final-time-push.md.
import { createHash } from "node:crypto";
import { initializeApp } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";
import { getMessaging } from "firebase-admin/messaging";
import { logger } from "firebase-functions";
import { onDocumentUpdated } from "firebase-functions/v2/firestore";
import { formatFinalSlot, notificationRecipients } from "./recipients.js";

initializeApp();

export const onSessionFinalized = onDocumentUpdated("sessions/{sessionId}", async (event) => {
  const before = event.data?.before.data();
  const after = event.data?.after.data();
  const recipients = notificationRecipients(before, after);
  if (!recipients.length) return;
  const time = formatFinalSlot(after.grid, after.finalSlot);
  if (!time || typeof after.name !== "string" || !after.name) return;

  const db = getFirestore();
  const registrations = await Promise.all(recipients.map((uid) =>
    db.collection("users").doc(uid).collection("pushDevices").get(),
  ));
  const devicesByToken = new Map();
  for (const snapshot of registrations) {
    for (const document of snapshot.docs) {
      const token = document.get("token");
      if (typeof token !== "string" || !token) continue;
      const devices = devicesByToken.get(token) ?? [];
      devices.push(document.ref);
      devicesByToken.set(token, devices);
    }
  }

  const current = (await event.data.after.ref.get()).data();
  if (current?.finalSlot !== after.finalSlot || !current.finalizedAt?.isEqual(after.finalizedAt)) {
    return;
  }

  const tokens = [...devicesByToken.keys()];
  const collapseID = createHash("sha256").update(event.params.sessionId).digest("hex");
  for (let offset = 0; offset < tokens.length; offset += 500) {
    const batch = tokens.slice(offset, offset + 500);
    const result = await getMessaging().sendEachForMulticast({
      tokens: batch,
      apns: {
        headers: { "apns-collapse-id": collapseID, "apns-push-type": "alert" },
        payload: {
          aps: {
            alert: {
              titleLocKey: "push.final_time.title",
              titleLocArgs: [after.name],
              locKey: "push.final_time.body",
              locArgs: [time],
            },
            sound: "default",
          },
        },
      },
    });
    await Promise.all(result.responses.map(async (response, index) => {
      if (response.success) return;
      if (response.error?.code !== "messaging/registration-token-not-registered") {
        logger.warn("Final-time notification was rejected", { code: response.error?.code });
        return;
      }
      const token = batch[index];
      await Promise.all(devicesByToken.get(token).map((reference) =>
        db.runTransaction(async (transaction) => {
          const document = await transaction.get(reference);
          if (document.get("token") === token) transaction.delete(reference);
        }),
      ));
    }));
  }
});
