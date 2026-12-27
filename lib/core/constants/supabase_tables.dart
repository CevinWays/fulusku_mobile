/// Konstanta nama tabel Supabase. Dipakai di semua datasource.
abstract class SupabaseTables {
  static const categories = 'categories';
  static const accounts = 'accounts';
  static const transactions = 'transactions';
  static const budgets = 'budgets';
  static const receiptLineItems = 'receipt_line_items';
  static const monthlySnapshots = 'monthly_snapshots';

  // Views
  static const accountBalances = 'account_balances';
  static const monthlyCategorySummary = 'monthly_category_summary';
}

/// Select dengan JOIN yang dibaca [TransactionModel.fromJson]. Dipakai bersama
/// oleh daftar transaksi, dashboard, dan laporan agar detail transaksi lengkap
/// dari layar mana pun dibuka.
abstract class SupabaseSelects {
  static const _account =
      'id, user_id, name, type, initial_balance, currency_code, icon, color, is_active, created_at, updated_at';

  static const transactionWithRelations = '''
*,
categories ( id, name, type, icon, color, is_default, sort_order, user_id, created_at ),
accounts!transactions_account_id_fkey ( $_account ),
destination_account:accounts!transactions_destination_account_id_fkey ( $_account )
''';
}

/// Konstanta nama Storage bucket.
abstract class SupabaseBuckets {
  static const receipts = 'receipts';
}

/// Konstanta nama Edge Functions.
abstract class SupabaseFunctions {
  static const processReceipt = 'process-receipt';
  static const generateMonthlySnapshot = 'generate-monthly-snapshot';
}
