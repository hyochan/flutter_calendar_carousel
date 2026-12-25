import 'package:flutter/rendering.dart';
import 'package:flutter_calendar_carousel/flutter_calendar_carousel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Documented behavior that no other test would notice breaking.
final _focused = DateTime(2026, 9, 16);

void main() {
  group('day style priority', () {
    // README order, lowest first. Each state sets its own color.
    const order = <String>[
      'day',
      'weekend',
      'outsideMonth',
      'withEvents',
      'resolver',
      'today',
      'disabled',
      'selected',
    ];
    final colors = <String, Color>{
      for (final (index, name) in order.indexed)
        name: Color(0xFF000001 + index),
    };
    CalendarDayStyle style(String name) =>
        CalendarDayStyle(backgroundColor: colors[name]);
    final theme = CalendarCarouselThemeData(
      day: style('day'),
      weekend: style('weekend'),
      outsideMonth: style('outsideMonth'),
      withEvents: style('withEvents'),
      today: style('today'),
      disabled: style('disabled'),
      selected: style('selected'),
    );

    for (var top = 0; top < order.length; top++) {
      test('${order[top]} overrides every earlier state', () {
        bool active(String name) => order.indexOf(name) <= top;
        final resolved = theme.resolveDayStyle(
          isWeekend: active('weekend'),
          isOutsideMonth: active('outsideMonth'),
          hasEvents: active('withEvents'),
          dateStyle: active('resolver') ? style('resolver') : null,
          isToday: active('today'),
          isEnabled: !active('disabled'),
          isSelected: active('selected'),
        );
        expect(resolved.backgroundColor, colors[order[top]]);
      });
    }
  });

  testWidgets('the resolver sees each state that ranks below it', (
    tester,
  ) async {
    final seen = <DateTime, CalendarDayStyle>{};
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: _focused,
        selectedDate: _focused,
        isDateEnabled: (date) => date.day != 18,
        eventsForDate: (date) =>
            date.day == 17 ? const <String>['event'] : const <String>[],
        dayStyleResolver: (_, day) {
          seen[day.date] = day.style;
          return null;
        },
        theme: const CalendarCarouselThemeData(
          day: CalendarDayStyle(backgroundColor: Colors.white),
          weekend: CalendarDayStyle(backgroundColor: Colors.blue),
          outsideMonth: CalendarDayStyle(backgroundColor: Colors.grey),
          withEvents: CalendarDayStyle(backgroundColor: Colors.amber),
          disabled: CalendarDayStyle(backgroundColor: Colors.purple),
          selected: CalendarDayStyle(backgroundColor: Colors.red),
        ),
      ),
    );

    expect(seen[DateTime(2026, 9, 15)]!.backgroundColor, Colors.white);
    expect(seen[DateTime(2026, 9, 19)]!.backgroundColor, Colors.blue);
    expect(seen[DateTime(2026, 8, 31)]!.backgroundColor, Colors.grey);
    expect(seen[DateTime(2026, 9, 17)]!.backgroundColor, Colors.amber);
    // Disabled and selected rank above the resolver.
    expect(seen[DateTime(2026, 9, 18)]!.backgroundColor, Colors.white);
    expect(seen[_focused]!.backgroundColor, Colors.white);
  });

  testWidgets('the resolver does not see the style of today', (tester) async {
    CalendarDayStyle? seen;
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: DateTime.now(),
        dayStyleResolver: (_, day) {
          if (day.isToday) seen = day.style;
          return null;
        },
        theme: const CalendarCarouselThemeData(
          today: CalendarDayStyle(backgroundColor: Colors.lime),
        ),
      ),
    );
    expect(seen!.backgroundColor, Colors.transparent);
  });

  testWidgets('the locale decides which days are the weekend', (tester) async {
    final weekend = <int>{};
    await _pump(
      tester,
      CalendarCarousel<String>.week(
        focusedDate: _focused,
        locale: const Locale('ar', 'EG'),
        dayBuilder: (_, day) {
          if (day.isWeekend) weekend.add(day.date.weekday);
          return null;
        },
      ),
    );
    expect(weekend, <int>{DateTime.friday, DateTime.saturday});
  });

  testWidgets('today is marked and styled', (tester) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final todayDetails = <DateTime>[];
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: today,
        dayBuilder: (_, day) {
          if (day.isToday) todayDetails.add(day.date);
          return null;
        },
        theme: const CalendarCarouselThemeData(
          today: CalendarDayStyle(backgroundColor: Colors.lime),
        ),
      ),
    );
    expect(todayDetails.toSet(), <DateTime>{today});
    expect(_decorationOn(tester, today).color, Colors.lime);
  });

  testWidgets('day colors, shapes, borders, and alignment are painted', (
    tester,
  ) async {
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: _focused,
        theme: const CalendarCarouselThemeData(
          day: CalendarDayStyle(
            backgroundColor: Colors.amber,
            shape: BeveledRectangleBorder(),
            border: BorderSide(color: Colors.red),
            alignment: Alignment.topLeft,
          ),
        ),
      ),
    );
    final decoration = _decorationOn(tester, _focused);
    expect(decoration.color, Colors.amber);
    expect(
      decoration.shape,
      const BeveledRectangleBorder(side: BorderSide(color: Colors.red)),
    );
    final cell = tester.getRect(_day(_focused));
    final number = tester.getRect(find.text('16'));
    expect(number.center.dx, lessThan(cell.center.dx - 5));
    expect(number.center.dy, lessThan(cell.center.dy - 5));
  });

  testWidgets('fixedSixWeeks adds the rows that a month does not need', (
    tester,
  ) async {
    Future<int> cells(bool fixedSixWeeks) async {
      await _pump(
        tester,
        CalendarCarousel<String>(
          focusedDate: _focused,
          firstDayOfWeek: CalendarWeekday.sunday,
          layout: CalendarLayoutConfig(fixedSixWeeks: fixedSixWeeks),
        ),
      );
      return tester
          .widgetList(
            find.byWidgetPredicate((w) => w.key is ValueKey<DateTime>),
          )
          .length;
    }

    expect(await cells(false), 35);
    expect(await cells(true), 42);
  });

  testWidgets('disabled paging ignores drags but keeps the buttons', (
    tester,
  ) async {
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: _focused,
        paging: const CalendarPagingConfig(enabled: false),
      ),
    );
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Sep 2026'), findsOneWidget);
    await tester.tap(find.widgetWithIcon(IconButton, Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(find.text('Oct 2026'), findsOneWidget);
  });

  testWidgets('custom paging physics reach the page view', (tester) async {
    const physics = BouncingScrollPhysics();
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: _focused,
        paging: const CalendarPagingConfig(physics: physics),
      ),
    );
    expect(tester.widget<PageView>(find.byType(PageView)).physics, physics);
  });

  testWidgets('markers never block taps on their date', (tester) async {
    final taps = <DateTime>[];
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: _focused,
        eventsForDate: (date) =>
            date.day == 16 ? const <String>['event'] : const <String>[],
        markerBuilder: (_, _) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => fail('The marker received the tap.'),
        ),
        onDateSelected: (date, _) => taps.add(date),
      ),
    );
    await tester.tap(_day(_focused));
    expect(taps, <DateTime>[_focused]);
  });

  testWidgets('the overflow count can be hidden', (tester) async {
    for (final visible in <bool>[true, false]) {
      await _pump(
        tester,
        CalendarCarousel<String>(
          focusedDate: _focused,
          eventsForDate: (date) => date.day == 16
              ? List<String>.filled(5, 'event')
              : const <String>[],
          theme: CalendarCarouselThemeData(
            marker: CalendarMarkerStyle(showOverflowCount: visible),
          ),
        ),
      );
      expect(find.text('+2'), visible ? findsOneWidget : findsNothing);
    }
  });

  testWidgets('header configuration is rendered', (tester) async {
    Future<Rect> title(CalendarHeaderConfig header) async {
      await _pump(
        tester,
        CalendarCarousel<String>(
          focusedDate: _focused,
          header: header,
          theme: const CalendarCarouselThemeData(
            header: CalendarHeaderStyle(
              backgroundColor: Colors.lime,
              iconColor: Colors.red,
            ),
          ),
        ),
      );
      return tester.getRect(find.text('Sep 2026'));
    }

    final normal = await title(const CalendarHeaderConfig());
    expect(
      tester.widget<Icon>(find.byIcon(Icons.chevron_left)).color,
      Colors.red,
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is ColoredBox && widget.color == Colors.lime,
      ),
      findsOneWidget,
    );

    final moved = await title(
      const CalendarHeaderConfig(
        margin: EdgeInsets.only(top: 40),
        previousIcon: Icon(Icons.west),
        nextIcon: Icon(Icons.east),
      ),
    );
    expect(moved.top, normal.top + 24);
    expect(find.byIcon(Icons.west), findsOneWidget);
    expect(find.byIcon(Icons.east), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left), findsNothing);
  });

  testWidgets('custom headers receive null actions at the range edges', (
    tester,
  ) async {
    late CalendarHeaderDetails details;
    Future<void> pumpRange(DateTime first, DateTime last) => _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: _focused,
        firstDate: first,
        lastDate: last,
        header: CalendarHeaderConfig(
          builder: (_, value) {
            details = value;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    await pumpRange(DateTime(2026, 9, 2), DateTime(2026, 9, 20));
    expect(details.onPrevious, isNull);
    expect(details.onNext, isNull);
    await pumpRange(DateTime(2026, 8), DateTime(2026, 10));
    expect(details.onPrevious, isNotNull);
    expect(details.onNext, isNotNull);
  });

  testWidgets('weekday row styling is rendered', (tester) async {
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: _focused,
        weekdays: const CalendarWeekdayConfig(
          margin: EdgeInsets.only(left: 50),
          padding: EdgeInsets.only(right: 60),
        ),
        theme: const CalendarCarouselThemeData(
          weekday: CalendarWeekdayStyle(
            backgroundColor: Colors.lime,
            textStyle: TextStyle(fontSize: 7),
          ),
        ),
      ),
    );
    final background = find.byWidgetPredicate(
      (widget) => widget is ColoredBox && widget.color == Colors.lime,
    );
    expect(tester.getRect(background).left, 50);
    expect(tester.getRect(background).right, 360);
    expect(tester.getRect(find.text('Sun')).left, greaterThanOrEqualTo(50));
    expect(tester.getRect(find.text('Sat')).right, lessThanOrEqualTo(300));
    expect(tester.widget<Text>(find.text('Sun')).style!.fontSize, 7);
  });

  testWidgets('the picker starts on the selected date and blocks others', (
    tester,
  ) async {
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: _focused,
        selectedDate: DateTime(2026, 9, 24),
        isDateEnabled: (date) => date.day != 25,
        header: const CalendarHeaderConfig(enableDatePicker: true),
        onDateSelected: (_, _) {},
      ),
    );
    await tester.tap(find.text('Sep 2026'));
    await tester.pumpAndSettle();
    final picker = tester.widget<DatePickerDialog>(
      find.byType(DatePickerDialog),
    );
    expect(picker.initialDate, DateTime(2026, 9, 24));
    expect(picker.selectableDayPredicate!(DateTime(2026, 9, 25)), isFalse);
    expect(picker.selectableDayPredicate!(DateTime(2026, 9, 26)), isTrue);
  });

  testWidgets('a week is labeled with the month of its middle day', (
    tester,
  ) async {
    // Sunday, May 31 through Saturday, June 6.
    await _pump(
      tester,
      CalendarCarousel<String>.week(
        focusedDate: DateTime(2026, 5, 31),
        firstDayOfWeek: CalendarWeekday.sunday,
      ),
    );
    expect(find.text('Jun 2026'), findsOneWidget);
  });
}

Finder _day(DateTime date) => find.byKey(ValueKey<DateTime>(date));

ShapeDecoration _decorationOn(WidgetTester tester, DateTime date) => tester
    .renderObjectList<RenderDecoratedBox>(
      find.descendant(of: _day(date), matching: find.byType(DecoratedBox)),
    )
    .map((box) => box.decoration)
    .whereType<ShapeDecoration>()
    .first;

Future<void> _pump(WidgetTester tester, Widget calendar) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 700);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: 360, height: 420, child: calendar),
        ),
      ),
    ),
  );
  await tester.pump();
}
