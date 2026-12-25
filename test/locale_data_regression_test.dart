import 'package:flutter_calendar_carousel/flutter_calendar_carousel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

// intl keeps its locale tables in global state. This file stays separate so
// that Flutter's delegates always register their smaller table first.
void main() {
  Future<void> pumpLocale(WidgetTester tester, Locale locale) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(
          body: SizedBox(
            width: 360,
            height: 420,
            child: CalendarCarousel<String>(
              key: ValueKey<Locale>(locale),
              locale: locale,
              focusedDate: DateTime(2026, 8, 12),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('locales missing from Flutter keep their intl data', (
    tester,
  ) async {
    await pumpLocale(tester, const Locale('mt'));
    expect(find.text('Aug 2026'), findsNothing);
    expect(find.textContaining('Aww'), findsOneWidget);

    await pumpLocale(tester, const Locale('ar', 'DZ'));
    expect(find.text('أوت 2026'), findsOneWidget);

    // Malaysia starts the week on Monday, unlike the generic English data.
    await pumpLocale(tester, const Locale('en', 'MY'));
    expect(
      tester.getCenter(find.text('Mon')).dx,
      lessThan(tester.getCenter(find.text('Sun')).dx),
    );
  });

  testWidgets('a calendar does not change the date formats of its app', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const SizedBox(),
      ),
    );
    // No other test may use this locale, because intl's tables are global.
    String format() => DateFormat.yMd('fr_CH').format(DateTime(2026, 8, 12));
    final before = format();
    await pumpLocale(tester, const Locale('fr', 'CH'));
    expect(format(), before);
  });

  testWidgets('a region without data falls back to its language', (
    tester,
  ) async {
    await pumpLocale(tester, const Locale('mt', 'ZZ'));
    expect(find.textContaining('Aww'), findsOneWidget);
    await pumpLocale(tester, const Locale('xx'));
    expect(find.text('Aug 2026'), findsOneWidget);
  });

  testWidgets('Traditional Chinese is used for script and Macau locales', (
    tester,
  ) async {
    for (final locale in const <Locale>[
      Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
      Locale.fromSubtags(
        languageCode: 'zh',
        scriptCode: 'Hant',
        countryCode: 'CN',
      ),
      Locale('zh', 'TW'),
      Locale('zh', 'HK'),
      Locale('zh', 'MO'),
      Locale.fromSubtags(
        languageCode: 'zh',
        scriptCode: 'Hant',
        countryCode: 'MO',
      ),
    ]) {
      await pumpLocale(tester, locale);
      expect(find.text('週三'), findsOneWidget, reason: '$locale');
    }
    for (final locale in const <Locale>[
      Locale('zh'),
      Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
      Locale.fromSubtags(
        languageCode: 'zh',
        scriptCode: 'Hans',
        countryCode: 'MO',
      ),
      Locale.fromSubtags(
        languageCode: 'zh',
        scriptCode: 'Hans',
        countryCode: 'TW',
      ),
    ]) {
      await pumpLocale(tester, locale);
      expect(find.text('周三'), findsOneWidget, reason: '$locale');
    }
  });

  testWidgets('uppercase weekday labels follow the calendar locale', (
    tester,
  ) async {
    for (final (language, label) in const <(String, String)>[
      ('tr', 'PAZARTESİ'),
      ('az', 'BAZAR ERTƏSİ'),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CalendarCarousel<String>(
              locale: Locale(language),
              weekdays: const CalendarWeekdayConfig(
                format: CalendarWeekdayFormat.full,
                uppercase: true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text(label), findsOneWidget);
    }
  });
}
