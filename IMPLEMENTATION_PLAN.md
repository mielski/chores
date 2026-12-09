# Week progress indicator: option A

## Goal

Add a thin week-progress marker to each existing task progress bar. When the
task bar reaches the marker, task completion is at least as far along as the
week. Keep the existing task count, colors, and behavior unchanged.

## Small reviewable steps

1. **Agree on the week boundary and configuration.** A configurable recurring
   start weekday is simpler than updating a date every week. Decide where it
   should be configured and how the indicator should behave if the existing
   manual end-of-week reset happens on a different day.
2. **Add the indicator.** Calculate elapsed progress in the current week from
   the configured boundary and local time; position the marker on both user
   cards. Keep the calculation separate from presentation so it can be reused.
   Include a text alternative for the week progress rather than relying on
   color or the marker alone.
3. **Verify.** Check week rollover, different start weekdays, daylight-saving
   transitions, mobile layout, and progress at the bar's edges. Confirm that
   adding chores and manually ending a week still work as before.

The calculation should recompute for each new week rather than retaining a
fixed start date. Decide whether an open page should update automatically
over time or only when its widgets refresh.

## Later

[Option C](docs/improvements.md) can build on the same progress calculation
if a more explicit pace indication proves useful.
