import 'package:flutter/rendering.dart';
import 'package:flutter_calendar_carousel/flutter_calendar_carousel.dart';
import 'package:flutter_calendar_carousel/src/weekday_row.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _focused = DateTime(2026, 9, 16);

void main() {
  for (final view in CalendarView.values) {
    // 1080 / 2.625, 1080 / 2.75, and an arbitrary fractional width.
    for (final width in <double>[1080 / 2.625, 1080 / 2.75, 423.5]) {
      testWidgets(
        '${view.name} pages at ${width.toStringAsFixed(2)}px without errors',
        (tester) async {
          for (final focused in <DateTime>[
            DateTime(1950, 3, 15),
            _focused,
            DateTime(2100, 11, 15),
          ]) {
            await _pump(
              tester,
              CalendarCarousel<String>(
                key: ValueKey<DateTime>(focused),
                view: view,
                focusedDate: focused,
              ),
              width: width,
            );
            await tester.fling(
              find.byType(PageView),
              const Offset(-200, 0),
              900,
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
        },
      );
    }
  }

  testWidgets('day typography reaches every date state', (tester) async {
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: _focused,
        selectedDate: DateTime(2026, 9, 17),
        isDateEnabled: (date) => date.day != 18,
        theme: const CalendarCarouselThemeData(
          day: CalendarDayStyle(
            textStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );

    // A weekday, a weekend, the selected date, a disabled date, and an
    // outside date (August 31).
    for (final day in <String>['16', '19', '17', '18', '31']) {
      final style = tester.widget<Text>(find.text(day)).style!;
      expect(style.fontSize, 20, reason: day);
      expect(style.fontWeight, FontWeight.w700, reason: day);
    }
  });

  testWidgets('selection keeps the typography of event and resolver styles', (
    tester,
  ) async {
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: _focused,
        selectedDate: _focused,
        eventsForDate: (date) =>
            date.day == 16 ? const <String>['event'] : const <String>[],
        dayStyleResolver: (_, _) =>
            const CalendarDayStyle(textStyle: TextStyle(fontSize: 18)),
        theme: const CalendarCarouselThemeData(
          withEvents: CalendarDayStyle(
            textStyle: TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
      ),
    );

    final style = tester.widget<Text>(find.text('16')).style!;
    expect(style.fontSize, 18);
    expect(style.fontWeight, FontWeight.w900);
    expect(style.color, _colors(tester).onPrimary);
  });

  for (final fraction in <double>[1, 0.8, 0.5]) {
    testWidgets('weekday labels sit above their columns at $fraction', (
      tester,
    ) async {
      await _pump(
        tester,
        CalendarCarousel<String>(
          focusedDate: _focused,
          firstDayOfWeek: CalendarWeekday.sunday,
          paging: CalendarPagingConfig(viewportFraction: fraction),
        ),
      );

      // September 13 through 19, 2026 is a Sunday-first week.
      // Neighboring pages show the same numbers, so use the focused page's row.
      final pageCenter = tester.getCenter(find.byType(PageView)).dx;
      double columnCenter(int day) => find
          .text('$day')
          .evaluate()
          .map((element) => tester.getCenter(find.byWidget(element.widget)).dx)
          .reduce(
            (a, b) => (a - pageCenter).abs() < (b - pageCenter).abs() ? a : b,
          );
      const labels = <String>['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
      for (var index = 0; index < labels.length; index++) {
        expect(
          tester.getCenter(find.text(labels[index])).dx,
          moreOrLessEquals(columnCenter(13 + index), epsilon: 0.5),
          reason: labels[index],
        );
      }
    });
  }

  testWidgets('weekday labels keep the full width of vertical pages', (
    tester,
  ) async {
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: _focused,
        firstDayOfWeek: CalendarWeekday.sunday,
        paging: const CalendarPagingConfig(
          axis: Axis.vertical,
          viewportFraction: 0.8,
        ),
      ),
    );
    final page = tester.getRect(find.byType(PageView));
    expect(
      tester.getCenter(find.text('Sun')).dx,
      moreOrLessEquals(page.left + page.width / 14, epsilon: 0.5),
    );
  });

  testWidgets('today keeps the typography of its day', (tester) async {
    final today = DateTime.now();
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: today,
        layout: const CalendarLayoutConfig(showOutsideDays: false),
        theme: const CalendarCarouselThemeData(
          day: CalendarDayStyle(textStyle: TextStyle(fontSize: 20)),
        ),
      ),
    );
    final style = tester.widget<Text>(find.text('${today.day}')).style!;
    expect(style.fontSize, 20);
    expect(style.color, _colors(tester).onSecondaryContainer);
  });

  testWidgets('weekday insets do not shrink the labels when space is left', (
    tester,
  ) async {
    Future<Size> labelSize(CalendarWeekdayConfig config) async {
      await _pump(
        tester,
        CalendarCarousel<String>(focusedDate: _focused, weekdays: config),
        height: 600,
      );
      return tester.getRect(find.text('Wed')).size;
    }

    final normal = await labelSize(const CalendarWeekdayConfig());
    expect(
      await labelSize(
        const CalendarWeekdayConfig(margin: EdgeInsets.symmetric(vertical: 12)),
      ),
      normal,
    );
    expect(
      await labelSize(
        const CalendarWeekdayConfig(padding: EdgeInsets.symmetric(vertical: 8)),
      ),
      normal,
    );
  });

  testWidgets('oversized weekday insets never starve the days or header', (
    tester,
  ) async {
    for (final height in <double>[144, 180, 232, 260, 420]) {
      await _pump(
        tester,
        CalendarCarousel<String>(
          focusedDate: _focused,
          weekdays: const CalendarWeekdayConfig(margin: EdgeInsets.all(400)),
        ),
        height: height,
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(PageView)).height,
        greaterThanOrEqualTo(144),
      );
      final showsHeader = height >= 232;
      expect(find.byType(IconButton), findsNWidgets(showsHeader ? 2 : 0));
      if (showsHeader) {
        // At 232, only the smallest header fits beside the page rows.
        expect(
          tester.getSize(find.byType(IconButton).first).height,
          height == 232 ? 32 : 48,
        );
      }
    }
  });

  testWidgets('the selected day shows keyboard focus and hover', (
    tester,
  ) async {
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: _focused,
        selectedDate: _focused,
        onDateSelected: (_, _) {},
      ),
    );

    final button = tester.widget<TextButton>(_dayButton('16'));
    for (final state in <WidgetState>[
      WidgetState.focused,
      WidgetState.hovered,
      WidgetState.pressed,
    ]) {
      final overlay = button.style!.overlayColor!.resolve(<WidgetState>{
        state,
      })!;
      expect(overlay.withValues(alpha: 1), _colors(tester).onPrimary);
      expect(overlay.a, greaterThan(0));
    }
  });

  testWidgets('selection does not recolor unstyled builder content', (
    tester,
  ) async {
    // The builder can paint its own background, which the calendar cannot see.
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: _focused,
        selectedDate: _focused,
        onDateSelected: (_, _) {},
        dayBuilder: (_, day) => ColoredBox(
          color: Colors.amber,
          child: Center(child: Text('${day.date.day}')),
        ),
      ),
    );
    Color? color(String day) =>
        tester.renderObject<RenderParagraph>(find.text(day)).text.style!.color;
    expect(color('16'), color('15'));
  });

  testWidgets('an app-wide overlay color applies to the selected day', (
    tester,
  ) async {
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: _focused,
        selectedDate: _focused,
        onDateSelected: (_, _) {},
      ),
      theme: ThemeData(
        textButtonTheme: const TextButtonThemeData(
          style: ButtonStyle(
            overlayColor: WidgetStatePropertyAll<Color>(Colors.transparent),
          ),
        ),
      ),
    );
    final ink = tester.widget<InkWell>(
      find.descendant(of: _dayButton('16'), matching: find.byType(InkWell)),
    );
    expect(
      ink.overlayColor!.resolve(<WidgetState>{WidgetState.hovered}),
      Colors.transparent,
    );
  });

  testWidgets('state colors replace a foreground paint', (tester) async {
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: _focused,
        selectedDate: _focused,
        theme: CalendarCarouselThemeData(
          day: CalendarDayStyle(
            textStyle: TextStyle(foreground: Paint()..color = Colors.purple),
          ),
        ),
      ),
    );
    Color color(String day) =>
        tester.widget<Text>(find.text(day)).style!.foreground!.color;
    expect(color('15'), isSameColorAs(Colors.purple));
    expect(color('16'), isSameColorAs(_colors(tester).onPrimary));
    expect(color('19'), isSameColorAs(_colors(tester).tertiary));
  });

  testWidgets('a tall custom header keeps the space of weekday insets', (
    tester,
  ) async {
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: _focused,
        weekdays: const CalendarWeekdayConfig(
          padding: EdgeInsets.symmetric(vertical: 8),
        ),
        header: CalendarHeaderConfig(
          builder: (_, _) => const Column(
            children: <Widget>[
              SizedBox(width: 40, height: 60),
              SizedBox(width: 40, height: 40),
            ],
          ),
        ),
      ),
      height: 300,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the day fill covers the cell for any builder content', (
    tester,
  ) async {
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: _focused,
        selectedDate: _focused,
        onDateSelected: (_, _) {},
        dayBuilder: (_, day) => Text('${day.date.day}'),
      ),
    );

    final ink = find.ancestor(of: find.text('16'), matching: find.byType(Ink));
    expect(tester.getSize(ink).width, greaterThan(40));
    expect(tester.getSize(find.text('16')).width, lessThan(30));
    expect(
      tester.getCenter(find.text('16')),
      offsetMoreOrLessEquals(tester.getCenter(ink), epsilon: 0.5),
    );
  });

  testWidgets('navigation at the range edge looks disabled', (tester) async {
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: _focused,
        firstDate: DateTime(2026, 9),
        lastDate: DateTime(2026, 10, 31),
        theme: const CalendarCarouselThemeData(
          header: CalendarHeaderStyle(iconColor: Colors.red),
        ),
      ),
    );

    Color? iconColor(IconData icon) => tester
        .renderObject<RenderParagraph>(
          find.descendant(
            of: find.byIcon(icon),
            matching: find.byType(RichText),
          ),
        )
        .text
        .style!
        .color;

    expect(iconColor(Icons.chevron_right), Colors.red);
    expect(
      iconColor(Icons.chevron_left),
      isSameColorAs(Colors.red.withValues(alpha: 0.38)),
    );
  });

  testWidgets('the header title scales down instead of losing its year', (
    tester,
  ) async {
    await _pump(
      tester,
      CalendarCarousel<String>(focusedDate: _focused),
      width: 160,
      textScale: 3,
    );

    final title = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.text('Sep 2026'),
        matching: find.byType(RichText),
      ),
    );
    expect(title.didExceedMaxLines, isFalse);
    expect(title.size.width, greaterThan(160));
    expect(tester.getRect(find.text('Sep 2026')).width, lessThan(160));
  });

  testWidgets('a side set on the day shape is painted', (tester) async {
    const side = BorderSide(color: Colors.red, width: 3);
    Future<ShapeDecoration> decorationOf(
      CalendarCarouselThemeData theme,
    ) async {
      await _pump(
        tester,
        CalendarCarousel<String>(
          focusedDate: _focused,
          selectedDate: _focused,
          theme: theme,
        ),
      );
      return _decoration(tester, '16');
    }

    const shape = RoundedRectangleBorder(side: side);
    expect(
      (await decorationOf(
        const CalendarCarouselThemeData(
          selected: CalendarDayStyle(shape: shape),
        ),
      )).shape,
      shape,
    );
    // An explicit border in the same style wins.
    expect(
      (await decorationOf(
        const CalendarCarouselThemeData(
          selected: CalendarDayStyle(
            shape: shape,
            border: BorderSide(color: Colors.green),
          ),
        ),
      )).shape,
      const RoundedRectangleBorder(side: BorderSide(color: Colors.green)),
    );
  });

  testWidgets('today markers stay visible without container colors', (
    tester,
  ) async {
    final today = DateTime.now();
    Future<Color?> markerColor({Color? custom, Color? fill}) async {
      await _pump(
        tester,
        CalendarCarousel<String>(
          focusedDate: today,
          eventsForDate: (date) =>
              DateUtils.isSameDay(date, today) ? const ['event'] : const [],
          theme: CalendarCarouselThemeData(
            marker: CalendarMarkerStyle(color: custom),
            today: CalendarDayStyle(backgroundColor: fill),
          ),
        ),
        theme: ThemeData(useMaterial3: false),
      );
      final dot = tester.widget<DecoratedBox>(_markerDot);
      return (dot.decoration as BoxDecoration).color;
    }

    final color = await markerColor();
    final textColor = _colors(tester).onSecondaryContainer;
    expect(color, textColor);
    expect(await markerColor(custom: Colors.blue), Colors.blue);
    // The text color would be even harder to see than the marker's.
    expect(await markerColor(fill: const Color(0xFFE0E0E0)), isNot(textColor));
    // A translucent fill shows the calendar's background instead.
    expect(
      await markerColor(fill: Colors.blue.withValues(alpha: 0.1)),
      isNot(textColor),
    );
  });

  testWidgets('only today replaces the default marker color', (tester) async {
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: _focused,
        eventsForDate: (date) =>
            date.day == 16 ? const <String>['event'] : const <String>[],
        dayStyleResolver: (_, _) =>
            const CalendarDayStyle(backgroundColor: Colors.deepPurple),
      ),
    );
    final dot = tester.widget<DecoratedBox>(_markerDot);
    expect((dot.decoration as BoxDecoration).color, _colors(tester).primary);
  });

  testWidgets('overflow count spacing mirrors in right-to-left layouts', (
    tester,
  ) async {
    Future<double> gap(TextDirection direction) async {
      await _pump(
        tester,
        CalendarCarousel<String>(
          focusedDate: _focused,
          eventsForDate: (date) => date.day == 16
              ? List<String>.filled(9, 'event')
              : const <String>[],
          theme: const CalendarCarouselThemeData(
            marker: CalendarMarkerStyle(spacing: 8, maxVisible: 1),
          ),
        ),
        direction: direction,
        width: 700,
      );
      final count = tester.getRect(find.text('+8'));
      final dot = tester.getRect(_markerDot);
      return direction == TextDirection.ltr
          ? count.left - dot.right
          : dot.left - count.right;
    }

    expect(
      await gap(TextDirection.rtl),
      moreOrLessEquals(await gap(TextDirection.ltr), epsilon: 0.1),
    );
  });

  testWidgets('an app-wide text button border does not outline each day', (
    tester,
  ) async {
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: _focused,
        onDateSelected: (_, _) {},
      ),
      theme: ThemeData(
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            side: const BorderSide(color: Colors.red),
            elevation: 6,
          ),
        ),
      ),
    );

    final material = tester.widget<Material>(
      find
          .descendant(of: _dayButton('16'), matching: find.byType(Material))
          .first,
    );
    expect((material.shape! as OutlinedBorder).side, BorderSide.none);
    expect(material.elevation, 0);
  });

  testWidgets('the weekday background spans the row of partial pages', (
    tester,
  ) async {
    await _pump(
      tester,
      CalendarCarousel<String>(
        focusedDate: _focused,
        paging: const CalendarPagingConfig(viewportFraction: 0.5),
      ),
    );
    expect(tester.getSize(find.byType(WeekdayRow)).width, 360);
  });
}

final _markerDot = find.byWidgetPredicate(
  (widget) =>
      widget is DecoratedBox &&
      widget.decoration is BoxDecoration &&
      (widget.decoration as BoxDecoration).shape == BoxShape.circle,
);

ColorScheme _colors(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(PageView))).colorScheme;

Finder _dayButton(String day) =>
    find.ancestor(of: find.text(day), matching: find.byType(TextButton)).first;

ShapeDecoration _decoration(WidgetTester tester, String day) => tester
    .widgetList<DecoratedBox>(
      find.ancestor(of: find.text(day), matching: find.byType(DecoratedBox)),
    )
    .map((box) => box.decoration)
    .whereType<ShapeDecoration>()
    .first;

Future<void> _pump(
  WidgetTester tester,
  Widget calendar, {
  double width = 360,
  double height = 420,
  double textScale = 1,
  TextDirection direction = TextDirection.ltr,
  ThemeData? theme,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1000, 1000);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      themeAnimationDuration: Duration.zero,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Directionality(
          textDirection: direction,
          child: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(width: width, height: height, child: calendar),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}
