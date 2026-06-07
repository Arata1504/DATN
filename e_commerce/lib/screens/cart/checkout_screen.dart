import 'package:e_commerce/models/cart.dart';
import 'package:e_commerce/services/auth_service.dart';
import 'package:e_commerce/services/cart_service.dart';
import 'package:e_commerce/services/order_service.dart';
import 'package:e_commerce/utils/helpers.dart';
import 'package:e_commerce/utils/responsive_layout.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'voucher_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, required this.checkoutItems});
  final List<CartItem> checkoutItems;
  @override
  _CheckoutScreenState createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  String selectedPaymentMethod = 'COD';
  bool isLoading = false;
  String appliedVoucher = '';
  double voucherDiscount = 0.0;
  List<String> appliedVoucherIds = [];

  static const Color _primary = Color(0xFF1A56DB);
  static const Color _primaryLight = Color(0xFFEEF2FF);
  static const Color _surface = Colors.white;
  static const Color _bg = Color(0xFFF5F7FA);
  static const Color _textPrimary = Color(0xFF111827);
  static const Color _textSecondary = Color(0xFF6B7280);
  static const Color _success = Color(0xFF10B981);
  static const Color _danger = Color(0xFFEF4444);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authService = Provider.of<AuthService>(context, listen: false);
      final userAddress = authService.currentUser?.address ?? '';
      Provider.of<CartService>(
        context,
        listen: false,
      ).calculateShippingFeeForItems(userAddress, widget.checkoutItems);
    });
  }

  String _formatPrice(double price) {
    final formatter = NumberFormat('#,###', 'vi_VN');
    return formatter.format(price);
  }

  @override
  Widget build(BuildContext context) {
    final isWeb = ResponsiveLayout.isWeb(context);

    return Scaffold(
      backgroundColor: _bg,
      appBar: _buildAppBar(),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: isWeb ? _buildWebLayout() : _buildMobileLayout(),
        ),
      ),
      bottomSheet: isWeb ? null : _buildBottomBar(context, isWeb: false),
    );
  }

  Widget _buildMobileLayout() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 100),
      child: Column(
        children: [
          const SizedBox(height: 12),
          _buildAddressSection(),
          const SizedBox(height: 12),
          _buildProductSection(context),
          const SizedBox(height: 12),
          _buildVoucherSelector(context),
          const SizedBox(height: 12),
          _buildPaymentMethods(context),
          const SizedBox(height: 12),
          _buildPaymentSummary(context),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildWebLayout() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 6,
            child: Column(
              children: [
                _buildAddressSection(),
                const SizedBox(height: 16),
                _buildProductSection(context),
                const SizedBox(height: 16),
                _buildPaymentMethods(context),
              ],
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            flex: 4,
            child: Column(
              children: [
                _buildVoucherSelector(context),
                const SizedBox(height: 16),
                _buildPaymentSummary(context),
                const SizedBox(height: 16),
                _card(child: _buildBottomBar(context, isWeb: true)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: _surface,
      elevation: 0,
      centerTitle: true,
      leading: IconButton(
        icon: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: _bg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: _textPrimary,
            size: 16,
          ),
        ),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text(
        'Xác nhận đơn hàng',
        style: TextStyle(
          color: _textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 17,
          letterSpacing: -0.3,
        ),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(color: const Color(0xFFE5E7EB), height: 1),
      ),
    );
  }

  Widget _buildAddressSection() {
    final authService = Provider.of<AuthService>(context);
    final userName = authService.currentUser?.username ?? '';
    final userPhone = authService.currentUser?.phone ?? '';
    final userAddress = authService.currentUser?.address ?? '';

    return _card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Tính năng đổi địa chỉ đang phát triển'),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  color: _primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Địa chỉ nhận hàng',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: _textPrimary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _primaryLight,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Mặc định',
                            style: TextStyle(
                              fontSize: 10,
                              color: _primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$userName  •  $userPhone',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: _textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      userAddress,
                      style: const TextStyle(
                        color: _textSecondary,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: _textSecondary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductSection(BuildContext context) {
    final cartItems = widget.checkoutItems;

    if (cartItems.isEmpty) {
      return _card(
        child: const Padding(
          padding: EdgeInsets.all(32),
          child: Center(
            child: Text(
              'Giỏ hàng trống',
              style: TextStyle(color: _textSecondary),
            ),
          ),
        ),
      );
    }
    Map<String, List<CartItem>> groupedItems = {};
    for (var item in cartItems) {
      String storeName =
          item.storeName.isNotEmpty ? item.storeName : 'Cửa hàng mặc định';
      groupedItems.putIfAbsent(storeName, () => []).add(item);
    }

    return _card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children:
              groupedItems.entries.map((entry) {
                String storeName = entry.key;
                List<CartItem> itemsInStore = entry.value;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.storefront_outlined,
                          color: _primary,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            storeName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: _textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...itemsInStore.map(
                      (cartItem) => Column(
                        children: [
                          _productItem(
                            cartItem.productName,
                            cartItem.variant,
                            cartItem.price,
                            cartItem.quantity,
                            cartItem.imageUrl,
                          ),
                          if (cartItem != itemsInStore.last)
                            const Divider(height: 20, color: Color(0xFFF3F4F6)),
                        ],
                      ),
                    ),
                    if (entry.key != groupedItems.keys.last)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Divider(thickness: 2, color: Color(0xFFE5E7EB)),
                      ),
                  ],
                );
              }).toList(),
        ),
      ),
    );
  }

  Widget _productItem(
    String productName,
    String variant,
    double price,
    int quantity,
    String imageUrl,
  ) {
    String validImageUrl = Helpers.getCloudinaryUrl(imageUrl);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(12),
              image:
                  validImageUrl.isNotEmpty
                      ? DecorationImage(
                        image: NetworkImage(validImageUrl),
                        fit: BoxFit.cover,
                      )
                      : null,
            ),
            child:
                validImageUrl.isEmpty
                    ? const Icon(
                      Icons.image_not_supported_outlined,
                      color: Color(0xFFD1D5DB),
                      size: 28,
                    )
                    : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  productName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: _textPrimary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (variant.isNotEmpty && variant != 'Mặc định') ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      variant,
                      style: const TextStyle(
                        fontSize: 11,
                        color: _textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_formatPrice(price)}₫',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _primary,
                        fontSize: 14,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'x$quantity',
                        style: const TextStyle(
                          color: _textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVoucherSelector(BuildContext context) {
    final hasVoucher = voucherDiscount > 0;
    final cartService = Provider.of<CartService>(context, listen: false);
    final currentSubtotal = cartService.calculateTotalForItems(
      widget.checkoutItems,
    );
    return _card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (context) => VoucherScreen(
                    orderTotal: currentSubtotal,
                    checkoutItems: widget.checkoutItems,
                  ),
            ),
          );
          if (result != null && result is Map) {
            setState(() {
              appliedVoucher = result['name'];
              voucherDiscount = result['discount'];
              appliedVoucherIds = result['voucher_ids'] ?? [];
            });
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color:
                      hasVoucher
                          ? const Color(0xFFECFDF5)
                          : const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  hasVoucher
                      ? Icons.local_offer_rounded
                      : Icons.local_offer_outlined,
                  color: hasVoucher ? _success : const Color(0xFFF97316),
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Mã giảm giá',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: _textPrimary,
                      ),
                    ),
                    if (hasVoucher) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Đã áp dụng: $appliedVoucher',
                        style: const TextStyle(
                          color: _success,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 2),
                      const Text(
                        'Chọn hoặc nhập mã voucher',
                        style: TextStyle(color: _textSecondary, fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),
              if (hasVoucher)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: _success.withOpacity(0.4),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    '-${_formatPrice(voucherDiscount)}₫',
                    style: const TextStyle(
                      color: _success,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                color: _textSecondary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentMethods(BuildContext context) {
    const methods = [
      (
        'Thanh toán khi nhận hàng',
        Icons.local_shipping_rounded,
        'COD',
        Color(0xFF10B981),
        Color(0xFFECFDF5),
      ),
      (
        'MoMo',
        Icons.account_balance_wallet_rounded,
        'MoMo',
        Color(0xFFAE1674),
        Color(0xFFFCE4F4),
      ),
      (
        'Chuyển khoản ngân hàng',
        Icons.account_balance_rounded,
        'Bank',
        Color(0xFF1A56DB),
        Color(0xFFEEF2FF),
      ),
      (
        'VNPAY-QR',
        Icons.qr_code_rounded,
        'VNPAY',
        Color(0xFF0EA5E9),
        Color(0xFFE0F7FF),
      ),
    ];

    return _card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.payment_rounded, color: _primary, size: 18),
                SizedBox(width: 8),
                Text(
                  'Phương thức thanh toán',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: _textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...methods.map(
              (m) => _paymentTile(
                title: m.$1,
                icon: m.$2,
                value: m.$3,
                iconColor: m.$4,
                iconBg: m.$5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _paymentTile({
    required String title,
    required IconData icon,
    required String value,
    required Color iconColor,
    required Color iconBg,
  }) {
    final isSelected = selectedPaymentMethod == value;
    return GestureDetector(
      onTap: () => setState(() => selectedPaymentMethod = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? _primaryLight : const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? _primary : const Color(0xFFE5E7EB),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: _textPrimary,
                  fontSize: 13,
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? _primary : Colors.transparent,
                border: Border.all(
                  color: isSelected ? _primary : const Color(0xFFD1D5DB),
                  width: 2,
                ),
              ),
              child:
                  isSelected
                      ? const Icon(Icons.check, color: Colors.white, size: 12)
                      : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentSummary(BuildContext context) {
    final cartService = Provider.of<CartService>(context);
    double currentSubtotal = cartService.calculateTotalForItems(
      widget.checkoutItems,
    );
    double finalTotal =
        currentSubtotal + cartService.shippingFee - voucherDiscount;

    return _card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.receipt_long_rounded, color: _primary, size: 18),
                SizedBox(width: 8),
                Text(
                  'Chi tiết thanh toán',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: _textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _summaryRow('Tổng tiền hàng', '${_formatPrice(currentSubtotal)}₫'),
            const SizedBox(height: 8),
            _summaryRow(
              'Phí vận chuyển',
              '${_formatPrice(cartService.shippingFee)}₫',
            ),
            if (voucherDiscount > 0) ...[
              const SizedBox(height: 8),
              _summaryRow(
                'Giảm giá Voucher',
                '-${_formatPrice(voucherDiscount)}₫',
                valueColor: _danger,
              ),
            ],
            const SizedBox(height: 14),
            const Divider(color: Color(0xFFF3F4F6), height: 1),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Tổng thanh toán',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: _textPrimary,
                  ),
                ),
                Text(
                  '${_formatPrice(finalTotal)}₫',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: _primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(
    String label,
    String value, {
    Color valueColor = _textPrimary,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: _textSecondary, fontSize: 13),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context, {required bool isWeb}) {
    final cartService = Provider.of<CartService>(context);
    double currentSubtotal = cartService.calculateTotalForItems(
      widget.checkoutItems,
    );
    double finalTotal =
        currentSubtotal + cartService.shippingFee - voucherDiscount;
    if (finalTotal < 0) finalTotal = 0;
    final cartItems = widget.checkoutItems;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration:
          isWeb
              ? null
              : const BoxDecoration(
                color: _surface,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x14000000),
                    offset: Offset(0, -4),
                    blurRadius: 16,
                  ),
                ],
              ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tổng cộng',
                    style: TextStyle(color: _textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_formatPrice(finalTotal)}₫',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 20,
                      color: _primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed:
                    cartItems.isEmpty
                        ? null
                        : () async {
                          setState(() => isLoading = true);
                          try {
                            final user =
                                Provider.of<AuthService>(
                                  context,
                                  listen: false,
                                ).currentUser;
                            final isSuccess = await Provider.of<OrderService>(
                              context,
                              listen: false,
                            ).submitOrder(
                              cartItems: widget.checkoutItems,
                              shippingAddress:
                                  user?.address ?? 'Chưa có địa chỉ',
                              shippingFee: cartService.shippingFee,
                              token: user?.token ?? '',
                              voucherIds: appliedVoucherIds,
                            );
                            if (isSuccess) {
                              await cartService.removeOrderedItems(
                                widget.checkoutItems,
                              );
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('🎉 Đặt hàng thành công!'),
                                    backgroundColor: _success,
                                  ),
                                );
                                Navigator.popUntil(
                                  context,
                                  (route) => route.isFirst,
                                );
                              }
                            }
                          } catch (e) {
                            if (mounted) {
                              // Cắt bỏ chữ "Exception: " dư thừa
                              String errorMessage = e.toString().replaceAll(
                                'Exception: ',
                                '',
                              );

                              // Nếu lỗi có chứa từ khóa hết hàng/người khác mua -> Hiện Dialog
                              if (errorMessage.contains('mua mất') ||
                                  errorMessage.contains('hết hàng')) {
                                _showOversellingDialog(errorMessage);
                              } else {
                                // Lỗi khác (mạng, server) -> Vẫn hiện SnackBar đỏ như cũ
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('❌ Lỗi: $errorMessage'),
                                    backgroundColor: _danger,
                                  ),
                                );
                              }
                            }
                          } finally {
                            if (mounted) setState(() => isLoading = false);
                          }
                        },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primary,
                  disabledBackgroundColor: const Color(0xFFD1D5DB),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                ),
                child:
                    isLoading
                        ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                        : const Row(
                          children: [
                            Icon(
                              Icons.bolt_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Đặt hàng',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(16), child: child),
    );
  }

  void _showOversellingDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false, // Bắt buộc user phải bấm nút để đóng
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Column(
            children: [
              Icon(
                Icons.sentiment_dissatisfied_rounded,
                color: Colors.orangeAccent,
                size: 50,
              ),
              SizedBox(height: 8),
              Text(
                "Rất tiếc!",
                style: TextStyle(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          content: Text(
            message, // Hiển thị nguyên văn câu báo lỗi từ Backend
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                // Đóng Dialog
                Navigator.of(context).pop();
                // Tùy chọn: Đá văng người dùng ra khỏi màn checkout để họ quay lại trang giỏ hàng cập nhật
                Navigator.of(context).pop();
              },
              child: const Text(
                "Đã hiểu",
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }
}
