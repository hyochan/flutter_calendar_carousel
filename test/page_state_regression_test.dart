import 'package:flutter/services.dart';
import 'package:flutter_calendar_carousel/flutter_calendar_carousel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final delay in <int>[50, 100, 600]) {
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
      await _pumpFrames(tester, 120);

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
    expect(host.reports, <DateTime>[DateTime(2026, 6), DateTime(2026, 10)]);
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

  testWidgets('switching views keeps the page a controlled parent stored', (
    tester,
  ) async {
    final host = await _pumpHost(tester);
    await tester.tap(_nextButton());
    await tester.pumpAndSettle();

    host.update(() => host.view = CalendarView.week);
    await tester.pumpAndSettle();
    expect(find.text('Jun 2026'), findsOneWidget);

    host.update(() => host.view = CalendarView.month);
    await tester.pumpAndSettle();
    _expectPage(tester, DateTime(2026, 6), 'Jun 2026');
  });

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

  testWidgets(
    'the day grid leaves the primary scroll controller alone',
    (tester) async {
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
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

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
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 16));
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
    });
  }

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

  testWidgets('keyboard focus finishes a page before its visible neighbor', (
    tester,
  ) async {
    final host = await _pumpHost(
      tester,
      configure: (host) => host
        ..onDateSelected = ((_, _) {})
        ..paging = const CalendarPagingConfig(viewportFraction: 0.8),
    );
    for (var press = 0; press < 16; press++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
    }
    expect(host.reports, isEmpty);
    expect(find.text('May 2026'), findsOneWidget);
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

Future<void> _pumpFrames(WidgetTester tester, int count) async {
  for (var frame = 0; frame < count; frame++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Finder _nextButton() => find.widgetWithIcon(IconButton, Icons.chevron_right);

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

  @override
  void initState() {
    super.initState();
    widget.configure?.call(this);
  }

  void update(VoidCallback change) => setState(change);

  void _handleReport(DateTime date) {
    reports.add(date);
    if (!storeReports) return;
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
                dayBuilder: dayBuilder,
                onDateSelected: onDateSelected,
                onPageChanged: onPageChanged ?? _handleReport,
              )
            : null,
      ),
    ),
  );
}
