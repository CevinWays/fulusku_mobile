import 'package:flutter_test/flutter_test.dart';

import 'package:fulusku/core/models/receipt_result_model.dart';

void main() {
  group('ReceiptResultModel.fromJson amounts', () {
    final cases = <Object, double>{
      50000: 50000, // angka JSON
      12500.5: 12500.5,
      '50000': 50000,
      '50.000': 50000, // ribuan format Indonesia
      '1.250.000': 1250000,
      '1.250.000,50': 1250000.5,
      '50,000': 50000, // koma ribuan ala printer kasir
      '1,250,000.00': 1250000,
      '50.00': 50, // desimal biasa
      '12,50': 12.5, // desimal format Indonesia
      'Rp 50.000': 50000,
      'Rp50.000': 50000,
    };

    cases.forEach((input, expected) {
      test('total_amount ${input is String ? '"$input"' : input} → $expected', () {
        final r = ReceiptResultModel.fromJson({'total_amount': input});
        expect(r.totalAmount, expected);
      });
    });

    test('tax and line item prices use the same parsing', () {
      final r = ReceiptResultModel.fromJson({
        'tax_amount': '5.000',
        'line_items': [
          {'description': 'Kopi', 'unit_price': '12.500', 'total_price': '25.000'},
        ],
      });
      expect(r.taxAmount, 5000);
      expect(r.lineItems.single.unitPrice, 12500);
      expect(r.lineItems.single.totalPrice, 25000);
    });

    test('unparseable amount becomes null, not a wrong number', () {
      final r = ReceiptResultModel.fromJson({'total_amount': 'abc'});
      expect(r.totalAmount, isNull);
    });

    test('non-money fields keep plain decimal parsing', () {
      final r = ReceiptResultModel.fromJson({
        'confidence_score': '0.85',
        'line_items': [
          {'description': 'Beras', 'quantity': '1.5', 'total_price': 15000},
        ],
      });
      expect(r.confidenceScore, 0.85);
      expect(r.lineItems.single.quantity, 1.5);
    });
  });
}
