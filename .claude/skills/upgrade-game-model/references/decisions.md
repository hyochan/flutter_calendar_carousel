# Settled Decisions

Behavior that reviewers keep noticing and that was left as it is on purpose. Give
this file to every reviewer. An entry is not permanent: reopen it when its reason
no longer holds, and delete it when the behavior changes.

## Needs the maintainer's decision

These change what package users see or hear, so a review run must not apply them.

- **Day numbers use Western digits** while headers and semantics follow the locale
  (`fa`, `bn`, `mr`, `ne`, `my`, `ps`, `as`). The README documents it.
- **Day semantics omit "Today" and the weekday.** Material's picker announces
  both. Changing the label breaks consumer tests that match it.
- **Weekend text has low contrast in some light Material 2 color schemes** (below
  3), because `tertiary` falls back to `secondary` there. Material 3 schemes pass.

## Accepted behavior

- **Setting the same `focusedDate` again does not navigate.** Only a changed
  value does. The README tells parents to store `onPageChanged`.
- **`focusedDate` set to exactly the last reported date does not cancel a drag.**
  It cannot be told apart from a parent that stores the report.
- **The calendar follows a late `focusedDate` that repeats an earlier report,
  without reporting it.** A slow asynchronous parent can therefore pull back a
  user who taps quickly. Ignoring such a date would lose real commands, and
  reporting it makes both sides chase each other forever. The calendar treats a
  date as such a report for two seconds. Pages that the parent asked for itself
  are reported again, up to eight times in a row.
- **A parent that chooses the date it already stored from a report keeps the
  older choice.** If `focusedDate` is June 1 from a report and a button of the app
  selects June 1, the value does not change, so the week view opens the week
  chosen before. Taps and the date picker are handled. Preferring `selectedDate`
  here brings back a one-page jump on a locale change.
- **Storing a report without rebuilding can change the month on a view change.**
  The calendar then sees the stored date and the new view at once and cannot tell
  the date from a choice of the parent, such as the first day of a month. The
  README asks for `setState`.
- **Week view can throw a debug assertion on the last page of a range of about a
  century** at a few fractional widths. It is floating-point rounding inside
  Flutter's sliver layout, and release builds are not affected.
- **Selection does not change the text color of an unstyled `dayBuilder`.** The
  builder can paint its own background, which the calendar cannot see.
- **An empty `dayBuilder` widget does not hide the fill of today or the selected
  date.** The fill always covers the cell.
- **A parent that sets `focusedDate` in the same frame as a report hides that
  report.** The calendar sees only the final value.
- **The header title of a controlled calendar changes when the animation ends**,
  about 200 ms after the tap, not at the tap.
- **A marker with an overflow count can cover the bottom of a day number** at
  large text scales.
- **The date picker asserts when the only enabled day is one that the time zone
  skipped**, such as December 30, 2011 in `Pacific/Apia`.
- **The default date range has no test for passing midnight.** The package reads
  `DateTime.now()` directly, and an injected clock would be public API.

## Tooling

- **`dart-lang/setup-dart` stays at 1.8.2.** Version 1.9.0 mainly adds an SDK
  cache, which the publish job does not need. Take a later release that changes
  authentication or fixes a security problem.
- **Transitive versions pinned by the Flutter SDK are not upgrades.** Do not add
  `dependency_overrides` for them.
- **`cupertino_icons` stays in the example** because it is part of Flutter's app
  template, although no Dart code uses it.
