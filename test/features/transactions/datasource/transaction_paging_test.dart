import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:fulusku/features/transactions/datasource/transaction_datasource.dart';

Map<String, dynamic> _row(int id) => {
      'id': id,
      'account_id': 1,
      'category_id': 1,
      'amount': 1000,
      'type': 'expense',
      'transaction_date': '2026-12-01',
      'created_at': '2026-12-01T01:00:00+00:00',
      'updated_at': '2026-12-01T01:00:00+00:00',
    };

void main() {
  late List<Uri> requests;

  /// Server palsu yang menghormati offset/limit dan memotong di [maxRows],
  /// seperti max-rows PostgREST.
  TransactionDatasource serverWith(int rowCount, {int maxRows = 1000}) {
    final rows = List.generate(rowCount, (i) => _row(i + 1));
    return TransactionDatasource(
      client: SupabaseClient(
        'http://localhost',
        'test-key',
        httpClient: MockClient((req) async {
          requests.add(req.url);
          final q = req.url.queryParameters;
          final offset = int.tryParse(q['offset'] ?? '') ?? 0;
          final limit = int.tryParse(q['limit'] ?? '') ?? maxRows;
          final page = rows.skip(offset).take(limit.clamp(0, maxRows)).toList();
          return http.Response(jsonEncode(page), 200,
              headers: {'content-type': 'application/json'}, request: req);
        }),
      ),
    );
  }

  setUp(() => requests = []);

  test('loads more than 100 transactions', () async {
    final txs = await serverWith(150).getTransactions();
    expect(txs, hasLength(150));
    expect(requests, hasLength(1));
  });

  test('pages past the server max-rows cap without duplicates', () async {
    final txs = await serverWith(2500).getTransactions();
    expect(txs, hasLength(2500));
    expect(txs.map((t) => t.id).toSet(), hasLength(2500));
    expect(requests.map((u) => u.queryParameters['offset'] ?? '0'),
        ['0', '1000', '2000']);
  });

  test('exact multiple of the page size ends with one empty page', () async {
    final txs = await serverWith(1000).getTransactions();
    expect(txs, hasLength(1000));
    expect(requests, hasLength(2));
  });

  test('every page keeps the filters and a stable order', () async {
    await serverWith(1500).getTransactions(accountId: 3);
    for (final u in requests) {
      expect(u.queryParameters['account_id'], 'eq.3');
      expect(u.queryParameters['order'],
          'transaction_date.desc.nullslast,created_at.desc.nullslast,id.desc.nullslast');
    }
  });
}
