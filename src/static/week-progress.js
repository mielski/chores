export function getLocalDateString(date = new Date()) {
  // Returns the local date string in the format YYYY-MM-DD.
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const day = String(date.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

export function getWeekProgress(startDate, today = new Date()) {
  // Calculate the week progress as a percentage of 7 days elapsed since startDate.
  // caps the progress at 100%
  // An end of day calculation is used to determine the number of full days elapsed.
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

  elapsedDays += 1;  // Include the current day as a full day in the calculation
  return Math.min(elapsedDays / 7, 1) * 100;
}
