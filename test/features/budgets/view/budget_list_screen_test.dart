import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:fulusku/core/constants/enums.dart';
import 'package:fulusku/core/models/category_model.dart';
import 'package:fulusku/features/budgets/cubit/budget_cubit.dart';
import 'package:fulusku/features/budgets/cubit/budget_state.dart';
import 'package:fulusku/features/budgets/datasource/budget_datasource.dart';
import 'package:fulusku/features/budgets/view/budget_list_screen.dart';

class MockBudgetDatasource extends Mock implements BudgetDatasource {}

void main() {
  final now = DateTime.now();
  final budget = BudgetWithProgress(
    id: 1,
    category: CategoryModel(
        id: 7, name: 'Makanan', type: CategoryType.expense, createdAt: DateTime(2026)),
    amountLimit: 1000000,
    spent: 250000,
    month: now.month,
    year: now.year,
  );

  late MockBudgetDatasource ds;
  late BudgetCubit cubit;

  setUp(() {
    ds = MockBudgetDatasource();
    cubit = BudgetCubit(ds);
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      home: BlocProvider.value(value: cubit, child: const BudgetListScreen()),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('failed save keeps the budget list visible', (tester) async {
    when(() => ds.getBudgets(any(), any())).thenAnswer((_) async => [budget]);
    when(() => ds.upsertBudget(
          categoryId: any(named: 'categoryId'),
          amountLimit: any(named: 'amountLimit'),
          month: any(named: 'month'),
          year: any(named: 'year'),
        )).thenThrow(Exception('offline'));
    await pumpScreen(tester);

    await cubit.setBudget(categoryId: 7, amountLimit: 2000000);
    await tester.pumpAndSettle();

    expect(cubit.state, isA<BudgetError>());
    expect(find.text('Makanan'), findsOneWidget);
  });

  testWidgets('failed initial load shows a retry button', (tester) async {
    when(() => ds.getBudgets(any(), any())).thenThrow(Exception('offline'));
    await pumpScreen(tester);

    expect(find.text('Gagal memuat anggaran'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
  });
}
