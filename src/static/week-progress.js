export function getLocalDateString(date = new Date()) {
  // Returns the local date string in the format YYYY-MM-DD.
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const day = String(date.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

export function getWeekProgressRange(startDate, today = new Date()) {
  // Calculate the week progress range as a percentage of 7 days elapsed since startDate.
  // Returns an object with startOfDay and endOfDay, each capped at 100%.
  if (startDate === null) return null;

  const start = Date.parse(`${startDate}T00:00:00Z`);
  const current = Date.parse(`${getLocalDateString(today)}T00:00:00Z`);
  if (!Number.isFinite(start) || new Date(start).toISOString().slice(0, 10) !== startDate) {
    throw new Error("Ongeldige startdatum voor de week");
  }
  let elapsedDays = (current - start) / 86_400_000;
  if (elapsedDays < 0) {
    throw new Error("De startdatum van de week ligt in de toekomst");
  }
  return {
    startOfDay: Math.min(elapsedDays / 7, 1) * 100,
    endOfDay: Math.min((elapsedDays + 1) / 7, 1) * 100,
  };
}

export function getWeekProgress(startDate, today = new Date()) {
  return getWeekProgressRange(startDate, today)?.startOfDay ?? null;
}

export function getTaskProgressStatus(taskProgress, weekProgress) {
  if (weekProgress === null) return null;
  if (taskProgress < weekProgress.startOfDay) return "behind";
  if (taskProgress <= weekProgress.endOfDay) return "within";
  return "ahead";
}
