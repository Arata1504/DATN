class Voucher {
  final String id;
  final String code;
  final String name;
  final String discountType;
  final double discountValue;
  final double minOrderValue;
  final int usageLimit;
  final int usedCount;
  final DateTime endDate;
  final bool isActive;
  final double? maxDiscount;
  final String? storeId;

  Voucher({
    required this.id,
    required this.code,
    required this.name,
    required this.discountType,
    required this.discountValue,
    required this.minOrderValue,
    required this.usageLimit,
    required this.usedCount,
    required this.endDate,
    required this.isActive,
    required this.maxDiscount,
    required this.storeId,
  });

  factory Voucher.fromJson(Map<String, dynamic> json) {
    return Voucher(
      id: json['id'].toString(),
      code: json['code'] ?? '',
      name: json['name'] ?? '',
      discountType: json['discount_type'] ?? 'fixed',
      discountValue: double.tryParse(json['discount_value'].toString()) ?? 0,
      minOrderValue: double.tryParse(json['min_order_value'].toString()) ?? 0,
      usageLimit: json['usage_limit'] ?? 100,
      usedCount: json['used_count'] ?? 0,
      endDate: DateTime.parse(json['end_date']),
      isActive: json['is_active'] ?? true,
      maxDiscount:
          json['max_discount'] != null
              ? double.tryParse(json['max_discount'].toString())
              : null,
      storeId: json['store_id']?.toString(),
    );
  }
}
