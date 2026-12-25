import 'package:flutter/services.dart';
import 'package:flutter_calendar_carousel/flutter_calendar_carousel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final delay in <int>[50, 100, 600, 1900]) {
    testWidgets('a parent that stores reports after ${delay}ms settles', (
      tester,
    ) async {
      final host = await _pumpHost(
        tester,
        configure: (host) => host.storeDelay = Duration(milliseconds: delay),
      );

      await tester.tap(_nextButton());
      await tester.pump(const Duration(milliseconds: 32));
      await tester.tap(_nextButton());
      await _pumpFrames(tester, 300);

      _expectPage(tester, DateTime(2026, 7), 'Jul 2026');
      expect(host.reports, <DateTime>[DateTime(2026, 6), DateTime(2026, 7)]);
    });
  }

  testWidgets('a command while a report is being stored does not loop', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host.storeDelay = const Duration(milliseconds: 600),
    );
    await tester.tap(_nextButton());
    await _pumpFrames(tester, 20);
    host.update(() => host.focusedDate = DateTime(2026, 10, 5));
    await _pumpFrames(tester, 200);

    _expectPage(tester, DateTime(2026, 10), 'Oct 2026');
    // The late June report moves the calendar once more before it settles.
    expect(host.reports, <DateTime>[
      DateTime(2026, 6),
      DateTime(2026, 10),
      DateTime(2026, 10),
    ]);
  });

  testWidgets('quick commands to and fro are all reported', (tester) async {
    // The parent uses focusedDate only for commands and does not store reports.
    final host = await _pumpHost(
      tester,
      configure: (host) => host.storeReports = false,
    );
    const months = <int>[6, 7, 6, 5, 6, 5, 6, 5];
    for (final month in months) {
      host.update(() => host.focusedDate = DateTime(2026, month));
      await _pumpFrames(tester, 10);
      _expectPage(
        tester,
        DateTime(2026, month),
        '${const <int, String>{5: 'May', 6: 'Jun', 7: 'Jul'}[month]} 2026',
      );
    }
    expect(host.reports, <DateTime>[
      for (final month in months) DateTime(2026, month),
    ]);
  });

  testWidgets('quick commands to an asynchronous parent settle', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host.storeDelay = const Duration(milliseconds: 300),
    );
    for (final month in <int>[6, 7]) {
      host.update(() => host.focusedDate = DateTime(2026, month));
      await _pumpFrames(tester, 8);
    }
    await _pumpFrames(tester, 500);
    final reports = host.reports.length;
    await _pumpFrames(tester, 200);
    expect(host.reports, hasLength(reports));
  });

  testWidgets('storing an older report late still allows new commands', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host.storeReports = false,
    );
    for (var page = 0; page < 3; page++) {
      await tester.tap(_nextButton());
      await tester.pumpAndSettle();
    }

    host.update(() => host.focusedDate = DateTime(2026, 6));
    await tester.pumpAndSettle();
    _expectPage(tester, DateTime(2026, 6), 'Jun 2026');

    host.update(() => host.focusedDate = DateTime(2026, 11, 20));
    await tester.pumpAndSettle();
    _expectPage(tester, DateTime(2026, 11), 'Nov 2026');
    expect(host.reports.last, DateTime(2026, 11));
  });

  testWidgets('a command to a page visited before is reported', (tester) async {
    final host = await _pumpHost(tester);
    for (var page = 0; page < 2; page++) {
      await tester.tap(_nextButton());
      await tester.pumpAndSettle();
    }
    host.reports.clear();
    host.update(() => host.focusedDate = DateTime(2026, 6));
    await tester.pumpAndSettle();
    _expectPage(tester, DateTime(2026, 6), 'Jun 2026');
    expect(host.reports, <DateTime>[DateTime(2026, 6)]);
  });

  testWidgets('a parent that never stores reports gets commands reported', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host.storeReports = false,
    );
    for (var page = 0; page < 2; page++) {
      await tester.tap(_nextButton());
      await tester.pumpAndSettle();
    }
    host.reports.clear();
    await tester.pump(const Duration(milliseconds: 2100));
    host.update(() => host.focusedDate = DateTime(2026, 6));
    await tester.pumpAndSettle();
    expect(host.reports, <DateTime>[DateTime(2026, 6)]);
  });

  testWidgets('storing the newest report forgets the older ones', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host.storeReports = false,
    );
    for (var page = 0; page < 2; page++) {
      await tester.tap(_nextButton());
      await tester.pumpAndSettle();
    }
    host.update(() => host.focusedDate = DateTime(2026, 7));
    await tester.pumpAndSettle();
    host.reports.clear();
    host.update(() => host.focusedDate = DateTime(2026, 6));
    await tester.pumpAndSettle();
    expect(host.reports, <DateTime>[DateTime(2026, 6)]);
  });

  testWidgets('an old report stored with another view is reported', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host.storeReports = false,
    );
    for (var page = 0; page < 2; page++) {
      await tester.tap(_nextButton());
      await tester.pumpAndSettle();
    }
    host.reports.clear();
    host.update(() {
      host.focusedDate = DateTime(2026, 6);
      host.view = CalendarView.week;
    });
    await tester.pumpAndSettle();
    expect(host.reports, <DateTime>[DateTime(2026, 5, 31)]);
  });

  testWidgets('a parent that stores another day of the month settles', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host
        ..storeDelay = const Duration(milliseconds: 600)
        ..storedDay = 13,
    );
    await tester.tap(_nextButton());
    await _pumpFrames(tester, 2);
    await tester.tap(_nextButton());
    await _pumpFrames(tester, 200);
    expect(host.reports, <DateTime>[DateTime(2026, 6), DateTime(2026, 7)]);
    _expectPage(tester, DateTime(2026, 7), 'Jul 2026');
  });

  testWidgets('a focused date beyond the range shows once the range grows', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host
        ..focusedDate = DateTime(2026, 9, 10)
        ..lastDate = DateTime(2026, 6, 30),
    );
    _expectPage(tester, DateTime(2026, 6), 'Jun 2026');
    host.update(() => host.lastDate = DateTime(2026, 12, 31));
    await tester.pumpAndSettle();
    _expectPage(tester, DateTime(2026, 9), 'Sep 2026');
  });

  testWidgets('PageStorageKey does not override controlled navigation', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host.calendarKey = const PageStorageKey<int>(1),
    );
    await tester.tap(_nextButton());
    await tester.pumpAndSettle();

    host.update(() => host.focusedDate = DateTime(2026, 10, 5));
    await tester.pumpAndSettle();
    _expectPage(tester, DateTime(2026, 10), 'Oct 2026');

    // Remount with another date.
    host.update(() => host.showCalendar = false);
    await tester.pump();
    host.update(() {
      host.showCalendar = true;
      host.focusedDate = DateTime(2026, 5, 13);
    });
    await tester.pumpAndSettle();
    _expectPage(tester, DateTime(2026, 5), 'May 2026');
  });

  testWidgets('switching views keeps every month', (tester) async {
    final host = await _pumpHost(tester);
    for (var month = 6; month <= 17; month++) {
      await tester.tap(_nextButton());
      await tester.pumpAndSettle();
      final label = tester.widget<Text>(find.textContaining(' 202')).data!;
      host.update(() => host.view = CalendarView.week);
      await tester.pumpAndSettle();
      expect(find.text(label), findsOneWidget);
      host.update(() => host.view = CalendarView.month);
      await tester.pumpAndSettle();
      _expectPage(tester, DateTime(2026, month), label);
    }
  });

  testWidgets('a chosen date stays visible after the view changes', (
    tester,
  ) async {
    for (final storeReports in <bool>[true, false]) {
      await tester.pumpWidget(const SizedBox());
      final host = await _pumpHost(
        tester,
        configure: (host) => host.storeReports = storeReports,
      );
      // Saturday, August 1 is the first day of its page and the last of its
      // week.
      host.update(() => host.focusedDate = DateTime(2026, 8));
      await tester.pumpAndSettle();
      host.update(() => host.view = CalendarView.week);
      await tester.pumpAndSettle();
      expect(_day(DateTime(2026, 8)), findsOneWidget);

      // Sunday, May 31 starts a week whose other days are in June.
      host.update(() => host.focusedDate = DateTime(2026, 5, 31));
      await tester.pumpAndSettle();
      host.update(() => host.view = CalendarView.month);
      await tester.pumpAndSettle();
      _expectPage(tester, DateTime(2026, 5), 'May 2026');
    }
  });

  for (final (view, date, shown) in <(CalendarView, DateTime, String)>[
    (CalendarView.month, DateTime(2026, 5, 13), 'May 2026'),
    (CalendarView.week, DateTime(2026, 5, 31), 'May 2026'),
  ]) {
    for (final button in <bool>[true, false]) {
      testWidgets(
        'a ${view.name} date counts again after paging back, button: $button',
        (tester) async {
          final host = await _pumpHost(
            tester,
            configure: (host) => host
              ..storeReports = false
              ..view = view
              ..focusedDate = date,
          );
          for (final forward in <bool>[true, false]) {
            if (button) {
              await tester.tap(forward ? _nextButton() : _previousButton());
            } else {
              await tester.fling(
                find.byType(PageView),
                Offset(forward ? -200 : 200, 0),
                1500,
              );
            }
            await tester.pumpAndSettle();
          }
          host.update(
            () => host.view = view == CalendarView.month
                ? CalendarView.week
                : CalendarView.month,
          );
          await tester.pumpAndSettle();
          expect(_day(date), findsOneWidget);
          expect(find.text(shown), findsOneWidget);
        },
      );
    }
  }

  testWidgets('selecting an outside day of a reported page is reported', (
    tester,
  ) async {
    // The parent shows the selected date and does not store reports.
    final host = await _pumpHost(
      tester,
      configure: (host) => host
        ..storeReports = false
        ..onDateSelected = (date, _) =>
            host.update(() => host.focusedDate = date),
    );
    for (var page = 0; page < 2; page++) {
      await tester.tap(_nextButton());
      await tester.pumpAndSettle();
    }
    await tester.tap(_day(DateTime(2026, 6, 30)));
    await tester.pumpAndSettle();
    _expectPage(tester, DateTime(2026, 6), 'Jun 2026');
    expect(host.reports, <DateTime>[
      DateTime(2026, 6),
      DateTime(2026, 7),
      DateTime(2026, 6),
    ]);
  });

  testWidgets(
    'a command after a view change to an unreported page is reported',
    (tester) async {
      final host = await _pumpHost(
        tester,
        configure: (host) => host.storeReports = false,
      );
      for (var page = 0; page < 3; page++) {
        await tester.tap(_nextButton());
        await tester.pumpAndSettle();
      }
      host.update(() => host.view = CalendarView.week);
      await tester.pumpAndSettle();
      // August 1 was reported as a month, but its week was not.
      host.update(() => host.focusedDate = DateTime(2026, 7, 30));
      await tester.pumpAndSettle();
      expect(_day(DateTime(2026, 7, 30)), findsOneWidget);
      expect(host.reports.last, DateTime(2026, 7, 26));
    },
  );

  for (final picker in <bool>[false, true]) {
    testWidgets('a tapped page start chooses its week, picker: $picker', (
      tester,
    ) async {
      // The parent from the README, which also stores reports.
      final host = await _pumpHost(
        tester,
        configure: (host) => host
          ..header = const CalendarHeaderConfig(enableDatePicker: true)
          ..onDateSelected = (date, _) => host.update(
            () => host
              ..selectedDate = date
              ..focusedDate = date,
          ),
      );
      // The month reports May 1, which is then already the focused date.
      for (final view in <CalendarView>[
        CalendarView.week,
        CalendarView.month,
      ]) {
        host.update(() => host.view = view);
        await tester.pumpAndSettle();
      }
      expect(host.focusedDate, DateTime(2026, 5));
      if (picker) {
        await tester.tap(find.text('May 2026'));
        await tester.pumpAndSettle();
        final dialog = find.byType(DatePickerDialog);
        await tester.tap(
          find.descendant(of: dialog, matching: find.text('1')).first,
        );
        await tester.tap(
          find.descendant(of: dialog, matching: find.text('OK')),
        );
      } else {
        await tester.tap(_day(DateTime(2026, 5)));
      }
      await tester.pumpAndSettle();
      host.update(() => host.view = CalendarView.week);
      await tester.pumpAndSettle();
      expect(_day(DateTime(2026, 5)), findsOneWidget);
    });
  }

  testWidgets('a tapped page start is chosen without a selected date', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) =>
          host.onDateSelected = (date, _) =>
              host.update(() => host.focusedDate = date),
    );
    for (var page = 0; page < 3; page++) {
      await tester.tap(_nextButton());
      await tester.pumpAndSettle();
    }
    await tester.tap(_day(DateTime(2026, 8)));
    await tester.pumpAndSettle();
    host.update(() => host.view = CalendarView.week);
    await tester.pumpAndSettle();
    expect(_day(DateTime(2026, 8)), findsOneWidget);
  });

  testWidgets('an old tap does not turn a late report into a command', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host
        ..storeDelay = const Duration(milliseconds: 600)
        ..onDateSelected = (date, _) =>
            host.update(() => host.selectedDate = date),
    );
    // June 1 is an outside day of May and the date that June reports.
    await tester.tap(_day(DateTime(2026, 6)));
    await tester.pumpAndSettle();
    for (var page = 0; page < 2; page++) {
      await tester.tap(_nextButton());
      await _pumpFrames(tester, 16);
    }
    await _pumpFrames(tester, 200);
    _expectPage(tester, DateTime(2026, 7), 'Jul 2026');
    expect(host.reports, <DateTime>[DateTime(2026, 6), DateTime(2026, 7)]);
  });

  testWidgets('a date stored during a button animation stays chosen', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host.storedDay = 13,
    );
    await tester.tap(_nextButton());
    await tester.pumpAndSettle();
    host.update(() => host.view = CalendarView.week);
    await tester.pumpAndSettle();
    expect(_day(DateTime(2026, 6, 13)), findsOneWidget);
  });

  testWidgets('a view change during a button animation shows the selection', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host.selectedDate = DateTime(2026, 6, 20),
    );
    await tester.tap(_nextButton());
    await _pumpFrames(tester, 3);
    host.update(() => host.view = CalendarView.week);
    await tester.pumpAndSettle();
    expect(_day(DateTime(2026, 6, 20)), findsOneWidget);
  });

  testWidgets('a cleared date no longer chooses the week', (tester) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host.storeReports = false,
    );
    host.update(() => host.focusedDate = DateTime(2026, 8, 12));
    await tester.pumpAndSettle();
    host.update(() => host.focusedDate = null);
    await tester.pumpAndSettle();
    host.update(
      () => host
        ..selectedDate = DateTime(2026, 8, 27)
        ..view = CalendarView.week,
    );
    await tester.pumpAndSettle();
    expect(_day(DateTime(2026, 8, 27)), findsOneWidget);
  });

  testWidgets('a growing range keeps the page that the parent stored', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host.lastDate = DateTime(2026, 6, 30),
    );
    host.update(() => host.focusedDate = DateTime(2026, 9, 15));
    await tester.pumpAndSettle();
    host.update(() => host.lastDate = DateTime(2026, 12, 31));
    await tester.pumpAndSettle();
    _expectPage(tester, DateTime(2026, 6), 'Jun 2026');
    expect(host.reports, <DateTime>[DateTime(2026, 6)]);
  });

  testWidgets('a button tap counts while another finger holds the page', (
    tester,
  ) async {
    final host = await _pumpHost(tester);
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(PageView)),
    );
    await finger.moveBy(const Offset(-30, 0));
    await finger.moveBy(const Offset(-60, 0));
    await tester.pump();
    await tester.tap(_nextButton(), pointer: 9);
    host.update(() => host.lastDate = DateTime(2030));
    await tester.pumpAndSettle();
    await finger.up();
    await tester.pumpAndSettle();
    _expectPage(tester, DateTime(2026, 6), 'Jun 2026');
  });

  testWidgets('a chosen date counts when a view change shows its month', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host
        ..storeReports = false
        ..view = CalendarView.week,
    );
    await tester.tap(_nextButton());
    await tester.pumpAndSettle();
    expect(_day(DateTime(2026, 5, 13)), findsNothing);
    for (final view in <CalendarView>[CalendarView.month, CalendarView.week]) {
      host.update(() => host.view = view);
      await tester.pumpAndSettle();
      expect(_day(DateTime(2026, 5, 13)), findsOneWidget);
    }
  });

  testWidgets('a date the user paged away from does not choose the month', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host
        ..storeReports = false
        ..focusedDate = DateTime(2026, 6, 30),
    );
    await tester.tap(_nextButton());
    await tester.pumpAndSettle();
    for (final view in <CalendarView>[CalendarView.week, CalendarView.month]) {
      host.update(() => host.view = view);
      await tester.pumpAndSettle();
      expect(find.text('Jul 2026'), findsOneWidget);
    }
  });

  final changes = <String, void Function(_HostState host)>{
    'view': (host) => host.view = CalendarView.week,
    'range': (host) => host.lastDate = DateTime(2030),
    'first weekday': (host) => host.firstDayOfWeek = CalendarWeekday.monday,
    'axis': (host) =>
        host.paging = const CalendarPagingConfig(axis: Axis.vertical),
    'locale': (host) => host.locale = const Locale('en', 'GB'),
    'cleared date': (host) => host.focusedDate = null,
  };
  for (final MapEntry(key: name, value: change) in changes.entries) {
    testWidgets('a $name change keeps the page of a finishing swipe', (
      tester,
    ) async {
      final host = await _pumpHost(tester);
      await tester.fling(find.byType(PageView), const Offset(-150, 0), 1000);
      await _pumpFrames(tester, 20);
      expect(host.reports, isEmpty);
      host.update(() => change(host));
      await tester.pumpAndSettle();
      expect(find.textContaining('Jun'), findsOneWidget);
      expect(host.reports, hasLength(1));
    }, variant: _platforms);
  }

  testWidgets('an initial date on the page start wins over the selection', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host
        ..focusedDate = DateTime(2026, 6)
        ..selectedDate = DateTime(2026, 6, 24),
    );
    host.update(() => host.view = CalendarView.week);
    await tester.pumpAndSettle();
    expect(_day(DateTime(2026, 6)), findsOneWidget);
  });

  testWidgets('an ambient locale change keeps the visible week', (
    tester,
  ) async {
    final locale = await _pumpAmbientLocale(tester, CalendarView.week);
    for (var page = 0; page < 2; page++) {
      await tester.tap(_nextButton());
      await tester.pumpAndSettle();
    }
    locale.value = const Locale('en', 'GB');
    await tester.pumpAndSettle();
    expect(_day(DateTime(2026, 5, 27)), findsOneWidget);
    expect(_day(DateTime(2026, 5, 31)), findsOneWidget);
  });

  testWidgets('an ambient locale change keeps the page of a finishing swipe', (
    tester,
  ) async {
    final locale = await _pumpAmbientLocale(tester, CalendarView.month);
    await tester.fling(find.byType(PageView), const Offset(-150, 0), 1000);
    await _pumpFrames(tester, 20);
    locale.value = const Locale('en', 'GB');
    await tester.pumpAndSettle();
    expect(find.text('Jun 2026'), findsOneWidget);
  }, variant: _platforms);

  for (final button in <bool>[false, true]) {
    testWidgets(
      'an ambient locale change while a finger holds the page, button: $button',
      (tester) async {
        final locale = await _pumpAmbientLocale(tester, CalendarView.month);
        final finger = await tester.startGesture(
          tester.getCenter(find.byType(PageView)),
        );
        await finger.moveBy(const Offset(-30, 0));
        // Without the button, the page is past half but not released yet.
        await finger.moveBy(Offset(button ? -60 : -500, 0));
        await tester.pump();
        if (button) await tester.tap(_nextButton(), pointer: 9);
        locale.value = const Locale('en', 'GB');
        await tester.pumpAndSettle();
        await finger.up();
        await tester.pumpAndSettle();
        expect(find.text(button ? 'Jun 2026' : 'May 2026'), findsOneWidget);
      },
    );
  }

  testWidgets('switching views keeps the page without a focused date', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host
        ..storeReports = false
        ..focusedDate = null
        ..selectedDate = DateTime(2026, 5, 13),
    );
    host.update(() => host.view = CalendarView.week);
    await tester.pumpAndSettle();
    expect(_day(DateTime(2026, 5, 13)), findsOneWidget);

    host.update(() => host.view = CalendarView.month);
    await tester.tap(_nextButton());
    await tester.pumpAndSettle();
    await tester.tap(_nextButton());
    await tester.pumpAndSettle();
    final label = tester.widget<Text>(find.textContaining('2026')).data!;

    // The selected date is on another page now, so it must not be used.
    host.update(() => host.view = CalendarView.week);
    await tester.pumpAndSettle();
    expect(find.text(label), findsOneWidget);
  });

  testWidgets('changing the first weekday repeatedly keeps the week', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host
        ..view = CalendarView.week
        ..firstDayOfWeek = CalendarWeekday.sunday,
    );
    await tester.tap(_nextButton());
    await tester.pumpAndSettle();
    for (var round = 0; round < 3; round++) {
      for (final day in <CalendarWeekday>[
        CalendarWeekday.monday,
        CalendarWeekday.sunday,
      ]) {
        host.update(() => host.firstDayOfWeek = day);
        await tester.pumpAndSettle();
      }
    }
    expect(_day(DateTime(2026, 5, 20)), findsOneWidget);
  });

  testWidgets('extending the range keeps the page the user moved to', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host
        ..storeReports = false
        ..lastDate = DateTime(2026, 12, 31),
    );
    await tester.tap(_nextButton());
    await tester.pumpAndSettle();
    host.update(() => host.lastDate = DateTime(2027, 12, 31));
    await tester.pumpAndSettle();
    _expectPage(tester, DateTime(2026, 6), 'Jun 2026');
    expect(host.reports, <DateTime>[DateTime(2026, 6)]);
  });

  testWidgets('mounting never reports a page', (tester) async {
    // The device starts weeks on Monday, but the app supports only US English.
    tester.platformDispatcher.localesTestValue = const <Locale>[
      Locale('de', 'DE'),
    ];
    tester.platformDispatcher.localeTestValue = const Locale('de', 'DE');
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final host = await _pumpHost(
      tester,
      configure: (host) => host
        ..locale = null
        ..view = CalendarView.week,
    );
    await tester.pumpAndSettle();

    expect(host.reports, isEmpty);
    expect(_day(DateTime(2026, 5, 10)), findsOneWidget);
    expect(_day(DateTime(2026, 5, 16)), findsOneWidget);
  });

  testWidgets('scrollables inside day content do not end a page drag', (
    tester,
  ) async {
    final inner = ScrollController();
    addTearDown(inner.dispose);
    final host = await _pumpHost(
      tester,
      configure: (host) =>
          host.dayBuilder = (_, day) =>
              DateUtils.isSameDay(day.date, DateTime(2026, 5, 13))
              ? SingleChildScrollView(
                  controller: inner,
                  child: const SizedBox(height: 400, width: 10),
                )
              : null,
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(PageView)),
    );
    await gesture.moveBy(const Offset(-20, 0));
    await gesture.moveBy(const Offset(-300, 0));
    await tester.pump();
    inner.jumpTo(50);
    await tester.pump();
    expect(find.text('May 2026'), findsOneWidget);

    await gesture.moveBy(const Offset(300, 0));
    await tester.pump(const Duration(seconds: 1));
    await gesture.up();
    await tester.pumpAndSettle();
    _expectPage(tester, DateTime(2026, 5), 'May 2026');
    expect(host.reports, isEmpty);
  });

  testWidgets('the day grid leaves the primary scroll controller alone', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              SizedBox(
                height: 400,
                child: CalendarCarousel<String>(
                  focusedDate: DateTime(2026, 5, 13),
                ),
              ),
              Expanded(
                child: Scrollbar(
                  thumbVisibility: true,
                  child: ListView(
                    primary: true,
                    children: const <Widget>[SizedBox(height: 2000)],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }, variant: _platforms);

  for (final axis in Axis.values) {
    testWidgets('collapsing during a ${axis.name} animation keeps its target', (
      tester,
    ) async {
      final host = await _pumpHost(
        tester,
        configure: (host) => host.paging = CalendarPagingConfig(axis: axis),
      );
      await tester.tap(_nextButton());
      await tester.pump();
      await _pumpFrames(tester, 2);
      host.update(
        () => host.size = axis == Axis.horizontal
            ? const Size(0, 460)
            : const Size(400, 0),
      );
      await _pumpFrames(tester, 40);
      host.update(() => host.size = const Size(400, 460));
      await tester.pumpAndSettle();
      _expectPage(tester, DateTime(2026, 6), 'Jun 2026');

      await tester.tap(_nextButton());
      await tester.pumpAndSettle();
      _expectPage(tester, DateTime(2026, 7), 'Jul 2026');
      expect(host.reports, <DateTime>[DateTime(2026, 6), DateTime(2026, 7)]);
    }, variant: _platforms);
  }

  testWidgets('a date picked while the calendar is collapsed is shown', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) =>
          host.header = const CalendarHeaderConfig(enableDatePicker: true),
    );
    await tester.tap(find.text('May 2026'));
    await tester.pumpAndSettle();
    host.update(() => host.size = const Size(0, 460));
    await tester.pumpAndSettle();
    final dialog = find.byType(DatePickerDialog);
    await tester.tap(
      find.descendant(of: dialog, matching: find.byIcon(Icons.chevron_right)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: dialog, matching: find.text('20')));
    await tester.pump();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    host.update(() => host.size = const Size(400, 460));
    await tester.pumpAndSettle();
    _expectPage(tester, DateTime(2026, 6), 'Jun 2026');
    expect(host.reports, <DateTime>[DateTime(2026, 6)]);
  });

  testWidgets('disabling paging while a full page is held keeps that page', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host.lastDate = DateTime(2026, 6, 30),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(PageView)),
    );
    await gesture.moveBy(const Offset(-20, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(-400, 0));
    await tester.pump();
    host.update(() => host.paging = const CalendarPagingConfig(enabled: false));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await gesture.up();
    await tester.pumpAndSettle();
    _expectPage(tester, DateTime(2026, 6), 'Jun 2026');
    expect(host.reports, <DateTime>[DateTime(2026, 6)]);
  });

  testWidgets('keyboard focus skips the visible neighbors of a page', (
    tester,
  ) async {
    final focused = <DateTime>[];
    final host = await _pumpHost(
      tester,
      configure: (host) => host
        ..header = const CalendarHeaderConfig(visible: false)
        ..paging = const CalendarPagingConfig(viewportFraction: 0.8)
        ..dayBuilder = (_, day) => Focus(
          onFocusChange: (value) {
            if (value) focused.add(day.date);
          },
          child: const SizedBox.expand(),
        ),
    );
    for (var press = 0; press < 40; press++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
    }
    expect(focused.take(3), <DateTime>[
      DateTime(2026, 5),
      DateTime(2026, 5, 2),
      DateTime(2026, 5, 3),
    ]);
    expect(focused.where((date) => date.month != 5), isEmpty);
    expect(host.reports, isEmpty);
  });

  testWidgets('the traversal policy of the app orders the days', (
    tester,
  ) async {
    final focused = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FocusTraversalGroup(
            policy: OrderedTraversalPolicy(),
            child: CalendarCarousel<String>(
              focusedDate: DateTime(2026, 5, 13),
              header: const CalendarHeaderConfig(visible: false),
              dayBuilder: (_, day) => day.isOutsideMonth
                  ? null
                  : FocusTraversalOrder(
                      order: NumericFocusOrder(-day.date.day.toDouble()),
                      child: Focus(
                        onFocusChange: (value) {
                          if (value) focused.add(day.date.day);
                        },
                        child: const SizedBox.expand(),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
    for (var press = 0; press < 3; press++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
    }
    expect(focused, <int>[31, 30, 29]);
  });

  testWidgets('a report uses the callback of the current widget', (
    tester,
  ) async {
    final host = await _pumpHost(tester);
    final received = <DateTime>[];
    await tester.tap(_nextButton());
    host.update(() => host.onPageChanged = received.add);
    await tester.pumpAndSettle();
    expect(received, <DateTime>[DateTime(2026, 6)]);
    expect(host.reports, isEmpty);
  });
}

const _platforms = TargetPlatformVariant(<TargetPlatform>{
  TargetPlatform.android,
  TargetPlatform.iOS,
});

Future<void> _pumpFrames(WidgetTester tester, int count) async {
  for (var frame = 0; frame < count; frame++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

/// Pumps a calendar whose locale changes only through its dependencies.
///
/// The calendar widget itself is not rebuilt by the returned notifier.
Future<ValueNotifier<Locale>> _pumpAmbientLocale(
  WidgetTester tester,
  CalendarView view,
) async {
  final locale = ValueNotifier<Locale>(const Locale('en', 'US'));
  addTearDown(locale.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ValueListenableBuilder<Locale>(
          valueListenable: locale,
          builder: (context, value, child) => Localizations.override(
            context: context,
            locale: value,
            child: child,
          ),
          child: CalendarCarousel<String>(
            view: view,
            focusedDate: DateTime(2026, 5, 13),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return locale;
}

Finder _nextButton() => find.widgetWithIcon(IconButton, Icons.chevron_right);

Finder _previousButton() => find.byIcon(Icons.chevron_left);

Finder _day(DateTime date) => find.byKey(ValueKey<DateTime>(date));

void _expectPage(WidgetTester tester, DateTime month, String label) {
  expect(find.text(label), findsOneWidget);
  expect(_day(DateTime(month.year, month.month, 15)), findsOneWidget);
}

Future<_HostState> _pumpHost(
  WidgetTester tester, {
  void Function(_HostState host)? configure,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 600);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: _Host(configure: configure)));
  await tester.pump();
  return tester.state<_HostState>(find.byType(_Host));
}

class _Host extends StatefulWidget {
  const _Host({this.configure});

  final void Function(_HostState host)? configure;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  final List<DateTime> reports = <DateTime>[];
  Key? calendarKey;
  bool showCalendar = true;
  Size size = const Size(400, 460);
  DateTime? focusedDate = DateTime(2026, 5, 13);
  DateTime? selectedDate;
  DateTime? lastDate;
  Locale? locale = const Locale('en', 'US');
  CalendarView view = CalendarView.month;
  CalendarWeekday? firstDayOfWeek;
  CalendarPagingConfig paging = const CalendarPagingConfig();
  CalendarDayBuilder<String>? dayBuilder;
  OnDateSelected<String>? onDateSelected;
  ValueChanged<DateTime>? onPageChanged;
  bool storeReports = true;
  Duration? storeDelay;
  int? storedDay;
  CalendarHeaderConfig header = const CalendarHeaderConfig();

  @override
  void initState() {
    super.initState();
    widget.configure?.call(this);
  }

  void update(VoidCallback change) => setState(change);

  void _handleReport(DateTime date) {
    reports.add(date);
    if (!storeReports) return;
    final day = storedDay;
    if (day != null) date = DateTime(date.year, date.month, day);
    final delay = storeDelay;
    if (delay == null) {
      setState(() => focusedDate = date);
    } else {
      Future<void>.delayed(delay, () {
        if (mounted) setState(() => focusedDate = date);
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Align(
      alignment: Alignment.topLeft,
      child: SizedBox.fromSize(
        size: size,
        child: showCalendar
            ? CalendarCarousel<String>(
                key: calendarKey,
                locale: locale,
                view: view,
                focusedDate: focusedDate,
                selectedDate: selectedDate,
                lastDate: lastDate,
                firstDayOfWeek: firstDayOfWeek,
                paging: paging,
                header: header,
                dayBuilder: dayBuilder,
                onDateSelected: onDateSelected,
                onPageChanged: onPageChanged ?? _handleReport,
              )
            : null,
      ),
    ),
  );
}
