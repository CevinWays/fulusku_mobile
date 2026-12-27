import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:fulusku/core/constants/enums.dart';
import 'package:fulusku/core/models/category_model.dart';
import 'package:fulusku/features/budgets/cubit/budget_cubit.dart';
import 'package:fulusku/features/budgets/cubit/budget_state.dart';
import 'package:fulusku/features/budgets/datasource/budget_datasource.dart';
import 'package:fulusku/features/budgets/view/set_budget_sheet.dart';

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

  testWidgets('sheet closes with a toast after a successful save', (tester) async {
    final ds = MockBudgetDatasource();
    when(() => ds.getBudgets(any(), any())).thenAnswer((_) async => [budget]);
    when(() => ds.upsertBudget(
          categoryId: any(named: 'categoryId'),
          amountLimit: any(named: 'amountLimit'),
          month: any(named: 'month'),
          year: any(named: 'year'),
        )).thenAnswer((_) async {});

    await tester.pumpWidget(MaterialApp(
      home: BlocProvider(
        create: (_) => BudgetCubit(ds),
        child: Scaffold(
          body: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => showSetBudgetSheet(ctx,
                  month: now.month, year: now.year, existing: budget),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    expect(find.byType(SetBudgetSheet), findsNothing);
    expect(find.text('Budget diperbarui'), findsOneWidget);
  });
}
