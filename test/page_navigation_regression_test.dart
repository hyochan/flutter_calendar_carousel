import 'package:flutter_calendar_carousel/flutter_calendar_carousel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final controlled in <bool>[true, false]) {
    final mode = controlled ? 'controlled' : 'uncontrolled';

    testWidgets('resizing during a page animation keeps its target ($mode)', (
      tester,
    ) async {
      final host = await _pumpHost(tester, controlled: controlled);

      await tester.tap(_nextButton());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      host.update(() => host.width = 700);
      await tester.pumpAndSettle();

      _expectPage(tester, host, DateTime(2026, 6), 'Jun 2026');
      expect(host.reports, <DateTime>[DateTime(2026, 6)]);
    });

    testWidgets('resizing from onPageChanged keeps the target ($mode)', (
      tester,
    ) async {
      final host = await _pumpHost(
        tester,
        controlled: controlled,
        axis: Axis.vertical,
        heightFor: (date) => date.month.isEven ? 460 : 500,
      );

      await tester.tap(_nextButton());
      await tester.pumpAndSettle();

      _expectPage(tester, host, DateTime(2026, 6), 'Jun 2026');
      expect(host.reports, <DateTime>[DateTime(2026, 6)]);
    });

    testWidgets('next works after dragging to the last page and back ($mode)', (
      tester,
    ) async {
      final host = await _pumpHost(
        tester,
        controlled: controlled,
        lastDate: DateTime(2026, 6, 30),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(PageView)),
      );
      await gesture.moveBy(const Offset(-260, 0));
      await tester.pump();
      host.update(() {});
      await tester.pump();
      await gesture.moveBy(const Offset(240, 0));
      await tester.pump(const Duration(seconds: 1));
      await gesture.up();
      await tester.pumpAndSettle();

      _expectPage(tester, host, DateTime(2026, 5), 'May 2026');
      expect(tester.widget<IconButton>(_nextButton()).onPressed, isNotNull);
    });

    testWidgets('continuing a page animation by hand reports once ($mode)', (
      tester,
    ) async {
      final host = await _pumpHost(tester, controlled: controlled);

      final gesture = await _grabNextAnimation(tester);
      await gesture.moveBy(const Offset(-200, 0));
      await tester.pump(const Duration(seconds: 1));
      await gesture.up();
      await tester.pumpAndSettle();

      _expectPage(tester, host, DateTime(2026, 6), 'Jun 2026');
      expect(host.reports, <DateTime>[DateTime(2026, 6)]);
    });

    testWidgets('settling between two requested pages reports it ($mode)', (
      tester,
    ) async {
      final host = await _pumpHost(tester, controlled: controlled);

      await tester.tap(_nextButton());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      await tester.tap(_nextButton());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(PageView)),
      );
      final page = tester
          .widget<PageView>(find.byType(PageView))
          .controller!
          .page!;
      final june = host.pageOf(DateTime(2026, 6));
      await gesture.moveBy(Offset((page - june) * host.width, 0));
      await tester.pump(const Duration(seconds: 1));
      await gesture.up();
      await tester.pumpAndSettle();

      _expectPage(tester, host, DateTime(2026, 6), 'Jun 2026');
      expect(host.reports.first, DateTime(2026, 6));
      expect(host.reports, contains(DateTime(2026, 7)));
      expect(host.reports.last, DateTime(2026, 6));
    });

    testWidgets('a viewport change after a grab corrects the report ($mode)', (
      tester,
    ) async {
      final host = await _pumpHost(tester, controlled: controlled);

      final gesture = await _grabNextAnimation(tester);
      await gesture.moveBy(const Offset(60, 0));
      await tester.pump(const Duration(milliseconds: 50));
      host.update(() => host.viewportFraction = 0.9);
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      _expectPage(tester, host, DateTime(2026, 5), 'May 2026');
      expect(host.reports, <DateTime>[DateTime(2026, 6), DateTime(2026, 5)]);
    });

    testWidgets(
      'focusing the old page during an animation reports it ($mode)',
      (tester) async {
        final host = await _pumpHost(tester, controlled: controlled);

        await tester.tap(_nextButton());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        host.update(() => host.focusedDate = DateTime(2026, 5, 20));
        await tester.pumpAndSettle();

        expect(find.text('May 2026'), findsOneWidget);
        expect(host.reports, <DateTime>[DateTime(2026, 6), DateTime(2026, 5)]);
      },
    );

    testWidgets('a second swipe during settling is kept ($mode)', (
      tester,
    ) async {
      final host = await _pumpHost(tester, controlled: controlled);
      final pages = find.byType(PageView);

      await tester.fling(pages, const Offset(-200, 0), 1200);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      await tester.fling(
        pages,
        const Offset(-200, 0),
        1200,
        frameInterval: const Duration(milliseconds: 8),
      );
      await tester.pumpAndSettle();

      _expectPage(tester, host, DateTime(2026, 7), 'Jul 2026');
      expect(host.reports, <DateTime>[DateTime(2026, 6), DateTime(2026, 7)]);
    });

    testWidgets('the picker opens and jumps during an animation ($mode)', (
      tester,
    ) async {
      final host = await _pumpHost(
        tester,
        controlled: controlled,
        selectable: true,
      );

      await tester.tap(_nextButton());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      await tester.tap(find.text('May 2026'));
      await tester.pumpAndSettle();
      final dialog = find.byType(DatePickerDialog);
      expect(dialog, findsOneWidget);
      await tester.tap(
        find.descendant(of: dialog, matching: find.byTooltip('Next month')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: dialog, matching: find.text('20')));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      final picked = host.selections.single;
      _expectPage(
        tester,
        host,
        DateTime(picked.year, picked.month),
        picked.month == 6 ? 'Jun 2026' : 'Jul 2026',
      );
      expect(host.reports.last, DateTime(picked.year, picked.month));
      expect(host.reports.toSet(), hasLength(host.reports.length));
    });
  }
}

Finder _nextButton() => find.widgetWithIcon(IconButton, Icons.chevron_right);

Future<_HostState> _pumpHost(
  WidgetTester tester, {
  required bool controlled,
  bool selectable = false,
  Axis axis = Axis.horizontal,
  DateTime? lastDate,
  double Function(DateTime date)? heightFor,
}) async {
  await tester.pumpWidget(
    _Host(
      controlled: controlled,
      selectable: selectable,
      axis: axis,
      lastDate: lastDate,
      heightFor: heightFor,
    ),
  );
  await tester.pumpAndSettle();
  return tester.state<_HostState>(find.byType(_Host));
}

/// Starts the next-page animation and holds it before the halfway point.
Future<TestGesture> _grabNextAnimation(WidgetTester tester) async {
  await tester.tap(_nextButton());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 40));
  return tester.startGesture(tester.getCenter(find.byType(PageView)));
}

void _expectPage(
  WidgetTester tester,
  _HostState host,
  DateTime month,
  String label,
) {
  expect(tester.takeException(), isNull);
  expect(find.text(label), findsOneWidget);
  expect(
    find
        .byKey(ValueKey<DateTime>(DateTime(month.year, month.month, 13)))
        .hitTestable(),
    findsOneWidget,
  );
  if (host.widget.controlled && host.reports.isNotEmpty) {
    expect(
      DateTime(host.focusedDate.year, host.focusedDate.month),
      month,
      reason: 'the parent must know the visible page',
    );
  }
}

class _Host extends StatefulWidget {
  const _Host({
    required this.controlled,
    required this.selectable,
    required this.axis,
    required this.lastDate,
    required this.heightFor,
  });

  /// Whether the parent stores reported pages in `focusedDate`.
  final bool controlled;

  /// Whether dates are buttons, which compete with drags in the gesture arena.
  final bool selectable;
  final Axis axis;
  final DateTime? lastDate;
  final double Function(DateTime date)? heightFor;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  final List<DateTime> reports = <DateTime>[];
  final List<DateTime> selections = <DateTime>[];
  DateTime focusedDate = DateTime(2026, 5, 13);
  double width = 400;
  double height = 500;
  double viewportFraction = 1;

  void update(VoidCallback change) => setState(change);

  /// Page index of [month] within the default range of 100 years.
  int pageOf(DateTime month) {
    final now = DateTime.now();
    return (month.year - now.year + 100) * 12 + month.month - now.month;
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          height: height,
          child: CalendarCarousel<Object>(
            locale: const Locale('en', 'US'),
            focusedDate: focusedDate,
            lastDate: widget.lastDate,
            header: const CalendarHeaderConfig(enableDatePicker: true),
            paging: CalendarPagingConfig(
              axis: widget.axis,
              viewportFraction: viewportFraction,
            ),
            onDateSelected: widget.selectable
                ? (date, _) => selections.add(date)
                : null,
            onPageChanged: (date) => setState(() {
              reports.add(date);
              if (widget.controlled) focusedDate = date;
              height = widget.heightFor?.call(date) ?? height;
            }),
          ),
        ),
      ),
    ),
  );
}
