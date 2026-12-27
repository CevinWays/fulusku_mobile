import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:fulusku/core/constants/enums.dart';
import 'package:fulusku/core/models/account_model.dart';
import 'package:fulusku/features/accounts/cubit/account_cubit.dart';
import 'package:fulusku/features/accounts/cubit/account_state.dart';
import 'package:fulusku/features/accounts/view/add_account_sheet.dart';

class MockAccountCubit extends MockCubit<AccountState> implements AccountCubit {}

void main() {
  late MockAccountCubit cubit;

  setUpAll(() => registerFallbackValue(AccountType.cash));

  setUp(() {
    cubit = MockAccountCubit();
    whenListen(cubit, const Stream<AccountState>.empty(),
        initialState: const AccountInitial());
    when(() => cubit.addAccount(
          name: any(named: 'name'),
          type: any(named: 'type'),
          initialBalance: any(named: 'initialBalance'),
          icon: any(named: 'icon'),
          color: any(named: 'color'),
        )).thenAnswer((_) async {});
    when(() => cubit.updateAccount(
          id: any(named: 'id'),
          name: any(named: 'name'),
          type: any(named: 'type'),
          initialBalance: any(named: 'initialBalance'),
          icon: any(named: 'icon'),
          color: any(named: 'color'),
        )).thenAnswer((_) async {});
  });

  Future<void> pumpSheet(WidgetTester tester, {AccountModel? existing}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: BlocProvider<AccountCubit>.value(
          value: cubit,
          child: SingleChildScrollView(child: AddAccountSheet(existing: existing)),
        ),
      ),
    ));
  }

  AccountModel account(double initial, AccountType type) => AccountModel(
        id: 7,
        userId: 'u',
        name: 'GoPay',
        type: type,
        initialBalance: initial,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );

  testWidgets('new account with Saldo Awal 0 is accepted', (tester) async {
    await pumpSheet(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'GoPay');
    await tester.enterText(find.byType(TextFormField).at(1), '0');
    await tester.tap(find.text('Tambah Akun').last);
    await tester.pump();

    verify(() => cubit.addAccount(
          name: 'GoPay',
          type: AccountType.cash,
          initialBalance: 0,
          icon: any(named: 'icon'),
          color: any(named: 'color'),
        )).called(1);
  });

  testWidgets('empty Saldo Awal is saved as 0', (tester) async {
    await pumpSheet(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'GoPay');
    await tester.tap(find.text('Tambah Akun').last);
    await tester.pump();

    verify(() => cubit.addAccount(
          name: 'GoPay',
          type: AccountType.cash,
          initialBalance: 0,
          icon: any(named: 'icon'),
          color: any(named: 'color'),
        )).called(1);
  });

  testWidgets('editing a credit card with negative initial balance saves',
      (tester) async {
    await pumpSheet(tester, existing: account(-2000000, AccountType.creditCard));
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pump();

    verify(() => cubit.updateAccount(
          id: 7,
          name: 'GoPay',
          type: AccountType.creditCard,
          initialBalance: -2000000,
          icon: any(named: 'icon'),
          color: any(named: 'color'),
        )).called(1);
  });

  testWidgets('save error is shown inside the sheet', (tester) async {
    whenListen(
      cubit,
      Stream<AccountState>.fromIterable(
          const [AccountSaving(), AccountError('Tidak ada koneksi.')]),
      initialState: const AccountInitial(),
    );
    await pumpSheet(tester);
    await tester.pumpAndSettle();

    expect(
      find.descendant(
          of: find.byType(AddAccountSheet),
          matching: find.text('Tidak ada koneksi.')),
      findsOneWidget,
    );
  });
}
