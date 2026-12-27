import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:fulusku/core/constants/enums.dart';
import 'package:fulusku/core/models/transaction_model.dart';
import 'package:fulusku/features/transactions/bloc/transaction_bloc.dart';
import 'package:fulusku/features/transactions/bloc/transaction_event.dart';
import 'package:fulusku/features/transactions/datasource/transaction_datasource.dart';
import 'package:fulusku/features/transactions/view/transaction_list_screen.dart';

class MockTransactionDatasource extends Mock implements TransactionDatasource {}

void main() {
  TransactionModel tx(int id) => TransactionModel(
        id: id,
        accountId: 1,
        categoryId: 1,
        amount: 10000,
        type: TransType.expense,
        transactionDate: DateTime(2026, 12, 1),
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
        payee: 'Toko $id',
      );

  late MockTransactionDatasource ds;

  setUpAll(() {
    registerFallbackValue(TransType.expense);
    registerFallbackValue(DateTime(2000));
  });

  setUp(() => ds = MockTransactionDatasource());

  void stubLoad(Future<List<TransactionModel>> Function() answer) {
    when(() => ds.getTransactions(
          startDate: any(named: 'startDate'),
          endDate: any(named: 'endDate'),
          categoryId: any(named: 'categoryId'),
          accountId: any(named: 'accountId'),
          type: any(named: 'type'),
          limit: any(named: 'limit'),
        )).thenAnswer((_) => answer());
  }

  Future<TransactionBloc> pumpList(WidgetTester tester) async {
    final bloc = TransactionBloc(ds);
    await tester.pumpWidget(MaterialApp(
      home: BlocProvider.value(value: bloc, child: const TransactionListScreen()),
    ));
    await tester.pumpAndSettle();
    return bloc;
  }

  testWidgets('failed delete keeps the list visible', (tester) async {
    stubLoad(() async => [tx(1), tx(2)]);
    when(() => ds.deleteTransaction(1)).thenThrow(Exception('offline'));
    final bloc = await pumpList(tester);

    bloc.add(const DeleteTransaction(1));
    await tester.pumpAndSettle();

    expect(find.text('Toko 1'), findsOneWidget);
    expect(find.text('Toko 2'), findsOneWidget);
  });

  Future<void> swipeDelete(WidgetTester tester, String title) async {
    await tester.drag(find.text(title), const Offset(-600, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle(); // animasi dismiss selesai sebelum server membalas
  }

  testWidgets('rebuild while swipe-delete is in flight does not throw',
      (tester) async {
    stubLoad(() async => [tx(1), tx(2)]);
    final pending = Completer<void>();
    when(() => ds.deleteTransaction(1)).thenAnswer((_) => pending.future);
    await pumpList(tester);

    await swipeDelete(tester, 'Toko 1');
    await tester.tap(find.byIcon(Icons.search_rounded)); // rebuild selama request
    await tester.pump();
    expect(tester.takeException(), isNull);

    pending.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Toko 1'), findsNothing);
    expect(find.text('Toko 2'), findsOneWidget);
  });

  testWidgets('swipe-delete that fails right away keeps the item', (tester) async {
    stubLoad(() async => [tx(1), tx(2)]);
    when(() => ds.deleteTransaction(1)).thenThrow(Exception('offline'));
    await pumpList(tester);

    await swipeDelete(tester, 'Toko 1');
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Toko 1'), findsOneWidget);
    expect(find.text('Toko 2'), findsOneWidget);
  });

  testWidgets('deleting from search results keeps showing search results',
      (tester) async {
    stubLoad(() async => [tx(1), tx(2), tx(3)]);
    when(() => ds.searchTransactions('Toko')).thenAnswer((_) async => [tx(1), tx(2)]);
    when(() => ds.deleteTransaction(1)).thenAnswer((_) async {});
    final bloc = await pumpList(tester);

    bloc.add(const SearchTransactions('Toko'));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text('Toko 3'), findsNothing);

    bloc.add(const DeleteTransaction(1));
    await tester.pumpAndSettle();

    expect(find.text('Toko 1'), findsNothing);
    expect(find.text('Toko 2'), findsOneWidget);
    expect(find.text('Toko 3'), findsNothing);
  });

  testWidgets('failed initial load shows a retry button', (tester) async {
    stubLoad(() async => throw Exception('offline'));
    await pumpList(tester);

    expect(find.text('Gagal memuat transaksi'), findsOneWidget);

    stubLoad(() async => [tx(1)]);
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Toko 1'), findsOneWidget);
  });
}
