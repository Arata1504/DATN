import 'dart:convert';
import 'package:e_commerce/models/cart.dart';
import 'package:e_commerce/screens/auth/login_screen.dart';
import 'package:e_commerce/services/auth_service.dart';
import 'package:e_commerce/services/cart_service.dart';
import 'package:e_commerce/utils/api_constants.dart';
import 'package:e_commerce/utils/helpers.dart';
import 'package:e_commerce/utils/responsive_layout.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:e_commerce/screens/cart/checkout_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final Set<String> _selectedItems = {};

  String _formatPrice(double price) {
    final formatter = NumberFormat('#,###', 'vi_VN');
    return formatter.format(price);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CartService>(context, listen: false).fetchCartFromServer();
    });
  }

  @override
  Widget build(BuildContext context) {
    final cartService = Provider.of<CartService>(context);
    final isWeb = ResponsiveLayout.isWeb(context);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar:
          isWeb
              ? null
              : AppBar(
                title: const Text(
                  'Giỏ hàng',
                  style: TextStyle(color: Colors.black),
                ),
                backgroundColor: Colors.white,
                elevation: 0,
                actions: [
                  if (cartService.items.isNotEmpty)
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.black,
                      ),
                      onPressed:
                          () => _showClearCartDialog(context, cartService),
                    ),
                ],
              ),
      body:
          cartService.items.isEmpty
              ? _buildEmptyCart()
              : (isWeb
                  ? _buildWebCart(cartService)
                  : _buildMobileCart(cartService)),
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_cart_outlined, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          const Text(
            'Giỏ hàng trống',
            style: TextStyle(fontSize: 18, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          const Text(
            'Hãy thêm sản phẩm vào giỏ hàng',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileCart(CartService cartService) {
    return Column(
      children: [
        Expanded(child: _buildCartList(cartService)),
        _buildBottomSummary(cartService),
      ],
    );
  }

  Widget _buildWebCart(CartService cartService) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 7,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(12),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Sản phẩm trong giỏ',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextButton.icon(
                          onPressed:
                              () => _showClearCartDialog(context, cartService),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                            size: 18,
                          ),
                          label: const Text(
                            'Xóa tất cả',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(child: _buildCartList(cartService)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            flex: 3,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: _buildBottomSummary(cartService, isWeb: true),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartList(CartService cartService) {
    Map<String, List<CartItem>> groupedItems = {};
    for (var item in cartService.items) {
      groupedItems.putIfAbsent(item.storeName, () => []).add(item);
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children:
          groupedItems.entries.map((entry) {
            String storeName = entry.key;
            List<CartItem> items = entry.value;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Row(
                    children: [
                      const Icon(Icons.store, size: 20, color: Colors.pink),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          storeName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                ...items
                    .map(
                      (item) => Row(
                        children: [
                          Checkbox(
                            value: _selectedItems.contains(item.id),
                            activeColor: Colors.pink,
                            onChanged: (val) {
                              if (val == true) {
                                if (item.stock == 0) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Sản phẩm này đã hết hàng!',
                                      ),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                  return;
                                }
                                if (item.quantity > item.stock) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Sản phẩm chỉ còn ${item.stock} chiếc. Vui lòng giảm số lượng!',
                                      ),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                  return;
                                }
                              }
                              setState(() {
                                if (val == true) {
                                  _selectedItems.add(item.id);
                                } else {
                                  _selectedItems.remove(item.id);
                                }
                              });
                              final selectedList =
                                  cartService.items
                                      .where(
                                        (i) => _selectedItems.contains(i.id),
                                      )
                                      .toList();
                              final userAddress =
                                  Provider.of<AuthService>(
                                    context,
                                    listen: false,
                                  ).currentUser?.address ??
                                  '';
                              Provider.of<CartService>(
                                context,
                                listen: false,
                              ).calculateShippingFeeForItems(
                                userAddress,
                                selectedList,
                              );
                            },
                          ),
                          Expanded(child: _buildCartItem(item, cartService)),
                        ],
                      ),
                    )
                    .toList(),
                const Divider(height: 32),
              ],
            );
          }).toList(),
    );
  }

  Widget _buildCartItem(CartItem item, CartService cartService) {
    String validImageUrl = Helpers.getCloudinaryUrl(item.imageUrl);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: ResponsiveLayout.isWeb(context) ? 0 : 2,
      color:
          ResponsiveLayout.isWeb(context) ? Colors.transparent : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side:
            ResponsiveLayout.isWeb(context) ? BorderSide.none : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                validImageUrl,
                width: 80,
                height: 80,
                fit: BoxFit.cover,
                errorBuilder:
                    (_, __, ___) => Container(
                      width: 80,
                      height: 80,
                      color: Colors.grey[200],
                      child: const Icon(Icons.image_not_supported),
                    ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.productName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (item.variant.isNotEmpty &&
                                item.variant != 'Mặc định') ...[
                              const SizedBox(height: 4),
                              GestureDetector(
                                onTap:
                                    () => _showEditVariantBottomSheet(
                                      context,
                                      item,
                                      cartService,
                                    ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[100],
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: Colors.grey[300]!,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          item.variant,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[700],
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 16,
                                        color: Colors.grey[600],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                            if (item.stock == 0)
                              Container(
                                margin: const EdgeInsets.only(top: 6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.red[50],
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'Hết hàng',
                                  style: TextStyle(
                                    color: Colors.red,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              )
                            else if (item.quantity > item.stock)
                              Container(
                                margin: const EdgeInsets.only(top: 6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.orange[50],
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'Kho chỉ còn ${item.stock}',
                                  style: const TextStyle(
                                    color: Colors.orange,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_formatPrice(item.price)}₫',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            _buildQuantityButton(
                              Icons.remove,
                              item.quantity > 1
                                  ? () {
                                    String cartKey =
                                        '${item.productId}-${item.variant}';
                                    Provider.of<CartService>(
                                      context,
                                      listen: false,
                                    ).decreaseQuantity(cartKey);
                                  }
                                  : null,
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Text(
                                '${item.quantity}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            _buildQuantityButton(Icons.add, () {
                              String cartKey =
                                  '${item.productId}-${item.variant}';
                              Provider.of<CartService>(
                                context,
                                listen: false,
                              ).increaseQuantity(cartKey);
                            }),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                        onPressed: () {
                          String cartKey = '${item.productId}-${item.variant}';
                          Provider.of<CartService>(
                            context,
                            listen: false,
                          ).removeItem(cartKey);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomSummary(CartService cartService, {bool isWeb = false}) {
    final selectedItemsList =
        cartService.items
            .where((item) => _selectedItems.contains(item.id))
            .toList();
    double selectedSubtotal = cartService.calculateTotalForItems(
      selectedItemsList,
    );
    double displayShipping =
        selectedItemsList.isEmpty ? 0.0 : cartService.shippingFee;
    double displayTotal = selectedSubtotal + displayShipping;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration:
          isWeb
              ? null
              : const BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 8,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isWeb) ...[
              const Text(
                'Tóm tắt đơn hàng',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Tạm tính:'),
                Text('${_formatPrice(selectedSubtotal)}₫'),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Phí vận chuyển:'),
                Text('${_formatPrice(displayShipping)}₫'),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Tổng cộng:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  '${_formatPrice(displayTotal)}₫',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    color: Colors.pink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                if (selectedItemsList.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Vui lòng chọn ít nhất 1 sản phẩm để thanh toán',
                      ),
                      backgroundColor: Colors.orange,
                    ),
                  );
                  return;
                }
                bool hasInvalidItem = false;
                for (var item in selectedItemsList) {
                  if (item.stock == 0 || item.quantity > item.stock) {
                    hasInvalidItem = true;
                    break;
                  }
                }
                if (hasInvalidItem) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Có sản phẩm hết hàng hoặc vượt tồn kho. Vui lòng kiểm tra lại!',
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }
                final auth = Provider.of<AuthService>(context, listen: false);
                if (!auth.isAuth) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  );
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (_) =>
                              CheckoutScreen(checkoutItems: selectedItemsList),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                backgroundColor: Colors.pink,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Tiến hành thanh toán',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuantityButton(IconData icon, VoidCallback? onPressed) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(4),
      ),
      child: InkWell(
        onTap: onPressed,
        child: Icon(
          icon,
          size: 16,
          color: onPressed == null ? Colors.grey[400] : Colors.black,
        ),
      ),
    );
  }

  void _showClearCartDialog(BuildContext context, CartService cartService) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Xóa giỏ hàng'),
            content: const Text(
              'Bạn có chắc chắn muốn xóa tất cả sản phẩm trong giỏ hàng?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Hủy'),
              ),
              TextButton(
                onPressed: () {
                  cartService.clearCart();
                  Navigator.pop(context);
                },
                child: const Text('Xóa', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
    );
  }

  void _showEditVariantBottomSheet(
    BuildContext context,
    CartItem item,
    CartService cartService,
  ) {
    Map<String, String> selectedAttributes = {};
    if (item.variant != 'Mặc định' && item.variant.isNotEmpty) {
      final parts = item.variant.split(',');
      for (var part in parts) {
        if (part.contains(':')) {
          final kv = part.split(':');
          selectedAttributes[kv[0].trim()] = kv[1].trim();
        }
      }
    }

    int currentQuantity = item.quantity;
    double activePrice = item.price;
    int activeStock = 0;
    String activeImage = item.imageUrl;

    final productDetailFuture = http.get(
      Uri.parse(
        '${ApiConstants.products.replaceAll(RegExp(r'/$'), '')}/${item.productId}/',
      ),
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (BuildContext modalContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: FutureBuilder<http.Response>(
                      future: productDetailFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Padding(
                            padding: EdgeInsets.all(32.0),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: Colors.red,
                              ),
                            ),
                          );
                        }
                        if (!snapshot.hasData ||
                            snapshot.data!.statusCode != 200) {
                          return const Padding(
                            padding: EdgeInsets.all(32.0),
                            child: Center(
                              child: Text('Không tải được thông tin phân loại'),
                            ),
                          );
                        }

                        final data = json.decode(
                          utf8.decode(snapshot.data!.bodyBytes),
                        );
                        final variants =
                            data['variants_detail'] as List<dynamic>? ?? [];

                        Map<String, Set<String>> availableAttributes = {};
                        for (var v in variants) {
                          final attrs =
                              v['attributes'] as Map<String, dynamic>? ?? {};
                          attrs.forEach((key, value) {
                            if (!availableAttributes.containsKey(key)) {
                              availableAttributes[key] = <String>{};
                            }
                            availableAttributes[key]!.add(value.toString());
                          });
                        }

                        bool checkVariantAvailable(String key, String value) {
                          Map<String, String> tempSelected = Map.from(
                            selectedAttributes,
                          );
                          tempSelected[key] = value;
                          for (var v in variants) {
                            final attrs =
                                v['attributes'] as Map<String, dynamic>? ?? {};
                            bool isMatch = true;
                            tempSelected.forEach((k, val) {
                              if (attrs[k] != val) isMatch = false;
                            });
                            if (isMatch) {
                              int stock = v['stock'] ?? 0;
                              if (stock > 0) return true;
                            }
                          }
                          return false;
                        }

                        activePrice = item.price;
                        activeStock = 0;
                        activeImage = item.imageUrl;

                        for (var v in variants) {
                          final attrs =
                              v['attributes'] as Map<String, dynamic>? ?? {};
                          bool isMatch = true;
                          selectedAttributes.forEach((k, val) {
                            if (attrs[k] != val) isMatch = false;
                          });

                          if (isMatch) {
                            activeStock = v['stock'] ?? 0;
                            activePrice =
                                double.tryParse(v['price'].toString()) ??
                                item.price;
                            if (v['image'] != null &&
                                v['image'].toString().isNotEmpty) {
                              activeImage = v['image'];
                            }
                            break;
                          }
                        }

                        return SingleChildScrollView(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.network(
                                      activeImage,
                                      width: 90,
                                      height: 90,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              Container(
                                                width: 90,
                                                height: 90,
                                                color: Colors.grey[200],
                                                child: const Icon(
                                                  Icons.image,
                                                  color: Colors.grey,
                                                ),
                                              ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${NumberFormat('#,###', 'vi_VN').format(activePrice)}₫',
                                          style: const TextStyle(
                                            color: Color(0xFFE50027),
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Kho: $activeStock',
                                          style: const TextStyle(
                                            color: Colors.grey,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.close,
                                      color: Colors.grey,
                                    ),
                                    onPressed: () => Navigator.pop(context),
                                  ),
                                ],
                              ),
                              const Divider(height: 32),

                              ...availableAttributes.entries.map((entry) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 16.0),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        entry.key,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Wrap(
                                        spacing: 12.0,
                                        runSpacing: 12.0,
                                        children:
                                            entry.value.map((value) {
                                              final isSelected =
                                                  selectedAttributes[entry
                                                      .key] ==
                                                  value;
                                              final isAvailable =
                                                  checkVariantAvailable(
                                                    entry.key,
                                                    value,
                                                  );

                                              return ChoiceChip(
                                                showCheckmark: false,
                                                label: Text(value),
                                                labelStyle: TextStyle(
                                                  color:
                                                      isSelected
                                                          ? const Color(
                                                            0xFFE50027,
                                                          )
                                                          : (isAvailable
                                                              ? Colors.black87
                                                              : Colors
                                                                  .grey[600]),
                                                ),
                                                selected: isSelected,
                                                selectedColor: const Color(
                                                  0xFFFDEBEB,
                                                ),
                                                backgroundColor:
                                                    isAvailable
                                                        ? Colors.grey[100]
                                                        : Colors.grey[300],
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                  side: BorderSide(
                                                    color:
                                                        isSelected
                                                            ? const Color(
                                                              0xFFE50027,
                                                            )
                                                            : Colors
                                                                .transparent,
                                                    width: 1,
                                                  ),
                                                ),
                                                onSelected: (bool selected) {
                                                  if (!isAvailable &&
                                                      !isSelected) {
                                                    return;
                                                  }
                                                  setModalState(() {
                                                    if (selected) {
                                                      selectedAttributes[entry
                                                              .key] =
                                                          value;
                                                      currentQuantity = 1;
                                                    }
                                                  });
                                                },
                                              );
                                            }).toList(),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),

                              const Divider(height: 32),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Số lượng',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      IconButton(
                                        onPressed:
                                            (currentQuantity > 1 &&
                                                    activeStock > 0)
                                                ? () {
                                                  setModalState(() {
                                                    currentQuantity--;
                                                  });
                                                }
                                                : null,
                                        icon: Icon(
                                          Icons.remove,
                                          color:
                                              (currentQuantity > 1 &&
                                                      activeStock > 0)
                                                  ? Colors.black
                                                  : Colors.grey[300],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                            color: Colors.grey[300]!,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        child: Text(
                                          activeStock == 0
                                              ? '0'
                                              : '$currentQuantity',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color:
                                                activeStock == 0
                                                    ? Colors.grey
                                                    : Colors.black,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        onPressed:
                                            (currentQuantity < activeStock &&
                                                    activeStock > 0)
                                                ? () {
                                                  setModalState(() {
                                                    currentQuantity++;
                                                  });
                                                }
                                                : null,
                                        icon: Icon(
                                          Icons.add,
                                          color:
                                              (currentQuantity < activeStock &&
                                                      activeStock > 0)
                                                  ? Colors.black
                                                  : Colors.grey[300],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, -5),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed:
                          activeStock > 0
                              ? () async {
                                String newVariantStr = selectedAttributes
                                    .entries
                                    .map((e) => '${e.key}: ${e.value}')
                                    .join(', ');
                                if (newVariantStr.isEmpty) {
                                  newVariantStr = 'Mặc định';
                                }
                                bool success = await cartService
                                    .updateCartItemVariant(
                                      item.id.toString(),
                                      newVariantStr,
                                      currentQuantity.toString(),
                                    );
                                if (context.mounted) {
                                  Navigator.pop(context);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        success
                                            ? 'Cập nhật thành công!'
                                            : 'Lỗi cập nhật!',
                                      ),
                                      backgroundColor:
                                          success ? Colors.green : Colors.red,
                                    ),
                                  );
                                }
                              }
                              : null,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 48),
                        backgroundColor:
                            activeStock > 0
                                ? const Color(0xFFE50027)
                                : Colors.grey[400],
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        activeStock > 0 ? 'Xác nhận' : 'Hết hàng',
                        style: TextStyle(
                          color:
                              activeStock > 0 ? Colors.white : Colors.grey[600],
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
