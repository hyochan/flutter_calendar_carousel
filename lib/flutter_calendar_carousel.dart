/// A lazy, accessible Flutter calendar with consistent month and week paging.
library;

import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_calendar_carousel/src/calendar_config.dart';
import 'package:flutter_calendar_carousel/src/calendar_date_utils.dart';
import 'package:flutter_calendar_carousel/src/calendar_header.dart';
import 'package:flutter_calendar_carousel/src/calendar_pager.dart';
import 'package:flutter_calendar_carousel/src/calendar_theme.dart';
import 'package:flutter_calendar_carousel/src/calendar_view.dart';
import 'package:flutter_calendar_carousel/src/weekday_row.dart';
import 'package:intl/date_symbol_data_custom.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/date_symbols.dart';
import 'package:intl/date_time_patterns.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

export 'package:flutter_calendar_carousel/src/calendar_config.dart';
export 'package:flutter_calendar_carousel/src/calendar_theme.dart';
export 'package:flutter_calendar_carousel/src/calendar_view.dart';

/// Resolves events for a civil year/month/day carrier.
///
/// The value uses local midnight when it exists. If a timezone transition
/// skips midnight, it uses Dart's first representable local time for that
/// date. If the complete civil day is unrepresentable, it uses UTC midnight.
///
/// Keep implementations synchronous, pure, and inexpensive. Non-empty results
/// are copied into the immutable snapshot shared by builders and selection.
typedef EventsForDate<T> = List<T> Function(DateTime date);

/// Reports a selected civil date and the exact events rendered for that cell.
typedef OnDateSelected<T> = void Function(DateTime date, List<T> events);

const double _minimumDayHitExtent = 24;
const double _weekdayChromeExtent = 24;
const double _defaultWeekdayInsetExtent = 4;
const double _minimumHeaderChromeExtent = 64;
const double _minimumMarkerContrast = 3;

/// How long a parent may take to store a page report in focusedDate.
const _reportConfirmationTime = Duration(seconds: 2);

/// How often a page that the parent asked for is reported again while its
/// earlier report could still come back.
const _maximumRepeatedCommands = 8;

/// A lazy, accessible month or week calendar for any application event type.
///
/// Place the calendar in a finite-height parent such as a [SizedBox].
class CalendarCarousel<T> extends StatefulWidget {
  /// Creates a calendar whose [view] defaults to [CalendarView.month].
  const CalendarCarousel({
    super.key,
    this.view = CalendarView.month,
    this.selectedDate,
    this.focusedDate,
    this.onDateSelected,
    this.onDateLongPressed,
    this.onPageChanged,
    this.eventsForDate,
    this.isDateEnabled,
    this.firstDate,
    this.lastDate,
    this.locale,
    this.firstDayOfWeek,
    this.dayBuilder,
    this.markerBuilder,
    this.dayStyleResolver,
    this.header = const CalendarHeaderConfig(),
    this.weekdays = const CalendarWeekdayConfig(),
    this.layout = const CalendarLayoutConfig(),
    this.paging = const CalendarPagingConfig(),
    this.theme = const CalendarCarouselThemeData(),
  });

  /// Creates a month calendar with the same options as [CalendarCarousel].
  const CalendarCarousel.month({
    Key? key,
    DateTime? selectedDate,
    DateTime? focusedDate,
    OnDateSelected<T>? onDateSelected,
    ValueChanged<DateTime>? onDateLongPressed,
    ValueChanged<DateTime>? onPageChanged,
    EventsForDate<T>? eventsForDate,
    bool Function(DateTime date)? isDateEnabled,
    DateTime? firstDate,
    DateTime? lastDate,
    Locale? locale,
    CalendarWeekday? firstDayOfWeek,
    CalendarDayBuilder<T>? dayBuilder,
    CalendarMarkerBuilder<T>? markerBuilder,
    CalendarDayStyleResolver<T>? dayStyleResolver,
    CalendarHeaderConfig header = const CalendarHeaderConfig(),
    CalendarWeekdayConfig weekdays = const CalendarWeekdayConfig(),
    CalendarLayoutConfig layout = const CalendarLayoutConfig(),
    CalendarPagingConfig paging = const CalendarPagingConfig(),
    CalendarCarouselThemeData theme = const CalendarCarouselThemeData(),
  }) : this(
         key: key,
         view: CalendarView.month,
         selectedDate: selectedDate,
         focusedDate: focusedDate,
         onDateSelected: onDateSelected,
         onDateLongPressed: onDateLongPressed,
         onPageChanged: onPageChanged,
         eventsForDate: eventsForDate,
         isDateEnabled: isDateEnabled,
         firstDate: firstDate,
         lastDate: lastDate,
         locale: locale,
         firstDayOfWeek: firstDayOfWeek,
         dayBuilder: dayBuilder,
         markerBuilder: markerBuilder,
         dayStyleResolver: dayStyleResolver,
         header: header,
         weekdays: weekdays,
         layout: layout,
         paging: paging,
         theme: theme,
       );

  /// Creates a seven-day week calendar with the same options as
  /// [CalendarCarousel].
  const CalendarCarousel.week({
    Key? key,
    DateTime? selectedDate,
    DateTime? focusedDate,
    OnDateSelected<T>? onDateSelected,
    ValueChanged<DateTime>? onDateLongPressed,
    ValueChanged<DateTime>? onPageChanged,
    EventsForDate<T>? eventsForDate,
    bool Function(DateTime date)? isDateEnabled,
    DateTime? firstDate,
    DateTime? lastDate,
    Locale? locale,
    CalendarWeekday? firstDayOfWeek,
    CalendarDayBuilder<T>? dayBuilder,
    CalendarMarkerBuilder<T>? markerBuilder,
    CalendarDayStyleResolver<T>? dayStyleResolver,
    CalendarHeaderConfig header = const CalendarHeaderConfig(),
    CalendarWeekdayConfig weekdays = const CalendarWeekdayConfig(),
    CalendarLayoutConfig layout = const CalendarLayoutConfig(),
    CalendarPagingConfig paging = const CalendarPagingConfig(),
    CalendarCarouselThemeData theme = const CalendarCarouselThemeData(),
  }) : this(
         key: key,
         view: CalendarView.week,
         selectedDate: selectedDate,
         focusedDate: focusedDate,
         onDateSelected: onDateSelected,
         onDateLongPressed: onDateLongPressed,
         onPageChanged: onPageChanged,
         eventsForDate: eventsForDate,
         isDateEnabled: isDateEnabled,
         firstDate: firstDate,
         lastDate: lastDate,
         locale: locale,
         firstDayOfWeek: firstDayOfWeek,
         dayBuilder: dayBuilder,
         markerBuilder: markerBuilder,
         dayStyleResolver: dayStyleResolver,
         header: header,
         weekdays: weekdays,
         layout: layout,
         paging: paging,
         theme: theme,
       );

  /// Page layout rendered by the calendar.
  final CalendarView view;

  /// Controlled selected date, or `null` when no date is selected.
  ///
  /// Update this value from [onDateSelected] to change the visible selection.
  final DateTime? selectedDate;

  /// Date whose month or week should be visible.
  ///
  /// A changed value navigates to its page and is clamped to the date range.
  /// Store the date from [onPageChanged] here, so that setting an earlier date
  /// again is a change.
  final DateTime? focusedDate;

  /// Called for an enabled date with its rendered immutable event snapshot.
  final OnDateSelected<T>? onDateSelected;

  /// Called when an enabled date is long-pressed.
  final ValueChanged<DateTime>? onDateLongPressed;

  /// Reports the first date of each reached or requested month or week page.
  final ValueChanged<DateTime>? onPageChanged;

  /// Resolves events for visible dates.
  final EventsForDate<T>? eventsForDate;

  /// Additional predicate for dates inside [firstDate] and [lastDate].
  final bool Function(DateTime date)? isDateEnabled;

  /// Earliest enabled civil date; defaults to today minus 100 years.
  final DateTime? firstDate;

  /// Latest enabled civil date; defaults to today plus 100 years.
  final DateTime? lastDate;

  /// Locale for labels, weekdays, semantics, and the date picker.
  ///
  /// When `null`, the nearest ambient [Localizations] locale is used.
  final Locale? locale;

  /// First visible weekday, or `null` to derive it from [locale].
  final CalendarWeekday? firstDayOfWeek;

  /// Builds content for each rendered date, or returns `null` for the default.
  ///
  /// Use the colors of [CalendarDayDetails.style] for content drawn on the
  /// day's own fill, such as the fill of the selected date.
  final CalendarDayBuilder<T>? dayBuilder;

  /// Builds the marker layer for an event date.
  ///
  /// Returning `null` intentionally hides that date's marker.
  final CalendarMarkerBuilder<T>? markerBuilder;

  /// Adds a date-specific style before today, disabled, and selected styles.
  final CalendarDayStyleResolver<T>? dayStyleResolver;

  /// Header visibility, navigation, picker, and custom-builder configuration.
  final CalendarHeaderConfig header;

  /// Weekday-label visibility, formatting, and builder configuration.
  final CalendarWeekdayConfig weekdays;

  /// Month-grid and day-cell layout configuration.
  final CalendarLayoutConfig layout;

  /// Page gesture, axis, physics, and viewport configuration.
  final CalendarPagingConfig paging;

  /// Calendar visuals merged with the ambient Material theme.
  final CalendarCarouselThemeData theme;

  @override
  State<CalendarCarousel<T>> createState() => _CalendarState<T>();
}

class _CalendarState<T> extends State<CalendarCarousel<T>> {
  late PageController _controller;
  late CalendarPager _pager;
  late DateTime _targetDate;
  late DateTime _minimumDate;
  late DateTime _maximumDate;
  late DateFormat _localeDate;
  late DateFormat _semanticDate;
  late Locale _effectiveLocale;
  late int _firstDayOfWeek;
  int _page = 0;
  int? _requestedPage;
  int _navigationRequest = 0;
  bool _pickerInProgress = false;
  int? _pendingPage;
  // Whether a finger holds the page, which can still return to the old one.
  bool _isDragging = false;
  // Extent of the page view along the paging axis at its last layout.
  double? _pageViewExtent;
  // Anchor the parent currently knows: the initial page or the last report.
  late DateTime _reportedAnchor;
  // Date on the current page that the parent chose itself.
  DateTime? _chosenDate;
  // Whether focusedDate only repeats a report, so that the parent chose nothing.
  bool _isFocusReport = false;
  // Date given to onDateSelected. Setting it as focusedDate is a command.
  DateTime? _tappedDate;
  // Reports that have not come back as focusedDate yet, oldest first. The
  // commands count how often the parent, not the user, asked for the page.
  final List<({DateTime date, Duration sentAt, int commands})>
  _unconfirmedReports = <({DateTime date, Duration sentAt, int commands})>[];
  bool _initialized = false;
  // Kept for the lifetime of the state so that a rebuild after midnight does
  // not shift the default range and reset the visible page.
  final DateTime _defaultRangeCenter = DateTime.now();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = widget.locale ?? Localizations.localeOf(context);
    if (!_initialized) {
      // The first weekday depends on the ambient locale, which initState cannot
      // read.
      _initialized = true;
      _setLocale(locale);
      _setBounds();
      _configurePager(
        widget.focusedDate ?? widget.selectedDate ?? DateTime.now(),
      );
      _reportedAnchor = _targetDate;
      _chosenDate = widget.focusedDate;
      _controller = _createPageController();
    } else if (locale != _effectiveLocale) {
      _updateLocale(locale);
    }
  }

  @override
  void didUpdateWidget(CalendarCarousel<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldPager = _pager;
    final hadPendingRequest = _requestedPage != null;
    final hadActiveScroll =
        _controller.hasClients &&
        _controller.position.isScrollingNotifier.value;
    final oldPage = _requestedPage ?? (_isDragging ? _page : _destinationPage);
    final oldAnchor = _targetDate;
    final oldFirstDayOfWeek = _firstDayOfWeek;
    final oldMinimumDate = _minimumDate;
    final oldMaximumDate = _maximumDate;

    final locale = widget.locale ?? Localizations.localeOf(context);
    if (locale != _effectiveLocale) {
      _setLocale(locale);
    } else {
      _firstDayOfWeek = _resolveFirstDayOfWeek();
    }
    _setBounds();

    final structureChanged =
        oldWidget.view != widget.view ||
        oldFirstDayOfWeek != _firstDayOfWeek ||
        oldMinimumDate != _minimumDate ||
        oldMaximumDate != _maximumDate;
    final axisChanged = oldWidget.paging.axis != widget.paging.axis;
    final viewportChanged =
        oldWidget.paging.viewportFraction != widget.paging.viewportFraction;
    final focusChanged = !_sameNullableDate(
      oldWidget.focusedDate,
      widget.focusedDate,
    );
    _forgetOldReports();
    // A tapped date is a choice, even if a report already set the same date.
    final focusTapped =
        _tappedDate != null &&
        _sameNullableDate(_tappedDate, widget.focusedDate);
    if (focusChanged || focusTapped) {
      _isFocusReport =
          !focusTapped &&
          _unconfirmedReports.any(
            (report) => _sameNullableDate(report.date, widget.focusedDate),
          );
      if (!_isFocusReport) _chosenDate = widget.focusedDate;
      _tappedDate = null;
    }
    if (!structureChanged &&
        !axisChanged &&
        !viewportChanged &&
        (!focusChanged || widget.focusedDate == null)) {
      return;
    }

    // A parent that stores reports asynchronously can return an older one after
    // the calendar sent the next. Follow it, but do not report it again, or both
    // sides chase each other forever. A page that the parent asked for itself
    // can be asked for again, but only so often for the same reason.
    final returnedReport =
        focusChanged && !structureChanged && widget.focusedDate != null
        ? _indexOfReportOnPage(_pager.pageFor(widget.focusedDate!))
        : -1;
    final commands = returnedReport < 0
        ? 0
        : _unconfirmedReports[returnedReport].commands;
    final returnsReport =
        returnedReport >= 0 &&
        !focusTapped &&
        (commands == 0 || commands >= _maximumRepeatedCommands);

    // A parent that stores onPageChanged in focusedDate confirms a page the
    // calendar already shows or is animating to. Leave that movement alone.
    if (!structureChanged &&
        !axisChanged &&
        !viewportChanged &&
        widget.focusedDate != null &&
        _isFocusConfirmation(widget.focusedDate!)) {
      return;
    }

    final requestedTarget = focusChanged && widget.focusedDate != null
        ? widget.focusedDate!
        : _dateToKeep(oldPager, oldPage);

    _configurePager(requestedTarget);
    // A month can hold the chosen date although the week before it did not. The
    // reverse says nothing, because the calendar picked that week itself.
    if (structureChanged && widget.view == CalendarView.month) {
      _chosenDate ??= _focusChosenOnPage(_page);
    }
    if (structureChanged ||
        axisChanged ||
        viewportChanged ||
        (focusChanged &&
            widget.focusedDate != null &&
            (hadPendingRequest || hadActiveScroll)) ||
        !isSameDate(oldAnchor, _targetDate)) {
      _replaceController();
      if (returnsReport) {
        _reportedAnchor = _targetDate;
      } else {
        _reportPage(_targetDate, commands: focusChanged ? commands + 1 : 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _updateLocale(Locale locale) {
    final oldPager = _pager;
    final oldPage = _requestedPage ?? (_isDragging ? _page : _destinationPage);
    final oldFirstDayOfWeek = _firstDayOfWeek;
    _setLocale(locale);
    if (oldFirstDayOfWeek == _firstDayOfWeek) return;

    _configurePager(_dateToKeep(oldPager, oldPage));
    _replaceController();
    _reportPage(_targetDate);
  }

  void _setLocale(Locale locale) {
    _effectiveLocale = locale;
    initializeDateFormatting(locale.toString());
    final localeName = _resolveDateLocale(locale);
    _localeDate = DateFormat.yMMM(localeName);
    _semanticDate = DateFormat.yMMMMd(localeName);
    _firstDayOfWeek = _resolveFirstDayOfWeek();
  }

  String _resolveDateLocale(Locale locale) {
    final language = locale.languageCode;
    final country = locale.countryCode;
    final script = locale.scriptCode;
    final candidates = <String>[
      locale.toString(),
      // intl names Traditional Chinese by region only, so a region must not
      // override an explicit script.
      if (country != null && !(language == 'zh' && script != null))
        '${language}_$country',
      if (script != null) '${language}_$script',
      if (language == 'zh' && script != 'Hans')
        if (country == 'HK' || country == 'MO')
          'zh_HK'
        else if (script == 'Hant')
          'zh_TW',
      language,
      'en_US',
    ];
    return candidates.map(_dateLocaleFor).nonNulls.first;
  }

  /// The name under which intl has date data for [localeName], if any.
  ///
  /// Flutter's localization delegates register a smaller table, after which
  /// [initializeDateFormatting] no longer adds the locales that it lacks. Those
  /// are added under a private name, because intl's table is global and the
  /// host app's own date formats must not change when a calendar is mounted.
  String? _dateLocaleFor(String localeName) {
    if (DateFormat.localeExists(localeName)) return localeName;
    final privateName = 'flutter_calendar_carousel_$localeName';
    if (DateFormat.localeExists(privateName)) return privateName;
    final symbols = dateTimeSymbolMap()[localeName];
    final patterns = dateTimePatternMap()[localeName];
    if (symbols == null || patterns == null || symbols.NAME != localeName) {
      return null;
    }
    initializeDateFormattingCustom(
      locale: privateName,
      symbols: DateSymbols.deserializeFromMap(<String, dynamic>{
        ...symbols.serializeToMap(),
        'NAME': privateName,
      }),
      patterns: patterns,
    );
    return privateName;
  }

  int _resolveFirstDayOfWeek() =>
      widget.firstDayOfWeek?.sundayBasedIndex ??
      (_localeDate.dateSymbols.FIRSTDAYOFWEEK + 1) % DateTime.daysPerWeek;

  void _setBounds() {
    final today = _defaultRangeCenter;
    _minimumDate = dateOnly(
      widget.firstDate ?? DateTime(today.year - 100, today.month, today.day),
    );
    _maximumDate = dateOnly(
      widget.lastDate ?? DateTime(today.year + 100, today.month, today.day),
    );
    if (_minimumDate.isAfter(_maximumDate)) {
      throw ArgumentError.value(
        widget.firstDate,
        'firstDate',
        'must be on or before lastDate',
      );
    }
  }

  void _configurePager(DateTime target) {
    _pager = CalendarPager(
      view: widget.view,
      minimumDate: _minimumDate,
      maximumDate: _maximumDate,
      firstDayOfWeek: _firstDayOfWeek,
    );
    _page = _pager.pageFor(target);
    _targetDate = _pager.anchorForPage(_page);
  }

  PageController _createPageController() => PageController(
    initialPage: _page,
    // The state owns the page. A page restored from PageStorage would differ
    // from the header, and could belong to another scrollable.
    keepPage: false,
    viewportFraction: widget.paging.viewportFraction,
  );

  void _replaceController() {
    final oldController = _controller;
    _navigationRequest++;
    _requestedPage = null;
    _pendingPage = null;
    _controller = _createPageController();
    oldController.dispose();
  }

  bool _isFocusConfirmation(DateTime focusedDate) {
    final page = _pager.pageFor(focusedDate);
    final index = _indexOfReportOnPage(page);
    if (index >= 0) _unconfirmedReports.removeRange(0, index + 1);
    return page == _requestedPage ||
        (index >= 0 && _requestedPage == null && page == _page);
  }

  /// Compares pages because a parent can store another date of the same page.
  int _indexOfReportOnPage(int page) => _unconfirmedReports.indexWhere(
    (report) =>
        _pager.pageFor(report.date) == page &&
        // A report from before a view or first weekday change can lie on this
        // page without being a report of it.
        (isSameDate(report.date, _pager.anchorForPage(page)) ||
            _sameNullableDate(report.date, widget.focusedDate)),
  );

  /// Forgets reports that the parent evidently does not store.
  ///
  /// Setting focusedDate to one of those pages is a new command.
  void _forgetOldReports() {
    final now = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    _unconfirmedReports.removeWhere(
      (report) => now - report.sentAt > _reportConfirmationTime,
    );
  }

  bool _sameNullableDate(DateTime? first, DateTime? second) {
    if (first == null || second == null) return first == second;
    return isSameDate(first, second);
  }

  bool _isDateOnPage(DateTime date, CalendarPager pager, int page) {
    final normalizedDate = dateOnly(date);
    if (normalizedDate.isBefore(pager.minimumDate) ||
        normalizedDate.isAfter(pager.maximumDate)) {
      return false;
    }
    final anchor = pager.anchorForPage(page);
    if (pager.view == CalendarView.month) {
      return isSameMonth(normalizedDate, anchor);
    }
    final distance = calendarDaysBetween(anchor, normalizedDate);
    return distance >= 0 && distance < DateTime.daysPerWeek;
  }

  /// The focused date if it is on [page] and the parent chose it.
  DateTime? _focusChosenOnPage(int page) {
    final focusedDate = widget.focusedDate;
    return focusedDate != null &&
            !_isFocusReport &&
            _isDateOnPage(focusedDate, _pager, page)
        ? focusedDate
        : null;
  }

  /// A date that keeps [page] visible after the layout changes.
  DateTime _dateToKeep(CalendarPager pager, int page) {
    final chosenDate = _chosenDate;
    if (chosenDate != null &&
        pager.pageFor(chosenDate) == page &&
        // A date beyond the range shows once the range grows, unless the parent
        // has replaced it with the page that was shown instead.
        (!_isFocusReport || _isDateOnPage(chosenDate, pager, page))) {
      return chosenDate;
    }
    final selectedDate = widget.selectedDate;
    if (selectedDate != null && _isDateOnPage(selectedDate, pager, page)) {
      return selectedDate;
    }
    // The fourth day of a month is always in a week labeled with that month.
    return addCalendarDays(pager.anchorForPage(page), 3);
  }

  @override
  Widget build(BuildContext context) {
    final resolvedTheme = widget.theme.resolve(context);
    final labelDate = widget.view == CalendarView.week
        ? addCalendarDays(_targetDate, 3)
        : _targetDate;
    final headerDetails = CalendarHeaderDetails(
      pageAnchor: _targetDate,
      label: _localeDate.format(labelDate),
      view: widget.view,
      style: resolvedTheme.header,
      onPrevious: _canMoveByPage(-1) ? () => _moveByPage(-1) : null,
      onNext: _canMoveByPage(1) ? () => _moveByPage(1) : null,
      onTitlePressed: widget.header.enableDatePicker
          ? _selectDateFromPicker
          : null,
    );

    final header = CalendarHeader(
      config: widget.header,
      details: headerDetails,
    );
    final weekdayRow = WeekdayRow(
      firstDayOfWeek: _firstDayOfWeek,
      localeDate: _localeDate,
      languageCode: _effectiveLocale.languageCode,
      config: widget.weekdays,
      style: resolvedTheme.weekday,
      widthFactor: widget.paging.axis == Axis.horizontal
          ? widget.paging.viewportFraction
          : 1,
    );
    final pages = NotificationListener<ScrollNotification>(
      onNotification: _handleScrollNotification,
      child: LayoutBuilder(
        builder: (context, constraints) {
          _handlePageViewExtent(
            widget.paging.axis == Axis.horizontal
                ? constraints.maxWidth
                : constraints.maxHeight,
          );
          return PageView.custom(
            key: ValueKey<PageController>(_controller),
            physics: widget.paging.enabled
                ? widget.paging.physics
                : const NeverScrollableScrollPhysics(),
            scrollDirection: widget.paging.axis,
            onPageChanged: _handlePageChanged,
            controller: _controller,
            childrenDelegate: _PageChildDelegate(
              // Keep keyboard focus from alternating between a page and its
              // visible neighbor.
              (context, index) => ExcludeFocus(
                excluding: index != _page,
                child: widget.view == CalendarView.week
                    ? _buildWeekPage(index, resolvedTheme)
                    : _buildMonthPage(index, resolvedTheme),
              ),
              childCount: _pager.pageCount,
            ),
            pageSnapping: true,
          );
        },
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedHeight) {
          return Column(
            children: <Widget>[
              header,
              weekdayRow,
              Expanded(child: pages),
            ],
          );
        }

        final maximumHeight = math.max(0.0, constraints.maxHeight);
        final possibleRows = widget.view == CalendarView.week ? 1 : 6;
        final pageHeightFraction = widget.paging.axis == Axis.vertical
            ? widget.paging.viewportFraction
            : 1.0;
        final minimumPageViewportHeight = math.min(
          maximumHeight,
          possibleRows * _minimumDayHitExtent / pageHeightFraction,
        );
        var chromeBudget = maximumHeight - minimumPageViewportHeight;
        final showWeekdays =
            widget.weekdays.visible && chromeBudget >= _weekdayChromeExtent;
        if (showWeekdays) chromeBudget -= _weekdayChromeExtent;
        final showHeader =
            widget.header.visible && chromeBudget >= _minimumHeaderChromeExtent;
        var weekdayExtent = _weekdayChromeExtent;
        if (showWeekdays) {
          // Custom insets may use only the space that the page rows and the
          // header leave over. A custom header's height is unknown here, so it
          // keeps all of that space.
          final direction = Directionality.of(context);
          final headerExtent = !showHeader
              ? 0.0
              : widget.header.builder != null
              ? chromeBudget
              : kMinInteractiveDimension +
                    widget.header.margin.resolve(direction).vertical;
          final insetExtent =
              widget.weekdays.margin.resolve(direction).vertical +
              widget.weekdays.padding.resolve(direction).vertical;
          final extraExtent = math.min(
            math.max(0.0, chromeBudget - headerExtent),
            math.max(0.0, insetExtent - _defaultWeekdayInsetExtent),
          );
          weekdayExtent += extraExtent;
          chromeBudget -= extraExtent;
        }

        return Column(
          children: <Widget>[
            if (showHeader)
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: chromeBudget),
                child: ClipRect(child: header),
              ),
            if (showWeekdays)
              SizedBox(
                height: weekdayExtent,
                child: ClipRect(child: weekdayRow),
              ),
            Expanded(child: pages),
          ],
        );
      },
    );
  }

  Widget _buildMonthPage(int page, CalendarCarouselThemeData theme) {
    final month = _pager.anchorForPage(page);
    final layout = CalendarMonthLayout(
      month: month,
      firstDayOfWeek: _firstDayOfWeek,
      forceSixWeeks: widget.layout.fixedSixWeeks,
    );
    return _buildDayGrid(
      itemCount: layout.itemCount,
      pageAnchor: month,
      dateAt: layout.dateAt,
      theme: theme,
    );
  }

  Widget _buildWeekPage(int page, CalendarCarouselThemeData theme) {
    final anchor = _pager.anchorForPage(page);
    final dates = _pager.datesForWeekPage(page);
    return _buildDayGrid(
      itemCount: dates.length,
      pageAnchor: anchor,
      dateAt: (index) => dates[index],
      theme: theme,
    );
  }

  Widget _buildDayGrid({
    required int itemCount,
    required DateTime pageAnchor,
    required DateTime Function(int index) dateAt,
    required CalendarCarouselThemeData theme,
  }) {
    final today = dateOnly(DateTime.now());
    return LayoutBuilder(
      builder: (context, constraints) {
        final rowCount = (itemCount / DateTime.daysPerWeek).ceil();
        final fitAspectRatio =
            constraints.hasBoundedWidth &&
                constraints.hasBoundedHeight &&
                constraints.maxHeight > 0
            ? (constraints.maxWidth / DateTime.daysPerWeek) /
                  (constraints.maxHeight / rowCount)
            : widget.layout.dayAspectRatio;
        final dayAspectRatio = math.max(
          widget.layout.dayAspectRatio,
          fitAspectRatio,
        );
        return GridView.builder(
          // Never attach to the route's scroll controller.
          primary: false,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: DateTime.daysPerWeek,
            childAspectRatio: dayAspectRatio,
          ),
          itemCount: itemCount,
          itemBuilder: (context, index) {
            final date = dateAt(index);
            final monthPosition = widget.view == CalendarView.week
                ? CalendarMonthPosition.current
                : _monthPosition(date, pageAnchor);
            if (widget.view == CalendarView.month &&
                (!widget.layout.showOutsideDays ||
                    widget.paging.viewportFraction < 1) &&
                monthPosition != CalendarMonthPosition.current) {
              return SizedBox.shrink(key: ValueKey<DateTime>(date));
            }

            final events = _eventsForDate(date);
            final isEnabled = _isEnabled(date);
            final isSelected =
                widget.selectedDate != null &&
                isSameDate(date, widget.selectedDate!);
            final isToday = isSameDate(date, today);
            final isWeekend = _localeDate.dateSymbols.WEEKENDRANGE.contains(
              cldrWeekday(date),
            );
            var preStateStyle = theme.day;
            if (isWeekend) preStateStyle = preStateStyle.merge(theme.weekend);
            if (monthPosition != CalendarMonthPosition.current) {
              preStateStyle = preStateStyle.merge(theme.outsideMonth);
            }
            if (events.isNotEmpty) {
              preStateStyle = preStateStyle.merge(theme.withEvents);
            }
            final draft = CalendarDayDetails<T>(
              date: date,
              events: events,
              isEnabled: isEnabled,
              isSelected: isSelected,
              isToday: isToday,
              isWeekend: isWeekend,
              monthPosition: monthPosition,
              pageAnchor: pageAnchor,
              style: preStateStyle,
            );
            final dateStyle = widget.dayStyleResolver?.call(context, draft);
            final style = theme.resolveDayStyle(
              isOutsideMonth: monthPosition != CalendarMonthPosition.current,
              isWeekend: isWeekend,
              hasEvents: events.isNotEmpty,
              isToday: isToday,
              isEnabled: isEnabled,
              isSelected: isSelected,
              dateStyle: dateStyle,
            );
            final details = CalendarDayDetails<T>(
              date: date,
              events: events,
              isEnabled: isEnabled,
              isSelected: isSelected,
              isToday: isToday,
              isWeekend: isWeekend,
              monthPosition: monthPosition,
              pageAnchor: pageAnchor,
              style: style,
            );
            return KeyedSubtree(
              key: ValueKey<DateTime>(date),
              child: _renderDay(context, details, theme.marker),
            );
          },
        );
      },
    );
  }

  CalendarMonthPosition _monthPosition(DateTime date, DateTime pageAnchor) {
    final comparison =
        date.year * 12 + date.month - (pageAnchor.year * 12 + pageAnchor.month);
    if (comparison < 0) return CalendarMonthPosition.previous;
    if (comparison > 0) return CalendarMonthPosition.next;
    return CalendarMonthPosition.current;
  }

  List<T> _eventsForDate(DateTime date) {
    final resolver = widget.eventsForDate;
    if (resolver == null) return const <Never>[];
    final events = resolver(date);
    if (events.isEmpty) return const <Never>[];
    return List<T>.unmodifiable(events);
  }

  bool _isEnabled(DateTime date) {
    final normalized = dateOnly(date);
    return !normalized.isBefore(_minimumDate) &&
        !normalized.isAfter(_maximumDate) &&
        (widget.isDateEnabled?.call(normalized) ?? true);
  }

  Widget _renderDay(
    BuildContext context,
    CalendarDayDetails<T> details,
    CalendarMarkerStyle markerStyle,
  ) {
    final dayContent =
        widget.dayBuilder?.call(context, details) ?? _defaultDay(details);
    final markerBuilder = widget.markerBuilder;
    final Widget? marker;
    if (details.events.isEmpty) {
      marker = null;
    } else if (markerBuilder == null) {
      marker = _defaultMarker(
        context,
        details.events.length,
        markerStyle,
        color: _markerColor(details, markerStyle),
      );
    } else {
      marker = markerBuilder(context, details);
    }
    final hasInteraction =
        widget.onDateSelected != null || widget.onDateLongPressed != null;
    final content = marker == null
        // The day fills its cell, so center custom content that does not.
        ? (hasInteraction ? Center(child: dayContent) : dayContent)
        : Stack(
            fit: StackFit.expand,
            children: <Widget>[
              dayContent,
              IgnorePointer(child: marker),
            ],
          );
    final baseShape = details.style.shape ?? const CircleBorder();
    final visualShape = details.style.border == null
        ? baseShape
        : baseShape.copyWith(side: details.style.border);
    final decoration = ShapeDecoration(
      color: details.style.backgroundColor,
      shape: visualShape,
    );
    final visual = Padding(
      padding: EdgeInsets.all(widget.layout.dayPadding),
      child: hasInteraction
          ? Ink(decoration: decoration, child: content)
          : DecoratedBox(decoration: decoration, child: content),
    );
    final semantics = Semantics(
      label: _semanticDate.format(details.date),
      selected: details.isSelected,
      child: visual,
    );

    if (!hasInteraction) {
      return SizedBox.expand(child: semantics);
    }

    // The default overlay uses the primary color, which is also the default fill
    // of the selected day. An app-wide overlay takes precedence.
    final overlayColor =
        details.isSelected &&
            details.style.backgroundColor?.a == 1 &&
            TextButtonTheme.of(context).style?.overlayColor == null
        ? details.style.textStyle?.color
        : null;
    return SizedBox.expand(
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: Size.zero,
          visualDensity: VisualDensity.compact,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: EdgeInsets.zero,
          shape: visualShape.copyWith(side: BorderSide.none),
          side: BorderSide.none,
          elevation: 0,
          overlayColor: overlayColor,
          backgroundColor: Colors.transparent,
        ),
        onPressed: details.isEnabled && widget.onDateSelected != null
            ? () {
                _tappedDate = details.date;
                widget.onDateSelected!(details.date, details.events);
              }
            : null,
        onLongPress: details.isEnabled && widget.onDateLongPressed != null
            ? () => widget.onDateLongPressed!(details.date)
            : null,
        child: SizedBox.expand(child: semantics),
      ),
    );
  }

  Color? _markerColor(
    CalendarDayDetails<T> details,
    CalendarMarkerStyle markerStyle,
  ) {
    if (details.isSelected) {
      return markerStyle.selectedColor ?? markerStyle.color;
    }
    final color = markerStyle.color;
    final background = details.style.backgroundColor;
    final textColor = details.style.textStyle?.color;
    // Today's fill can be close to the default marker color, for example in
    // color schemes without container roles.
    if (details.isToday &&
        widget.theme.marker.color == null &&
        color != null &&
        textColor != null &&
        background != null &&
        background.a == 1) {
      final contrast = _contrastRatio(color, background);
      if (contrast < _minimumMarkerContrast &&
          _contrastRatio(textColor, background) > contrast) {
        return textColor;
      }
    }
    return color;
  }

  double _contrastRatio(Color foreground, Color background) {
    final a =
        Color.alphaBlend(foreground, background).computeLuminance() + 0.05;
    final b = background.computeLuminance() + 0.05;
    return math.max(a, b) / math.min(a, b);
  }

  Widget _defaultDay(CalendarDayDetails<T> details) => SizedBox.expand(
    child: Align(
      alignment: details.style.alignment ?? Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: ExcludeSemantics(
          child: Text(
            '${details.date.day}',
            style: details.style.textStyle,
            maxLines: 1,
            softWrap: false,
          ),
        ),
      ),
    ),
  );

  Widget _defaultMarker(
    BuildContext context,
    int eventCount,
    CalendarMarkerStyle style, {
    required Color? color,
  }) {
    final visibleCount = math.min(eventCount, style.maxVisible);
    final hiddenCount = eventCount - visibleCount;
    final children = <Widget>[
      for (var index = 0; index < visibleCount; index++)
        Container(
          width: style.size,
          height: style.size,
          margin: EdgeInsets.symmetric(horizontal: style.spacing / 2),
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      if (hiddenCount > 0 && style.showOverflowCount)
        Padding(
          padding: EdgeInsetsDirectional.only(start: style.spacing),
          child: Text(
            '+$hiddenCount',
            maxLines: 1,
            softWrap: false,
            style: TextStyle(color: color, fontSize: 9),
          ),
        ),
    ];
    final semanticLabel =
        style.semanticLabelBuilder?.call(context, eventCount) ??
        (eventCount == 1 ? '1 event' : '$eventCount events');
    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(
        child: children.isEmpty
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: children,
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  /// The page being navigated to, or the settled page when nothing moves.
  int get _destinationPage => _requestedPage ?? _pendingPage ?? _page;

  bool _canMoveByPage(int offset) {
    final target = _destinationPage + offset;
    return target >= 0 && target < _pager.pageCount;
  }

  void _moveByPage(int offset) {
    _moveToPage(_destinationPage + offset, reportRequest: true);
  }

  void _moveToPage(
    int page, {
    bool animate = true,
    bool reportRequest = false,
  }) {
    if (page < 0 || page >= _pager.pageCount || page == _destinationPage) {
      return;
    }
    final controller = _controller;
    final request = ++_navigationRequest;
    _requestedPage = page;
    if (reportRequest) _reportPage(_pager.anchorForPage(page));
    if (!animate) {
      controller.jumpToPage(page);
      // Without an extent, the page view moves without a notification.
      if (_page != page) _applyPageChange(page);
      _requestedPage = null;
      return;
    }
    controller
        .animateToPage(
          page,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        )
        .whenComplete(() {
          if (mounted &&
              request == _navigationRequest &&
              identical(controller, _controller)) {
            // Rebuild because the header buttons depend on the destination.
            setState(() => _requestedPage = null);
          }
        });
  }

  void _handlePageViewExtent(double extent) {
    final previousExtent = _pageViewExtent;
    _pageViewExtent = extent;
    if (previousExtent == null ||
        previousExtent == extent ||
        _requestedPage == null) {
      return;
    }
    // The running animation targets a pixel offset of the old extent, which is
    // a different page now. Finish it on the requested page instead.
    final controller = _controller;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final page = _requestedPage;
      if (mounted &&
          page != null &&
          identical(controller, _controller) &&
          controller.hasClients) {
        controller.jumpToPage(page);
        // Without an extent, the page view moves without a notification.
        if (_page != page) _applyPageChange(page);
      }
    });
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification is ScrollUpdateNotification && notification.depth == 0) {
      _isDragging = notification.dragDetails != null;
    }
    // When scroll ends and we have a pending page change, apply it.
    // This defers the state update until after the scroll gesture completes,
    // preventing the calendar from snapping unexpectedly.
    // See: https://github.com/hyochan/flutter_calendar_carousel/issues/387
    // Ignore scrollables inside custom day content.
    if (notification is ScrollEndNotification && notification.depth == 0) {
      if (SchedulerBinding.instance.schedulerPhase ==
          SchedulerPhase.persistentCallbacks) {
        // Layout ended the scroll, for example because paging was disabled, and
        // it is too late to rebuild in this frame.
        final controller = _controller;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && identical(controller, _controller)) _finishScroll();
        });
      } else {
        _finishScroll();
      }
    }
    return false; // Don't consume the notification
  }

  void _finishScroll() {
    if (_pendingPage != null) {
      _applyPageChange(_pendingPage!);
    } else if (_requestedPage == null) {
      // A drag can take over a button's animation and return to the page the
      // calendar never left. Correct the page reported by the button.
      _reportPage(_targetDate);
    }
  }

  void _handlePageChanged(int page) {
    // A page view without an extent reports a meaningless page.
    if (_pageViewExtent == 0) return;
    if (page == _page) {
      // The scroll returned to the settled page, so nothing is left to apply.
      if (_pendingPage != null) setState(() => _pendingPage = null);
      return;
    }

    // Check if a user-initiated scroll is in progress by examining the
    // controller's scroll position. When scrolling, defer the state update
    // to avoid interfering with the scroll gesture.
    // See: https://github.com/hyochan/flutter_calendar_carousel/issues/387
    final isUserScrolling =
        _controller.hasClients &&
        _controller.position.isScrollingNotifier.value;
    if (isUserScrolling) {
      _pendingPage = page;
      return;
    }

    _applyPageChange(page);
  }

  void _applyPageChange(int page) {
    _pendingPage = null;
    _chosenDate = _focusChosenOnPage(page);
    final anchor = _pager.anchorForPage(page);
    setState(() {
      _page = page;
      _targetDate = anchor;
    });
    _reportPage(anchor);
  }

  /// Reports [anchor] unless the parent already knows it.
  void _reportPage(DateTime anchor, {int commands = 0}) {
    if (isSameDate(anchor, _reportedAnchor)) return;
    _reportedAnchor = anchor;
    if (widget.onPageChanged == null) return;
    final date = dateOnly(anchor);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _forgetOldReports();
      _unconfirmedReports.add((
        date: date,
        sentAt: SchedulerBinding.instance.currentSystemFrameTimeStamp,
        commands: commands,
      ));
      // From here on, this date as focusedDate can be the report.
      if (_sameNullableDate(_tappedDate, date)) _tappedDate = null;
      widget.onPageChanged?.call(date);
    });
  }

  Future<void> _selectDateFromPicker() async {
    if (_pickerInProgress) return;
    _pickerInProgress = true;
    try {
      final initialDate = await _nearestEnabledDate(
        clampDate(
          widget.selectedDate ?? widget.focusedDate ?? _targetDate,
          _minimumDate,
          _maximumDate,
        ),
      );
      if (!mounted || initialDate == null) return;
      final selected = await showDatePicker(
        context: context,
        initialDate: initialDate,
        firstDate: _minimumDate,
        lastDate: _maximumDate,
        selectableDayPredicate: _isEnabled,
        locale: _supportsMaterialLocale(_effectiveLocale)
            ? _effectiveLocale
            : null,
      );
      if (!mounted || selected == null || !_isEnabled(selected)) return;
      final normalized = dateOnly(selected);
      final events = _eventsForDate(normalized);
      _tappedDate = normalized;
      widget.onDateSelected?.call(normalized, events);
      _moveToPage(_pager.pageFor(normalized), animate: false);
    } finally {
      _pickerInProgress = false;
    }
  }

  Future<DateTime?> _nearestEnabledDate(DateTime preferredDate) async {
    if (_isEnabled(preferredDate)) return preferredDate;
    final maximumDistance = calendarDaysBetween(_minimumDate, _maximumDate);
    for (var distance = 1; distance <= maximumDistance; distance++) {
      final after = addCalendarDays(preferredDate, distance);
      if (!after.isAfter(_maximumDate) && _isEnabled(after)) return after;
      final before = addCalendarDays(preferredDate, -distance);
      if (!before.isBefore(_minimumDate) && _isEnabled(before)) return before;
      if (distance % 2048 == 0) {
        await Future<void>.delayed(Duration.zero);
        if (!mounted) return null;
      }
    }
    return null;
  }

  bool _supportsMaterialLocale(Locale locale) {
    final localizations = context
        .findAncestorWidgetOfExactType<Localizations>();
    if (localizations == null) return false;
    for (final delegate in localizations.delegates) {
      if (delegate.type != MaterialLocalizations ||
          !delegate.isSupported(locale)) {
        continue;
      }
      if (!identical(delegate, DefaultMaterialLocalizations.delegate)) {
        return true;
      }
      return locale.languageCode == 'en' &&
          locale.scriptCode == null &&
          (locale.countryCode == null || locale.countryCode == 'US');
    }
    return false;
  }
}

/// Builds equally sized pages with an exact scroll extent.
class _PageChildDelegate extends SliverChildBuilderDelegate {
  const _PageChildDelegate(super.builder, {required int super.childCount});

  // Flutter's estimate multiplies a rounded page extent by the thousands of
  // remaining pages. On fractional widths, such as 411.43, the error is large
  // enough to fail a debug assertion.
  @override
  double? estimateMaxScrollOffset(
    int firstIndex,
    int lastIndex,
    double leadingScrollOffset,
    double trailingScrollOffset,
  ) => trailingScrollOffset / (lastIndex + 1) * childCount!;
}
