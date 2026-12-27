import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:fulusku/features/reports/cubit/report_cubit.dart';
import 'package:fulusku/features/reports/cubit/report_state.dart';
import 'package:fulusku/features/reports/datasource/report_datasource.dart';
import 'package:fulusku/features/reports/view/reports_screen.dart';

class MockReportDatasource extends Mock implements ReportDatasource {}

final _daily = DailyReportLoaded(
    date: DateTime(2026, 12, 27),
    availableToSpend: 500000,
    todayIncome: 0,
    todayExpense: 0,
    todayTransactions: const []);
const _monthly = MonthlyReportLoaded(
    year: 2026,
    month: 12,
    totalIncome: 0,
    totalExpense: 0,
    categoryBreakdown: [],
    dailyTrend: [],
    budgetVsActual: []);

void main() {
  late MockReportDatasource ds;

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() {
    ds = MockReportDatasource();
    when(() => ds.getDailyReport(any())).thenAnswer((_) async => _daily);
    when(() => ds.getMonthlyReport(any(), any())).thenAnswer((_) async => _monthly);
  });

  Future<ReportCubit> pumpReports(WidgetTester tester) async {
    final cubit = ReportCubit(ds);
    await tester.pumpWidget(MaterialApp(
      home: BlocProvider.value(value: cubit, child: const ReportsScreen()),
    ));
    await tester.pumpAndSettle();
    return cubit;
  }

  Future<void> swipe(WidgetTester tester, double dx) async {
    await tester.fling(find.byType(TabBarView), Offset(dx, 0), 2000);
    await tester.pumpAndSettle();
  }

  testWidgets('swiping to Bulanan loads the monthly report', (tester) async {
    final cubit = await pumpReports(tester);
    await swipe(tester, -500);

    expect(cubit.state, isA<MonthlyReportLoaded>());
    expect(find.text('Muat laporan bulanan'), findsNothing);
  });

  testWidgets('swiping back to Harian reloads the daily report', (tester) async {
    final cubit = await pumpReports(tester);
    await tester.tap(find.text('Bulanan'));
    await tester.pumpAndSettle();
    expect(cubit.state, isA<MonthlyReportLoaded>());

    await swipe(tester, 500);

    expect(cubit.state, isA<DailyReportLoaded>());
    expect(find.text('Available to Spend'), findsOneWidget);
  });

  testWidgets('tapping a tab loads its report only once', (tester) async {
    await pumpReports(tester);
    await tester.tap(find.text('Bulanan'));
    await tester.pumpAndSettle();

    verify(() => ds.getMonthlyReport(any(), any())).called(1);
  });
}
