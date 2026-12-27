import 'package:equatable/equatable.dart';

/// Hasil OCR dari Edge Function `process-receipt`.
/// Bukan tabel di database — ini DTO untuk response Edge Function.
class ReceiptResultModel extends Equatable {
  final String? merchantName;
  final double? totalAmount;
  final double? taxAmount;
  final DateTime? transactionDate;
  final double? confidenceScore; // 0.0 - 1.0
  final List<LineItemModel> lineItems;

  /// URL gambar struk asli (jika sudah di-upload ke Storage).
  final String? rawImageUrl;

  const ReceiptResultModel({
    this.merchantName,
    this.totalAmount,
    this.taxAmount,
    this.transactionDate,
    this.confidenceScore,
    this.lineItems = const [],
    this.rawImageUrl,
  });

  /// Parse dari response Edge Function:
  /// `{ "success": true, "data": { ... } }` → kirim object `data` ke sini.
  factory ReceiptResultModel.fromJson(
    Map<String, dynamic> json, {
    String? rawImageUrl,
  }) {
    return ReceiptResultModel(
      merchantName: json['merchant_name'] as String?,
      totalAmount: _toAmountOrNull(json['total_amount']),
      taxAmount: _toAmountOrNull(json['tax_amount']),
      transactionDate: json['transaction_date'] != null
          ? DateTime.tryParse(json['transaction_date'] as String)
          : null,
      confidenceScore: _toDoubleOrNull(json['confidence_score']),
      lineItems: (json['line_items'] as List? ?? [])
          .map((e) => LineItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      rawImageUrl: rawImageUrl,
    );
  }

  /// Hasil kosong — untuk fallback saat OCR gagal & user input manual.
  factory ReceiptResultModel.empty({String? rawImageUrl}) =>
      ReceiptResultModel(rawImageUrl: rawImageUrl);

  ReceiptResultModel copyWith({
    String? merchantName,
    double? totalAmount,
    double? taxAmount,
    DateTime? transactionDate,
    double? confidenceScore,
    List<LineItemModel>? lineItems,
    String? rawImageUrl,
  }) {
    return ReceiptResultModel(
      merchantName: merchantName ?? this.merchantName,
      totalAmount: totalAmount ?? this.totalAmount,
      taxAmount: taxAmount ?? this.taxAmount,
      transactionDate: transactionDate ?? this.transactionDate,
      confidenceScore: confidenceScore ?? this.confidenceScore,
      lineItems: lineItems ?? this.lineItems,
      rawImageUrl: rawImageUrl ?? this.rawImageUrl,
    );
  }

  @override
  List<Object?> get props => [
        merchantName,
        totalAmount,
        taxAmount,
        transactionDate,
        confidenceScore,
        lineItems,
        rawImageUrl,
      ];
}

/// Item per baris di struk (dari OCR).
/// Mapping ke tabel `receipt_line_items` saat tersimpan.
class LineItemModel extends Equatable {
  final int? id; // null saat belum tersimpan
  final int? transactionId; // null saat belum tersimpan
  final String description;
  final double? quantity;
  final double? unitPrice;
  final double totalPrice;

  const LineItemModel({
    this.id,
    this.transactionId,
    required this.description,
    this.quantity,
    this.unitPrice,
    required this.totalPrice,
  });

  factory LineItemModel.fromJson(Map<String, dynamic> json) {
    return LineItemModel(
      id: json['id'] as int?,
      transactionId: json['transaction_id'] as int?,
      description: (json['description'] as String?) ?? '',
      quantity: _toDoubleOrNull(json['quantity']),
      unitPrice: _toAmountOrNull(json['unit_price']),
      totalPrice: _toAmountOrNull(json['total_price']) ?? 0,
    );
  }

  /// Untuk INSERT ke `receipt_line_items` — butuh transaction_id.
  Map<String, dynamic> toInsertJson(int txId) => {
        'transaction_id': txId,
        'description': description,
        if (quantity != null) 'quantity': quantity,
        if (unitPrice != null) 'unit_price': unitPrice,
        'total_price': totalPrice,
      };

  @override
  List<Object?> get props =>
      [id, transactionId, description, quantity, unitPrice, totalPrice];
}

double? _toDoubleOrNull(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

// Pemisah ribuan selalu diikuti grup 3 digit; desimal Rupiah maksimal 2 digit.
final _idGrouped = RegExp(r'^-?\d{1,3}(\.\d{3})+(,\d{1,2})?$'); // 1.250.000,50
final _usGrouped = RegExp(r'^-?\d{1,3}(,\d{3})+(\.\d{1,2})?$'); // 1,250,000.50
final _idDecimal = RegExp(r'^-?\d+,\d{1,2}$'); // 12,50

/// Nominal uang dari OCR. Angka JSON dipakai apa adanya; string bisa berformat
/// Indonesia ("50.000"), koma ribuan ala printer kasir ("50,000"), atau desimal
/// biasa ("50.00"). `double.tryParse("50.000")` saja menghasilkan 50.
double? _toAmountOrNull(dynamic value) {
  if (value is! String) return _toDoubleOrNull(value);
  final s = value.replaceAll(RegExp(r'[Rr][Pp]|\s'), '');
  if (_idGrouped.hasMatch(s)) {
    return double.tryParse(s.replaceAll('.', '').replaceAll(',', '.'));
  }
  if (_usGrouped.hasMatch(s)) return double.tryParse(s.replaceAll(',', ''));
  if (_idDecimal.hasMatch(s)) return double.tryParse(s.replaceAll(',', '.'));
  return double.tryParse(s);
}
