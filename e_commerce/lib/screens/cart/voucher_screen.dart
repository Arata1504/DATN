import 'package:e_commerce/models/cart.dart';
import 'package:e_commerce/models/voucher.dart';
import 'package:e_commerce/services/auth_service.dart';
import 'package:e_commerce/services/cart_service.dart';
import 'package:e_commerce/services/voucher_service.dart';
import 'package:e_commerce/utils/responsive_layout.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class VoucherScreen extends StatefulWidget {
  // Nhận vào tổng tiền giỏ hàng để kiểm tra điều kiện Đơn tối thiểu
  final double orderTotal;
  final List<CartItem> checkoutItems;
  const VoucherScreen({
    super.key,
    required this.orderTotal,
    required this.checkoutItems,
  });

  @override
  State<VoucherScreen> createState() => _VoucherScreenState();
}

class _VoucherScreenState extends State<VoucherScreen> {
  Voucher? selectedShippingVoucher;
  Voucher? selectedProductVoucher;
  final TextEditingController _codeController = TextEditingController();

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final token =
          Provider.of<AuthService>(context, listen: false).currentUser?.token;
      if (token != null) {
        List<String> pIds =
            widget.checkoutItems.map((item) => item.productId).toList();
        Provider.of<VoucherService>(
          context,
          listen: false,
        ).fetchAvailableVouchers(token, productIds: pIds);
      }
    });
  }

  double get totalDiscount {
    double discount = 0;
    if (selectedShippingVoucher != null) {
      discount += _calculateDiscount(selectedShippingVoucher!);
    }
    if (selectedProductVoucher != null) {
      discount += _calculateDiscount(selectedProductVoucher!);
    }
    return discount;
  }

  double _calculateDiscount(Voucher v) {
    double eligibleTotal = 0;

    // Debug: In ra kiểu dữ liệu và giá trị thực tế
    print(
      "DEBUG: Mã ${v.code} | StoreID của mã: '${v.storeId}' (Type: ${v.storeId.runtimeType})",
    );

    if (v.storeId == null || v.storeId == 'null' || v.storeId!.isEmpty) {
      eligibleTotal = widget.orderTotal;
    } else {
      for (var item in widget.checkoutItems) {
        // Ép tất cả về String và xóa khoảng trắng
        String itemStore = item.storeId.toString().trim();
        String voucherStore = v.storeId.toString().trim();

        print(
          "-> Đang check SP: ${item.productName} | Store SP: '$itemStore' | Store Mã: '$voucherStore'",
        );

        if (itemStore == voucherStore) {
          eligibleTotal += (item.price * item.quantity);
          print("-> KHỚP! Cộng tiền: ${item.price * item.quantity}");
        }
      }
    }

    print("-> Tổng tiền hợp lệ để áp mã: $eligibleTotal");

    if (v.discountType == 'percent') {
      double calc = eligibleTotal * (v.discountValue / 100);
      return (v.maxDiscount != null &&
              v.maxDiscount! > 0 &&
              calc > v.maxDiscount!)
          ? v.maxDiscount!
          : calc;
    } else if (v.discountType == 'shipping') {
      final cartService = Provider.of<CartService>(context, listen: false);
      return cartService.shippingFee;
    }
    return v.discountValue > eligibleTotal ? eligibleTotal : v.discountValue;
  }

  int get selectedCount {
    int count = 0;
    if (selectedShippingVoucher != null) count++;
    if (selectedProductVoucher != null) count++;
    return count;
  }

  String get combinedVoucherNames {
    List<String> names = [];
    if (selectedShippingVoucher != null) {
      names.add(selectedShippingVoucher!.code);
    }
    if (selectedProductVoucher != null) names.add(selectedProductVoucher!.code);
    return names.isEmpty ? 'Chưa chọn mã' : names.join(' & ');
  }

  String _formatPrice(double price) {
    return NumberFormat('#,###', 'vi_VN').format(price);
  }

  @override
  Widget build(BuildContext context) {
    final isWeb = ResponsiveLayout.isWeb(context);
    final voucherService = Provider.of<VoucherService>(context);

    // Phân loại mã giảm giá
    final shippingVouchers =
        voucherService.availableVouchers
            .where((v) => v.discountType == 'shipping')
            .toList();
    final productVouchers =
        voucherService.availableVouchers
            .where((v) => v.discountType != 'shipping')
            .toList();

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text(
          'Mã giảm giá',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body:
          voucherService.isLoading
              ? const Center(child: CircularProgressIndicator())
              : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 100),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildInputSection(),
                          const SizedBox(height: 24),

                          // --- MÃ VẬN CHUYỂN ---
                          if (shippingVouchers.isNotEmpty) ...[
                            const Text(
                              'Mã vận chuyển',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ...shippingVouchers.map(
                              (v) => _buildVoucherCard(v, isShipping: true),
                            ),
                            const SizedBox(height: 24),
                          ],

                          // --- MÃ SẢN PHẨM ---
                          if (productVouchers.isNotEmpty) ...[
                            const Text(
                              'Mã giảm giá sản phẩm',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ...productVouchers.map(
                              (v) => _buildVoucherCard(v, isShipping: false),
                            ),
                          ],

                          if (shippingVouchers.isEmpty &&
                              productVouchers.isEmpty)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(32.0),
                                child: Text(
                                  'Hiện không có mã giảm giá nào phù hợp',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              ),
                            ),

                          if (isWeb) _buildVoucherBottomBar(isWeb: true),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      bottomSheet: isWeb ? null : _buildVoucherBottomBar(isWeb: false),
    );
  }

  Widget _buildInputSection() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _codeController, // 👉 Gắn controller vào đây
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                hintText: 'Nhập mã voucher tại đây',
                prefixIcon: Icon(
                  Icons.confirmation_num_outlined,
                  color: Colors.grey,
                ),
                border: InputBorder.none,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              final code = _codeController.text.trim().toUpperCase();
              if (code.isEmpty) return;

              final voucherService = Provider.of<VoucherService>(
                context,
                listen: false,
              );

              try {
                // Tìm mã trong danh sách các mã đang available
                final voucher = voucherService.availableVouchers.firstWhere(
                  (v) => v.code.toUpperCase() == code,
                );

                // Kiểm tra điều kiện đơn tối thiểu
                if (widget.orderTotal < voucher.minOrderValue) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Chưa đạt đơn tối thiểu ${_formatPrice(voucher.minOrderValue)}đ!',
                      ),
                    ),
                  );
                  return;
                }

                // Hợp lệ -> Áp dụng mã
                setState(() {
                  if (voucher.discountType == 'shipping') {
                    selectedShippingVoucher = voucher;
                  } else {
                    selectedProductVoucher = voucher;
                  }
                  _codeController.clear(); // Xóa trắng ô nhập
                });

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Áp dụng mã thành công!')),
                );
              } catch (e) {
                // Nếu tìm không thấy mã trong danh sách
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Mã không hợp lệ hoặc đã hết hạn!'),
                  ),
                );
              }
            },
            child: const Text(
              'ÁP DỤNG',
              style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVoucherCard(Voucher v, {required bool isShipping}) {
    bool isEligible = widget.orderTotal >= v.minOrderValue;
    bool isSelected =
        isShipping
            ? (selectedShippingVoucher?.id == v.id)
            : (selectedProductVoucher?.id == v.id);

    return Opacity(
      opacity: isEligible ? 1.0 : 0.5, // Làm mờ nếu không đủ điều kiện
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          onTap:
              isEligible
                  ? () {
                    setState(() {
                      if (isShipping) {
                        selectedShippingVoucher = isSelected ? null : v;
                      } else {
                        selectedProductVoucher = isSelected ? null : v;
                      }
                    });
                  }
                  : null,
          child: Row(
            children: [
              Container(
                width: 80,
                height: 90,
                color: isShipping ? Colors.blue[100] : Colors.teal[100],
                child: Center(
                  child:
                      isShipping
                          ? const Icon(
                            Icons.local_shipping,
                            color: Colors.blue,
                            size: 32,
                          )
                          : Text(
                            v.discountType == 'percent'
                                ? '-${v.discountValue}%'
                                : '-${_formatPrice(v.discountValue)}đ',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Colors.teal,
                            ),
                          ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        v.code,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        v.name,
                        style: TextStyle(fontSize: 12, color: Colors.grey[800]),
                      ),
                      if (v.discountType == 'percent' &&
                          v.maxDiscount != null &&
                          v.maxDiscount! > 0)
                        Text(
                          'Giảm tối đa ${_formatPrice(v.maxDiscount!)}đ',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.blue,
                          ),
                        ),
                      Text(
                        'Đơn tối thiểu ${_formatPrice(v.minOrderValue)}đ',
                        style: const TextStyle(fontSize: 11, color: Colors.red),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'HSD: ${DateFormat('dd/MM/yyyy').format(v.endDate)}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (isEligible)
                Radio<String>(
                  value: v.id,
                  groupValue:
                      isShipping
                          ? selectedShippingVoucher?.id
                          : selectedProductVoucher?.id,
                  onChanged: (val) {
                    setState(() {
                      if (isShipping) {
                        selectedShippingVoucher = val != null ? v : null;
                      } else {
                        selectedProductVoucher = val != null ? v : null;
                      }
                    });
                  },
                  activeColor: Colors.blue[900],
                )
              else
                const Padding(
                  padding: EdgeInsets.only(right: 12),
                  child: Text(
                    'Chưa đủ ĐK',
                    style: TextStyle(fontSize: 10, color: Colors.red),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVoucherBottomBar({required bool isWeb}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: isWeb ? BorderRadius.circular(12) : null,
        boxShadow: [
          if (!isWeb)
            const BoxShadow(
              color: Colors.black12,
              offset: Offset(0, -2),
              blurRadius: 4,
            ),
        ],
      ),
      child: SafeArea(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'ĐÃ CHỌN $selectedCount MÃ',
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
            Row(
              children: [
                Text(
                  '- ${_formatPrice(totalDiscount)}₫',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Colors.blue[900],
                  ),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  onPressed:
                      selectedCount > 0
                          ? () {
                            // 👉 TẠO DANH SÁCH ID ĐÃ CHỌN
                            List<String> ids = [];
                            if (selectedShippingVoucher != null) {
                              ids.add(selectedShippingVoucher!.id);
                            }
                            if (selectedProductVoucher != null) {
                              ids.add(selectedProductVoucher!.id);
                            }

                            Navigator.pop(context, {
                              'name': combinedVoucherNames,
                              'discount': totalDiscount,
                              'voucher_ids': ids, //
                            });
                          }
                          : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue[900],
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'ÁP DỤNG',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
