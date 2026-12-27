import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:fulusku/core/constants/enums.dart';
import 'package:fulusku/core/models/account_model.dart';
import 'package:fulusku/features/accounts/cubit/account_cubit.dart';
import 'package:fulusku/features/accounts/datasource/account_datasource.dart';
import 'package:fulusku/features/accounts/view/account_list_screen.dart';

class MockAccountDatasource extends Mock implements AccountDatasource {}

void main() {
  final bca = AccountModel(
    id: 1,
    userId: 'u',
    name: 'BCA',
    type: AccountType.bankDebit,
    initialBalance: 100000,
    currentBalance: 100000,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  testWidgets('failed delete keeps the account list visible', (tester) async {
    final ds = MockAccountDatasource();
    when(() => ds.getAccounts()).thenAnswer((_) async => [bca]);
    when(() => ds.deleteAccount(1)).thenThrow(Exception(
        'update or delete on table "accounts" violates foreign key constraint'));
    final cubit = AccountCubit(ds);

    await tester.pumpWidget(MaterialApp(
      home: BlocProvider.value(value: cubit, child: const AccountListScreen()),
    ));
    await tester.pumpAndSettle();

    await cubit.deleteAccount(1);
    await tester.pump();

    expect(find.textContaining('tidak bisa dihapus'), findsOneWidget);
    expect(find.text('BCA'), findsOneWidget);
  });
}
