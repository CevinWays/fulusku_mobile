import 'package:flutter_test/flutter_test.dart';

import 'package:fulusku/core/constants/enums.dart';
import 'package:fulusku/core/constants/supabase_tables.dart';
import 'package:fulusku/core/models/transaction_model.dart';

Map<String, dynamic> _account(int id, String name) => {
      'id': id,
      'user_id': 'u',
      'name': name,
      'type': 'bank_debit',
      'initial_balance': 0,
      'created_at': '2026-01-01T00:00:00+00:00',
      'updated_at': '2026-01-01T00:00:00+00:00',
    };

void main() {
  test('transaction select joins the destination account', () {
    expect(
      SupabaseSelects.transactionWithRelations,
      contains('destination_account:accounts!transactions_destination_account_id_fkey'),
    );
  });

  test('fromJson parses the joined destination account of a transfer', () {
    final tx = TransactionModel.fromJson({
      'id': 1,
      'account_id': 1,
      'destination_account_id': 2,
      'category_id': 9,
      'amount': 500000,
      'type': 'transfer',
      'transaction_date': '2026-12-01',
      'created_at': '2026-12-01T01:00:00+00:00',
      'updated_at': '2026-12-01T01:00:00+00:00',
      'accounts': _account(1, 'BCA'),
      'destination_account': _account(2, 'Tunai'),
    });

    expect(tx.type, TransType.transfer);
    expect(tx.account?.name, 'BCA');
    expect(tx.destinationAccount?.name, 'Tunai');
  });
}
