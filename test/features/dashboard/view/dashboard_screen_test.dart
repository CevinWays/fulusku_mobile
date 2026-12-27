import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:fulusku/core/constants/enums.dart';
import 'package:fulusku/core/models/transaction_model.dart';
import 'package:fulusku/features/dashboard/cubit/dashboard_cubit.dart';
import 'package:fulusku/features/dashboard/cubit/dashboard_state.dart';
import 'package:fulusku/features/dashboard/datasource/dashboard_datasource.dart';
import 'package:fulusku/features/dashboard/view/dashboard_screen.dart';
import 'package:fulusku/features/dashboard/widgets/balance_card.dart';
import 'package:fulusku/features/transactions/bloc/transaction_bloc.dart';
import 'package:fulusku/features/transactions/bloc/transaction_event.dart';
import 'package:fulusku/features/transactions/datasource/transaction_datasource.dart';

class MockDashboardDatasource extends Mock implements DashboardDatasource {}

class MockTransactionDatasource extends Mock implements TransactionDatasource {}

void main() {
  final now = DateTime(2026, 12, 27);
  final tx = TransactionModel(
    id: 1,
    accountId: 1,
    categoryId: 1,
    amount: 50000,
    type: TransType.expense,
    transactionDate: now,
    createdAt: now,
    updatedAt: now,
  );

  late MockDashboardDatasource dash;
  late MockTransactionDatasource txDs;
  late TransactionBloc txBloc;

  setUpAll(() async {
    registerFallbackValue(TransType.expense);
    registerFallbackValue(DateTime(2000));
    // DashboardScreen membaca Supabase.instance untuk sapaan; URL mati cukup.
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'http://127.0.0.1:1',
      anonKey: 'test',
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        detectSessionInUri: false,
      ),
    );
  });

  setUp(() {
    dash = MockDashboardDatasource();
    when(() => dash.getAccounts()).thenAnswer((_) async => []);
    when(() => dash.getRecentTransactions(limit: any(named: 'limit')))
        .thenAnswer((_) async => []);
    when(() => dash.getMonthSummary(month: any(named: 'month'))).thenAnswer(
        (_) async => {'income': 0, 'expense': 0, 'today_expense': 0});
    when(() => dash.getMonthlyCategoryBreakdown(month: any(named: 'month')))
        .thenAnswer((_) async => []);
    when(() => dash.getLastWeekTrend()).thenAnswer((_) async => []);
    when(() => dash.getLastMonthSummary()).thenAnswer((_) async => MonthSummary.empty);
    when(() => dash.getTopBudgetProgress(limit: any(named: 'limit')))
        .thenAnswer((_) async => []);

    txDs = MockTransactionDatasource();
    when(() => txDs.getTransactions(
          startDate: any(named: 'startDate'),
          endDate: any(named: 'endDate'),
          categoryId: any(named: 'categoryId'),
          accountId: any(named: 'accountId'),
          type: any(named: 'type'),
          limit: any(named: 'limit'),
        )).thenAnswer((_) async => [tx]);
    when(() => txDs.addTransaction(
          accountId: any(named: 'accountId'),
          destinationAccountId: any(named: 'destinationAccountId'),
          categoryId: any(named: 'categoryId'),
          amount: any(named: 'amount'),
          type: any(named: 'type'),
          transactionDate: any(named: 'transactionDate'),
          payee: any(named: 'payee'),
          notes: any(named: 'notes'),
          receiptImageUrl: any(named: 'receiptImageUrl'),
        )).thenAnswer((_) async => tx);
    when(() => txDs.deleteTransaction(any())).thenAnswer((_) async {});
  });

  Future<void> pumpDashboard(WidgetTester tester) async {
    // Dibuat di dalam testWidgets agar event bloc ikut fake-async zone.
    txBloc = TransactionBloc(txDs);
    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => DashboardCubit(dash)),
        BlocProvider.value(value: txBloc),
      ],
      child: const MaterialApp(home: DashboardScreen()),
    ));
    await tester.pump();
    await tester.pump();
    verify(() => dash.getMonthSummary()).called(1); // load awal
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('reloads after a transaction is added', (tester) async {
    await pumpDashboard(tester);
    txBloc.add(AddTransaction(
      accountId: 1,
      categoryId: 1,
      amount: 50000,
      type: TransType.expense,
      transactionDate: now,
    ));
    await settle(tester);

    verify(() => dash.getMonthSummary()).called(1);
  });

  testWidgets('failed refresh keeps the loaded dashboard visible', (tester) async {
    await pumpDashboard(tester);
    expect(find.byType(BalanceCard), findsOneWidget);

    when(() => dash.getAccounts()).thenThrow(Exception('offline'));
    await tester.runAsync(
        () => tester.element(find.byType(DashboardScreen)).read<DashboardCubit>().loadDashboard());
    await tester.pump();

    expect(find.byType(BalanceCard), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('reloads after a transaction is deleted', (tester) async {
    await pumpDashboard(tester);
    txBloc.add(const DeleteTransaction(1));
    await settle(tester);

    verify(() => dash.getMonthSummary()).called(1);
  });
}
