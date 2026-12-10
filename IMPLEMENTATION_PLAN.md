# Week progress indicator: option A

## Goal

Add a thin week-progress marker to each existing task progress bar. When the
task bar reaches the marker, task completion is at least as far along as the
week. Keep the existing task count, colors, and behavior unchanged.

## Decisions

- Store one shared start date persistently through a backend API.
- A new installation may have no date. Show that the date needs to be set,
  rather than guessing or displaying a misleading marker.
- Provide a button and dialog to set the date manually. Changing it does not
  change chores.
- Task reset clears chores but preserves the date. Ending the week clears
  chores, updates allowance as it does now, and sets the start date to today.
- A week is seven calendar days, beginning at local midnight. Progress
  remains at 100% after seven days until the date is changed or the week ends;
  it does not automatically start another week.
- Reject future start dates. Use each browser's local date, assuming household
  devices share a time zone. Recalculate when widgets refresh, not on a timer;
  load changes from another device on page reload.

## Small reviewable steps

1. **Backend: (DONE)** Persist the optional start date and expose an API to read and
   update it. Support both existing storage backends. Preserve the date on
   task reset and set it to the household's local today on end-of-week.
2. **Frontend widget: (DONE)** Show a missing-date state or a week marker and
   text alternative on both task bars, using local calendar days.
3. **Frontend controls: (DONE)** Add the date dialog and update the end-week controls.
4. **Verify:** Cover missing and manually changed dates, both reset actions,
   persistence across reloads, midnight and daylight-saving transitions,
   seven-day and overdue boundaries, and mobile layout. Confirm that changing
   the date leaves chores unchanged.

The implementation must use the same household-local date for the browser and
the backend, even if the server runs in another time zone.

### Additional improvements

* I want to update my python dependencies to ensure compatibility with the new week-progress feature
  and security updates.

## Later

[Option C](docs/improvements.md) can build on the same progress calculation
if a more explicit pace indication proves useful.
