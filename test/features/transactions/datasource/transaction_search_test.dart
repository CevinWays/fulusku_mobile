import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:fulusku/features/transactions/datasource/transaction_datasource.dart';

void main() {
  late List<Uri> requests;
  late TransactionDatasource ds;

  setUp(() {
    requests = [];
    final client = SupabaseClient(
      'http://localhost',
      'test-key',
      httpClient: MockClient((req) async {
        requests.add(req.url);
        return http.Response('[]', 200,
            headers: {'content-type': 'application/json'}, request: req);
      }),
    );
    ds = TransactionDatasource(client: client);
  });

  String orFilter() => requests.single.queryParameters['or']!;

  test('plain query is sent as two quoted ilike conditions', () async {
    await ds.searchTransactions('kopi');
    expect(orFilter(), '(payee.ilike."%kopi%",notes.ilike."%kopi%")');
  });

  test('comma and parentheses stay inside the quoted value', () async {
    await ds.searchTransactions('Toko (Pusat), Malang');
    expect(orFilter(),
        '(payee.ilike."%Toko (Pusat), Malang%",notes.ilike."%Toko (Pusat), Malang%")');
  });

  test('double quote and backslash are escaped', () async {
    await ds.searchTransactions(r'a"b\c');
    expect(orFilter(), r'(payee.ilike."%a\"b\\c%",notes.ilike."%a\"b\\c%")');
  });
}
