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

## Small reviewable steps

1. **Backend: (DONE)** Persist the optional start date and expose an API to read and
   update it. Support both existing storage backends. Preserve the date on
   task reset and set it to the household's local today on end-of-week.
2. **Frontend:** Add the date dialog and missing-date state. Calculate elapsed
   week progress from local calendar days and position a marker on both task
   bars. Include a text alternative and reuse the calculation for both cards.
3. **Verify:** Cover missing and manually changed dates, both reset actions,
   persistence across reloads, midnight and daylight-saving transitions,
   seven-day and overdue boundaries, and mobile layout. Confirm that changing
   the date leaves chores unchanged.

The implementation must use the same household-local date for the browser and
the backend, even if the server runs in another time zone. Before implementing,
settle how to handle future dates and whether an open page updates automatically
over time or only when its widgets refresh.

### Additional improvements

* I want to update my python dependencies to ensure compatibility with the new week-progress feature
  and security updates.

## Later

[Option C](docs/improvements.md) can build on the same progress calculation
if a more explicit pace indication proves useful.
