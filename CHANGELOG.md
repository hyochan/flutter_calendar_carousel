## [Unreleased]

## [4.0.5] - 2026-12-25

### Navigation

- Fix the calendar flipping between two pages without end when the parent stores
  the date from `onPageChanged` asynchronously and the user pages twice.
  4.0.4 made this happen with short delays too.
- Fix the header and the grid showing different pages when the calendar or an
  ancestor uses a `PageStorageKey`. The calendar no longer saves its page there;
  store the date from `onPageChanged` to restore it.
- Keep the visible page when the view, first weekday, or date range changes.
  The calendar used to return to an older `focusedDate`, or to move back by one
  page. This needs a parent that rebuilds with the date from `onPageChanged`, or
  that does not store it. Switching from a month to the week view now shows the
  week of the month's fourth day instead of its first, unless that month holds the
  selected date or a `focusedDate` that did not come from `onPageChanged`.
- Keep a swiped page when the layout changes before the swipe comes to rest, once
  the page is past halfway.
- Open the correct week, and do not call `onPageChanged` on mount, when the
  device and the app start weeks on different days.
- Ignore scrolling inside custom day content while a page is dragged.
- Do not attach the day grid to the route's primary scroll controller.
- Fix a stuck or wrong page after the calendar collapses to zero size during a
  page animation or while its date picker is open, and an exception when paging
  is disabled during a drag.
- Keep keyboard focus on the current page when `viewportFraction` is below one.
- Send a page report to the current `onPageChanged` callback.

### Rendering

- Fix debug-mode layout exceptions near today in the default date range on
  fractional widths, such as 411.43 logical pixels on many Android phones.
- Apply the font size, weight, and spacing of `theme.day`, event, and
  `dayStyleResolver` styles to weekend, outside, today, disabled, and selected
  dates. Those states used to reset them. The state styles that
  `CalendarCarouselThemeData.resolve` returns now contain only what is specific
  to the state.
- Align weekday labels with the day columns when `viewportFraction` is below
  one.
- Let the weekday row grow for custom `margin` and `padding` instead of
  shrinking its labels, unless the header is custom.
- Paint a side that is set on `CalendarDayStyle.shape`.
- Show keyboard focus and hover on the selected date.
- Fill the complete day cell when `dayBuilder` returns a small widget. An empty
  widget therefore no longer hides the fill of today or the selected date.
- Show unavailable previous and next buttons as disabled.
- Scale the header title down instead of cutting off its year.
- Use today's text color for its default marker when the marker color is hard to
  see on today's fill.
- Ignore the border and elevation of an app-wide `TextButtonTheme` in day cells.
- Mirror the overflow count spacing in right-to-left layouts.

### Locales

- Use the complete `intl` data for locales that Flutter's localization delegates
  lack, such as `mt`, `ar_DZ`, and `fr_CH`. This changes the first weekday of
  some locales, for example to Monday for `en_MY`. The app's own `DateFormat`
  results do not change.
- Use Traditional Chinese for `zh_MO` and every `zh_Hant` locale, and Simplified
  Chinese for every `zh_Hans` locale.


## [4.0.4] - 2026-12-22

- Fix the header showing another month after a page is dragged past halfway and
  back, or after a page animation is reversed with the opposite button.
- Fix previous and next taps being ignored during the second half of a page
  animation, and staying disabled after a drag to the first or last page and
  back.
- Fix the calendar landing on a distant page when it is resized during a page
  animation.
- Keep page animations and follow-up swipes when the parent stores the date
  from `onPageChanged` in `focusedDate`, as the README recommends. The calendar
  used to jump or stop.
- Report each page change through `onPageChanged` once, and report the original
  page when an animation is interrupted and returns to it.
- Discard an unfinished page drag when the date range, view, or paging
  configuration changes, and keep a page that a button already requested.
- Keep the visible page when a calendar without `firstDate` or `lastDate`
  rebuilds after midnight.


## [4.0.3] - 2026-12-07

- Build and verify the example app against `material_ui` 1.12.0 and Flutter
  3.50.2. The package's `material_ui: ^1.4.0` constraint is unchanged.


## [4.0.2] - 2026-11-30

- Add pub.dev topics, repository and issue-tracker links, funding links, and a
  screenshot to the package metadata.
- Fix the broken Buy Me a Coffee link in the README.


## [4.0.1] - 2026-11-16

- docs(agents): add loop-review workflow (#435)


## [4.0.0] - 2026-11-12

### Breaking changes

- Build on the standalone `material_ui` package instead of the in-framework
  `package:flutter/material.dart`, which Flutter 3.50 deprecates
  ([#431](https://github.com/hyochan/flutter_calendar_carousel/issues/431)).
  Host the calendar under a `material_ui` `MaterialApp`; apps that have not
  migrated should stay on 3.x. The calendar API itself is unchanged.
- Require Dart `^3.13.0` and Flutter `>=3.47.0`, the minimums of `material_ui`.

### Added and changed

- Add a regression test for localized tooltips and the date picker under
  `material_ui` localization delegates.
- Document the 3.x-to-4.0 migration and the `material_ui` hosting requirement.
- Update the example's Android build to Gradle 9.5.0, Android Gradle Plugin
  9.3.1, and Kotlin 2.4.20, which Flutter 3.50 requires, and apply Flutter's
  iOS 15 deployment-target migration.


## [3.0.2] - 2026-09-21

- docs(agents): require labels on issues and pull requests (#433)
- docs(readme): document the material_ui compatibility bridge (#432)


## [3.0.1] - 2026-09-15

- Keep a manual page drag from snapping back to the previous page when it is
  released near the halfway point ([#428](https://github.com/hyochan/flutter_calendar_carousel/issues/428)).
- Check in the analyzer exclusions that Flutter's `analysis_options.yaml`
  migration writes during `flutter pub get`, so release validation runs
  `flutter pub publish --dry-run` from a clean working tree.


## [3.0.0] - 2026-08-09

### Breaking changes

- Redesign the public API around controlled `selectedDate` and `focusedDate`
  values, `onDateSelected`, `onDateLongPressed`, and `onPageChanged` callbacks.
- Replace the 2.x boolean view selector with `CalendarCarousel.month`,
  `CalendarCarousel.week`, and the explicit `CalendarView` enum.
- Remove the package-owned event and marked-date models, adapter interfaces,
  mutable event index, positional day builder, and their deep-import files.
  Applications now provide their own model through `eventsForDate`.
- Group header, weekday, layout, paging, theme, day-style, and marker options
  into focused immutable configuration objects. Calendar size is now controlled
  exclusively by parent constraints, and pages always snap.
- Replace date lists and integer weekday indexes with `isDateEnabled`, Flutter
  `Locale`, and the `CalendarWeekday` enum. The default range now spans 100
  years before and after today.

### Added and changed

- Unify month and week navigation on a lazy, date-only pager that handles every
  first-day-of-week value, year boundaries, range updates, and runtime view
  changes consistently.
- Add named day, marker, date-style, header, and weekday builders with immutable
  details objects and Material-theme-aware defaults.
- Limit the built-in event marker to a configured number of visible dots plus
  one bounded overflow label; custom marker builders run once per marked day.
- Fix controlled selection updates, duplicate page-change callbacks, external
  focus navigation, date-picker lifecycle and locale fallback, and day
  semantics.
- Make rapid header navigation, vertical paging, far date-picker jumps, narrow
  and wide layouts, large text, RTL ordering, and event overflow badges
  deterministic and regression-tested.
- Preserve complete day grids under constrained heights and vertical page
  previews, keep hit targets at full-cell size, expose read-only dates as
  labels, and add customizable event-count semantics with selected-marker
  contrast.
- Keep week views complete when month-only outside-date filtering is enabled,
  and derive today, selection, weekend, and month flags from each cell's date.
- Replace date-dependent tests and the previous example with deterministic
  month/week regression coverage and a concise Material 3 demo.
- Refresh and commit the example lockfile during automated version bumps to prevent recurring release drift ([#409](https://github.com/hyochan/flutter_calendar_carousel/issues/409)).
- Provision pub.dev OIDC credentials in the publish workflow so tagged releases do not wait for interactive authentication ([#403](https://github.com/hyochan/flutter_calendar_carousel/issues/403)).
- Update the example to `intl` 0.20.3, current Android build tooling, iOS 13/UIScene, and Flutter Swift Package Manager integration.
- Add regression coverage for disabled-date predicates and page navigation, and
  build the Android example in CI.
- Synchronize Codex and Claude repository workflows around shared issue, verification, commit, rebase, self-review, and five-minute PR review procedures.
- Document the autonomous maintenance runbooks, PR review loop, and deployment workflow expectations ([#402](https://github.com/hyochan/flutter_calendar_carousel/pull/402)).


## [2.6.11] - 2026-08-08

- fix(maintenance): support current Flutter and release flows (#424)


## [2.6.10] - 2026-07-27

- chore: sync example lockfile version (#423)


## [2.6.9] - 2026-07-20

- chore: sync example lockfile version (#422)


## [2.6.8] - 2026-07-13

- chore: sync example lockfile version (#421)


## [2.6.7] - 2026-07-06

- chore: sync example lockfile version (#418)


## [2.6.6] - 2026-06-29

- chore: sync example lockfile version (#417)


## [2.6.5] - 2026-06-22

- chore: sync example lockfile version (#416)
- chore: sync example lockfile version (#415)


## [2.6.4] - 2026-06-15

- chore: sync example lockfile version (#413)


## [2.6.3] - 2026-06-08

- chore: sync example lockfile version (#412)
- ci: run checks for dependency lockfiles (#408)


## [2.6.2] - 2026-06-01

- chore(deps): weekly lock refresh (#406)


## [2.6.1] - 2026-05-25

- chore(deps): bump example dependencies (#405)


## [2.6.0] - 2026-05-13

- docs: add autonomous maintenance runbooks
- feat: support inactive dates
- feat: support uppercase weekday labels

## [2.5.7] - 2026-04-27

- chore(ci): remove one-shot format/apply-fix workflows

## [2.5.6] - 2026-04-23

- style: apply dart fix and remove unreachable default
- ci: add one-shot workflow to apply dart fix
- style: apply dart format
- ci: add one-shot workflow to apply dart format
- fix(ci): correct YAML syntax in auto-release skip step
- ci: wire up CI, release, and publish workflows

## [2.5.5]

- Bump `flutter_lints` to `^6.0.0` and raise Dart SDK floor to `^3.8.0` ([#401](https://github.com/hyochan/flutter_calendar_carousel/pull/401))

## [2.5.4]

- Update `intl` version [#397](https://github.com/hyochan/flutter_calendar_carousel/pull/397)

## [2.5.3]

- Add ability to configure day border radius by setting `daysBorderRadius` ([#391](https://github.com/hyochan/flutter_calendar_carousel/pull/391))

## [2.5.1]

- Replace bare `Function` types with typedefs ([#393](https://github.com/hyochan/flutter_calendar_carousel/pull/393))
- Add ability to configure day border radius by setting `daysBorderRadius` ([#391](https://github.com/hyochan/flutter_calendar_carousel/pull/391))
- Fix PR links in 2.5.0's changelog not being clickable ([#390](https://github.com/hyochan/flutter_calendar_carousel/pull/390))
- Fix inactive (disabled) days being clickable ([#389](https://github.com/hyochan/flutter_calendar_carousel/pull/389))
- Don't invoke `animateToPage` when page was scrolled manually ([#388](https://github.com/hyochan/flutter_calendar_carousel/pull/388))

## [2.5.0]

- Add linter and code formatting ([#386](https://github.com/hyochan/flutter_calendar_carousel/pull/386))
- Upgrade dependencies and integrate linter ([#384](https://github.com/hyochan/flutter_calendar_carousel/pull/384))
- Support Xcode 16 for iOS ([#385](https://github.com/hyochan/flutter_calendar_carousel/pull/385))
- Migrate Gradle to use declarative plugins block in Android example ([#383](https://github.com/hyochan/flutter_calendar_carousel/pull/383))

## [2.4.4]

Upgrade intl to `^0.19.0`

## [2.4.3]

Upgrade intl to `^0.18.1`

## [2.4.2]

Support Flutter version 3+

## [2.4.1]

Update iOS podspec and `info.plist`

## [2.1.0]

Update build config on flutter V2 embedding (#293)

## [2.0.3]

Multiple days selection using `addRange` method [#285](https://github.com/hyochan/flutter_calendar_carousel/pull/285)

## [2.0.2]

Multiple days selection [#284](https://github.com/hyochan/flutter_calendar_carousel/pull/284)

## [2.0.1]

Null safety improvements [#272](https://github.com/hyochan/flutter_calendar_carousel/pull/272)

## [2.0.1]

Added disableDayPressed option [#267](https://github.com/hyochan/flutter_calendar_carousel/pull/267)

## [2.0.0]

Support null-safety [#260](https://github.com/hyochan/flutter_calendar_carousel/pull/260)

## [1.5.3]

- Add `id` to event model [#257](https://github.com/hyochan/flutter_calendar_carousel/pull/257)

## [1.5.2]

- Bump up `intl` dependency [#254](https://github.com/hyochan/flutter_calendar_carousel/pull/254)

## [1.5.1]

- Bugfix when switching month - "The method 'call' was called on null." [#243](https://github.com/hyochan/flutter_calendar_carousel/pull/243)

## [1.5.0]

- Add key to widget constructor [#234](https://github.com/hyochan/flutter_calendar_carousel/pull/234/files)
- Enhance initilizing page numbers [#231](https://github.com/hyochan/flutter_calendar_carousel/pull/231)

## [1.4.12]

- Handle issue [#207](https://github.com/hyochan/flutter_calendar_carousel/issues/207), [#209](https://github.com/hyochan/flutter_calendar_carousel/issues/209)

## [1.4.11]

- Add first day of week offset to week builder [#204](https://github.com/hyochan/flutter_calendar_carousel/pull/204)

## [1.4.10]

- Fix Calendar displays incorrectly when scrolling horizontally [#193](https://github.com/hyochan/flutter_calendar_carousel/pull/193)

## [1.4.9]

- Target date for custom header

## [1.4.8]

- Add ability to set `targetDate` on header [#183](https://github.com/hyochan/flutter_calendar_carousel/pull/183).

## [1.4.7]

- Fix current day showing incorrectly when using `showOnlyCurrentMonthDate` [#181](https://github.com/hyochan/flutter_calendar_carousel/pull/182).

## [1.4.6]

- Set default `minSelectedDate` and `maxSelectedDate` [#179](https://github.com/hyochan/flutter_calendar_carousel/pull/179).

## [1.4.4]

- Expose `pageScrollPhysics` for pageView.

## [1.4.2]

- Add option for setting scrollDirection [#166](https://github.com/hyochan/flutter_calendar_carousel/pull/166)
- Resolve [#123](https://github.com/hyochan/flutter_calendar_carousel/issues/123) in [#165](https://github.com/hyochan/flutter_calendar_carousel/pull/165).

## [1.4.1]

- Resolve [#164](https://github.com/hyochan/flutter_calendar_carousel/issues/164).

## [1.4.0]

- Resolve [#154](https://github.com/hyochan/flutter_calendar_carousel/issues/154).

## [1.3.29]

- Resolve [#157](https://github.com/hyochan/flutter_calendar_carousel/issues/157).

## [1.3.28]

- Allow the use of generic type with Interface [#149](https://github.com/hyochan/flutter_calendar_carousel/pull/149)
- Added doc to custom weekday builder. Weekday number is now supplied to the builder [#150](https://github.com/hyochan/flutter_calendar_carousel/pull/150)

## [1.3.27]

- customDayBuilder fix.
- Remove date_utils dep.

## [1.3.26]

- Support custom day container feature [#145](https://github.com/hyochan/flutter_calendar_carousel/pull/145).

## [1.3.23]

- Support intl >= 0.15.7 < 0.17.0 to inclease `pub` health
- Removed deprecated methods ~~`markedDates`~~, ~~`markedDateColor`~~
- Fixes [#101](https://github.com/hyochan/flutter_calendar_carousel/issues/101)
- Fixes [#104](https://github.com/hyochan/flutter_calendar_carousel/issues/104)
- Fixes [#112](https://github.com/hyochan/flutter_calendar_carousel/issues/112)
- Fixes [#119](https://github.com/hyochan/flutter_calendar_carousel/issues/119)
- Support long pressed as a feature request[#103](https://github.com/hyochan/flutter_calendar_carousel/issues/103)
- Support semantic label as a feature request [#139](https://github.com/hyochan/flutter_calendar_carousel/issues/139)
- Expose `dayCrossAxisAlignment` and `dayMainAxisAlignment` to resolve [#122](https://github.com/hyochan/flutter_calendar_carousel/issues/122)
- Expose `showIconBehindDayText` to resolve [#131](https://github.com/hyochan/flutter_calendar_carousel/issues/131)
- Fixes [#94](https://github.com/hyochan/flutter_calendar_carousel/issues/94)

## [1.3.20]

- Support intl >= 0.15.7

## [1.3.19]

- Improved customizability for weekday containers [#141](https://github.com/hyochan/flutter_calendar_carousel/pull/141)

## [1.3.18]

- Fix vertical scroll behavior for weekFormat calendar view.
- Reformat code with dartfmt

## [1.3.17]

- Added feature to only show dates from today adding `showOnlyCurrentMonthDate` parameter.

## [1.3.16]

- Added feature for change first day of the week.

## [1.3.15+]

- Ability to disable horizontal scroll to change month with `isScrollable` param.
  - Resolve [#74](https://github.com/hyochan/flutter_calendar_carousel/issues/74)
- Show events in `week` calendar.
  - Resolve [#66](https://github.com/hyochan/flutter_calendar_carousel/issues/66)
- Update breaking docs in pub.
- Expose event list to user.
- Remove print.
- Pass first date of week to onCalendarChanged in week view [#88](https://github.com/hyochan/flutter_calendar_carousel/pull/88)
- Support for passing in custom widgets for next and previous month arrow icons [#95](https://github.com/hyochan/flutter_calendar_carousel/pull/95)

## [1.3.14]

- Code refactoring [#77](https://github.com/hyochan/flutter_calendar_carousel/pull/77)
  - Seperate weekday widget

## [1.3.13]

- Code refactoring [#73](https://github.com/hyochan/flutter_calendar_carousel/pull/73)
  - Seperate header.
  - Add first basic test code.
  - Add composable header widget

## [1.3.12]

- Setting dot icon per event [#71](https://github.com/hyochan/flutter_calendar_carousel/pull/71)

## [1.3.11]

- Fixed `selectledDayTextStyle` property not being respected [#65](https://github.com/hyochan/flutter_calendar_carousel/pull/65).

## [1.3.10]

- Add property for static six week format to keep calendar height consistent between months [#62](https://github.com/hyochan/flutter_calendar_carousel/pull/62).

## [1.3.9]

- Changed priority for `today` higher than `prevMonth` and `nextMonth` and `thisMonth`.

## [1.3.7]

- Ability to choose the weekday format on the constructor [#47](https://github.com/hyochan/flutter_calendar_carousel/pull/47).

## [1.3.6]

- custom event type added [#49](https://github.com/hyochan/flutter_calendar_carousel/pull/49).

## [1.3.5]

- headerTitleTouchable and onHeaderTitlePressed props added [#44](https://github.com/hyochan/flutter_calendar_carousel/pull/44).

## [1.3.4]

- Bug fix. PrevDaysTextStyle and PrevDaysTextStyle overwrite weekendTextStyle [#41](https://github.com/hyochan/flutter_calendar_carousel/issues/41).

## [1.3.3]

- Fixed FlatButton fill and border color. [#37](https://github.com/hyochan/flutter_calendar_carousel/pull/37)
- EventList bug fixing. [#36](https://github.com/hyochan/flutter_calendar_carousel/pull/36)

## [1.3.2]

- Mapping events for better performance. [#34](https://github.com/hyochan/flutter_calendar_carousel/pull/34).

## [1.3.1]

- weekdays bug fix.

## [1.3.0]

- Better localization support for `weekDays`. Setting manually weekdays isn't required now. Related [#23](https://github.com/hyochan/flutter_calendar_carousel/pull/23).
- Add custom icons in event [#28](https://github.com/hyochan/flutter_calendar_carousel/pull/28).

## [1.2.3]

- Add custom physics parameter. Feature in [#21](https://github.com/hyochan/flutter_calendar_carousel/pull/21).

## [1.2.2]

- headerTextStyle fix[#17](https://github.com/hyochan/flutter_calendar_carousel/issues/17).
- Can show or hide header button with `showHeaderButton` attribute.

## [1.2.1]

- Week-format shows current week [#15](https://github.com/hyochan/flutter_calendar_carousel/issues/15).

## [1.2.0]

- Support carousel week calendar.

## [1.1.11]

- Ability to customize weekend days [#13](https://github.com/hyochan/flutter_calendar_carousel/issues/13).

## [1.1.10]

- Support weekFormat but without carousel.

## [1.1.9]

- Updated readme.

## [1.1.8]

- Render multiple marked dates.
- `markedDates` is deprecated. Use `markedDatesMap` instead.

## [1.1.3]

- Mark dates with non-zero times.

## [1.1.2]

- Implemented a way to change the header text style.

## [1.1.1]

- Expose new variables.
  - headerMargin, childAspectRatio, weekDayMargin

## [1.1.0]

- Give proper text color in weekend when it is today.
- Compare month and year for marking today's date. Resolve #3.

## [1.0.3]

- Fixed pub broken image.

## [1.0.2]

- Use `Position` widget to mark the dates.

## [1.0.1]

- Show markedDates.

## [0.2.0]

- Customizable headerWidget.
- Setting weekdays visibility
- Customizable weekend color.

## [0.1.3]

- Rename the top-level "docs" directory to "doc".

## [0.1.1]

- Added readme.

## [0.1.0]

- First release
