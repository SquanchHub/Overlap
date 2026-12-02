// AI assistance: docs/ai-assistance/2026-12-02-kush-arora-t33-final-time-push.md.
export function notificationRecipients(before, after) {
  if (!before || !after || !Number.isInteger(after.finalSlot) ||
      after.finalSlot < 0 || before.finalSlot === after.finalSlot ||
      !after.finalizedAt || !Array.isArray(after.participantIds)) {
    return [];
  }

  return [...new Set(after.participantIds.filter((uid) =>
    typeof uid === "string" && uid.length > 0 && uid !== after.hostId,
  ))];
}

const slotFormatter = new Intl.DateTimeFormat("en-US", {
  timeZone: "UTC",
  weekday: "short",
  month: "short",
  day: "numeric",
  hour: "numeric",
  minute: "2-digit",
});

export function formatFinalSlot(grid, slot) {
  const { startDate, dayCount, dayStartMinute, dayEndMinute, slotMinutes } = grid ?? {};
  if (!/^\d{4}-\d{2}-\d{2}$/.test(startDate) ||
      ![dayCount, dayStartMinute, dayEndMinute, slotMinutes, slot].every(Number.isInteger) ||
      dayCount < 1 || dayCount > 14 || dayStartMinute < 240 ||
      dayEndMinute <= dayStartMinute || dayEndMinute > 1440 ||
      ![15, 30, 60].includes(slotMinutes) || (dayEndMinute - dayStartMinute) % slotMinutes) {
    return null;
  }
  const slotsPerDay = (dayEndMinute - dayStartMinute) / slotMinutes;
  if (slot < 0 || slot >= slotsPerDay * dayCount) return null;

  // Slot indices encode calendar days and wall times in the session's time zone.
  // Format those components directly so the function's time zone cannot shift them.
  const wallTime = new Date(`${startDate}T00:00:00Z`);
  if (Number.isNaN(wallTime.getTime()) || wallTime.toISOString().slice(0, 10) !== startDate) {
    return null;
  }
  wallTime.setUTCDate(wallTime.getUTCDate() + Math.floor(slot / slotsPerDay));
  wallTime.setUTCMinutes(dayStartMinute + (slot % slotsPerDay) * slotMinutes);
  return slotFormatter.format(wallTime);
}
