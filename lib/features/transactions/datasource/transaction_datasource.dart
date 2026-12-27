import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/enums.dart';
import '../../../core/constants/supabase_tables.dart';
import '../../../core/models/transaction_model.dart';

class TransactionDatasource {
  final SupabaseClient _client;
  TransactionDatasource({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  static const _selectWithRelations = SupabaseSelects.transactionWithRelations;

  Future<List<TransactionModel>> getTransactions({
    DateTime? startDate,
    DateTime? endDate,
    int? categoryId,
    int? accountId,
    TransType? type,
  }) async {
    var query = _client.from(SupabaseTables.transactions).select(_selectWithRelations);

    if (startDate != null) {
      query = query.gte('transaction_date', _fmtDate(startDate));
    }
    if (endDate != null) {
      query = query.lte('transaction_date', _fmtDate(endDate));
    }
    if (categoryId != null) query = query.eq('category_id', categoryId);
    if (accountId != null) query = query.eq('account_id', accountId);
    if (type != null) query = query.eq('type', type.toDbString);

    // Ambil per halaman sampai habis: satu request dipotong server di max-rows.
    // shortcut: _pageSize harus <= max-rows project (default Supabase 1000);
    // kalau max-rows diturunkan, turunkan juga nilai ini.
    final result = <TransactionModel>[];
    for (var from = 0;; from += _pageSize) {
      final page = await query
          .order('transaction_date', ascending: false)
          .order('created_at', ascending: false)
          .order('id', ascending: false) // urutan stabil antar halaman
          .range(from, from + _pageSize - 1);
      result.addAll((page as List)
          .map((row) => TransactionModel.fromJson(row as Map<String, dynamic>)));
      if (page.length < _pageSize) return result;
    }
  }

  static const _pageSize = 1000;

  Future<TransactionModel> addTransaction({
    required int accountId,
    int? destinationAccountId,
    required int categoryId,
    required double amount,
    required TransType type,
    required DateTime transactionDate,
    String? payee,
    String? notes,
    String? receiptImageUrl,
  }) async {
    final response = await _client
        .from(SupabaseTables.transactions)
        .insert({
          'account_id': accountId,
          'destination_account_id': ?destinationAccountId,
          'category_id': categoryId,
          'amount': amount,
          'type': type.toDbString,
          'transaction_date': _fmtDate(transactionDate),
          'payee': ?payee,
          'notes': ?notes,
          'receipt_image_url': ?receiptImageUrl,
        })
        .select(_selectWithRelations)
        .single();

    return TransactionModel.fromJson(response);
  }

  Future<void> deleteTransaction(int id) async {
    await _client.from(SupabaseTables.transactions).delete().eq('id', id);
  }

  /// Resolves a stored receipt path to a signed URL viewable for 1 hour.
  /// If [path] already looks like a full URL (e.g. legacy rows), returns it as-is.
  Future<String> getReceiptSignedUrl(String path) async {
    if (path.startsWith('http')) return path;
    return _client.storage
        .from(SupabaseBuckets.receipts)
        .createSignedUrl(path, 3600);
  }

  Future<List<TransactionModel>> searchTransactions(String query) async {
    // Kutip nilai: koma/kurung di kata kunci (mis. "Toko (Pusat)") memecah
    // sintaks filter or() PostgREST dan membuat request ditolak (400).
    final escaped = query.replaceAll(r'\', r'\\').replaceAll('"', r'\"');
    final pattern = '"%$escaped%"';
    final response = await _client
        .from(SupabaseTables.transactions)
        .select(_selectWithRelations)
        .or('payee.ilike.$pattern,notes.ilike.$pattern')
        .order('transaction_date', ascending: false)
        .limit(50);

    return (response as List)
        .map((row) => TransactionModel.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  String _fmtDate(DateTime d) {
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }
}
