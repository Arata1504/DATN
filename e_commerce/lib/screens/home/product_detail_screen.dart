import 'package:e_commerce/models/cart.dart';
import 'package:e_commerce/models/review.dart';
import 'package:e_commerce/screens/user/user_chat_detail_screen.dart';
import 'package:e_commerce/services/auth_service.dart';
import 'package:e_commerce/services/chat_service.dart';
import 'package:e_commerce/services/review_service.dart';
import 'package:e_commerce/utils/helpers.dart';
import 'package:e_commerce/utils/responsive_layout.dart'; // 👉 Nhớ import file này
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:e_commerce/models/product.dart';
import 'package:e_commerce/services/cart_service.dart';
import 'package:e_commerce/screens/cart/checkout_screen.dart';
import 'package:flutter/gestures.dart';

class ProductDetailScreen extends StatefulWidget {
  final Product product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _quantity = 1;
  int _selectedReviewTab = 0;

  String? _currentVariantImage;
  double? _currentPrice;
  int? _currentStock;
  late Future<List<Review>> _reviewsFuture;

  double get salePrice {
    double discount = widget.product.discount.toDouble();
    return widget.product.price * (1 - (discount / 100));
  }

  void _showVariantModal({String? actionName, VoidCallback? onSuccess}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            // Truyền tiếp xuống dưới
            return _buildVariantSelectionModal(
              setModalState,
              actionName,
              onSuccess,
            );
          },
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    _currentPrice = widget.product.price;
    _currentStock = widget.product.stock;
    _reviewsFuture = ReviewService().fetchReviews(widget.product.id);
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final isWeb = ResponsiveLayout.isWeb(context);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      // 🌟 ĐIỀU CHỈNH 1: Bật AppBar cơ bản cho Web để có nút Back
      appBar:
          isWeb
              ? AppBar(
                backgroundColor: Colors.white,
                elevation: 1,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.black),
                  onPressed: () => Navigator.pop(context),
                ),
                title: const Text(
                  'Chi tiết sản phẩm',
                  style: TextStyle(color: Colors.black),
                ),
              )
              : null,

      // 🌟 ĐIỀU CHỈNH 2: Gọi Layout tương ứng
      body: isWeb ? _buildWebLayout(product) : _buildMobileLayout(product),

      // 🌟 ĐIỀU CHỈNH 3: Chỉ ghim nút ở đáy trên Mobile
      bottomNavigationBar:
          isWeb ? null : _buildBottomBar(product, isWeb: false),
    );
  }

  // =========================================================
  // 1. LAYOUT CHO MOBILE (Giữ nguyên cấu trúc Slivers cũ)
  // =========================================================
  Widget _buildMobileLayout(Product product) {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 380,
          collapsedHeight: 70,
          floating: false,
          pinned: true,
          backgroundColor: Colors.white,
          leading: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.9),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.black),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          flexibleSpace: FlexibleSpaceBar(
            background: _ProductImageSection(images: product.image),
          ),
        ),
        SliverToBoxAdapter(
          child: Container(
            color: Colors.white,
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTitleAndPrice(product),
                const SizedBox(height: 16),
                const Divider(thickness: 1, color: Colors.black12),
                const SizedBox(height: 16),
                _buildSelectedVariants(),
                const SizedBox(height: 16),
                _buildShippingInfo(),
                const SizedBox(height: 16),
                _buildStoreSection(),
                const SizedBox(height: 24),
                const Divider(thickness: 1, color: Colors.black12),
                const SizedBox(height: 16),
                _buildDescriptionAndSpecs(product),
                _buildReviewSection(),
                const SizedBox(height: 100),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // =========================================================
  // 2. LAYOUT CHO WEB (Chia 2 cột)
  // =========================================================
  Widget _buildWebLayout(Product product) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // HÀNG TRÊN: Ảnh (Trái) - Chi tiết & Mua hàng (Phải)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // CỘT TRÁI: Thư viện ảnh
                  Expanded(
                    flex: 4,
                    child: Container(
                      height: 500,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: _ProductImageSection(images: product.image),
                      ),
                    ),
                  ),
                  const SizedBox(width: 32),
                  // CỘT PHẢI: Thông tin và Nút thao tác
                  Expanded(
                    flex: 6,
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.03),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildTitleAndPrice(product),
                          const SizedBox(height: 16),
                          const Divider(),
                          const SizedBox(height: 16),
                          _buildSelectedVariants(),
                          const SizedBox(height: 16),
                          _buildShippingInfo(),
                          const SizedBox(height: 24),
                          // 👉 Tích hợp nút Mua Hàng trực tiếp vào cột phải
                          _buildBottomBar(product, isWeb: true),
                          const SizedBox(height: 24),
                          const Divider(),
                          const SizedBox(height: 16),
                          _buildStoreSection(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // HÀNG DƯỚI: Mô tả & Đánh giá
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 7,
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDescriptionAndSpecs(product),
                          const SizedBox(height: 32),
                          const Divider(),
                          _buildReviewSection(),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 24),
                  // Có thể chèn Sản phẩm gợi ý ở Cột phải phía dưới
                  Expanded(flex: 3, child: Container()),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // CÁC WIDGET DÙNG CHUNG (Tách ra để tái sử dụng)
  // =========================================================

  Widget _buildTitleAndPrice(Product product) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          product.name,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              '${Helpers.formatPrice(salePrice)}₫',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            const SizedBox(width: 12),
            if (product.discount > 0) ...[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${Helpers.formatPrice(product.price)}₫',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '-${product.discount}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(Icons.star, color: Colors.amber, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    '${product.rating}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '(${product.reviewCount} đánh giá)',
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
            const Spacer(),
            Text(
              "Đã bán ${product.soldCount}",
              style: TextStyle(
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDescriptionAndSpecs(Product product) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Mô tả sản phẩm',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Text(
          product.description.isEmpty
              ? "Đang cập nhật mô tả..."
              : product.description,
          style: TextStyle(fontSize: 15, color: Colors.grey[700], height: 1.6),
        ),
        const SizedBox(height: 24),
        if (product.specifications.isNotEmpty) ...[
          const Text(
            'Thông số kỹ thuật',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _buildSpecTable(product.specifications),
        ],
      ],
    );
  }

  final Map<String, String> _selectedAttributes = {};

  Widget _buildSelectedVariants() {
    final availableAttrs = widget.product.attributes ?? {};
    final bool hasVariants = availableAttrs.isNotEmpty;

    if (!hasVariants) {
      return const SizedBox.shrink();
    }

    String selectedText = 'Vui lòng chọn phân loại hàng';
    if (_selectedAttributes.isNotEmpty) {
      selectedText =
          'Đã chọn: ${_selectedAttributes.entries.map((e) => e.value).join(', ')}';
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.green[100]!),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle, color: Colors.green[700], size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              selectedText,
              style: TextStyle(color: Colors.green[800], fontSize: 14),
            ),
          ),
          TextButton(
            onPressed: _showVariantModal,
            child: const Text(
              'Thay đổi',
              style: TextStyle(
                color: Colors.blue,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVariantSelectionModal(
    StateSetter setModalState,
    String? actionName,
    VoidCallback? onSuccess,
  ) {
    final Map<String, List<String>> availableAttributes =
        widget.product.attributes ?? {};

    bool checkVariantAvailable(String key, String value) {
      Map<String, String> tempSelected = Map.from(_selectedAttributes);
      tempSelected[key] = value;

      for (var v in widget.product.variants) {
        bool isMatch = true;
        tempSelected.forEach((k, val) {
          if (v.attributes[k] != val) isMatch = false;
        });
        if (isMatch) return v.stock > 0;
      }
      return false;
    }

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[200]!),
                    image: DecorationImage(
                      image: NetworkImage(
                        Helpers.getCloudinaryUrl(
                          // 👈 Bọc từ đây
                          _currentVariantImage ??
                              (widget.product.image.isNotEmpty
                                  ? widget.product.image[0]
                                  : ''),
                        ),
                      ),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 10),
                      Text(
                        '${Helpers.formatPrice(_currentPrice ?? widget.product.price)}₫',
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Kho: $_currentStock',
                        style: TextStyle(color: Colors.grey[600], fontSize: 14),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.grey),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: Colors.black12),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children:
                    availableAttributes.entries.map((entry) {
                      final attrName = entry.key;
                      final attrValues = entry.value;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            attrName,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children:
                                attrValues.map((val) {
                                  final isSelected =
                                      _selectedAttributes[attrName] == val;
                                  final isAvailable = checkVariantAvailable(
                                    attrName,
                                    val,
                                  );

                                  return ChoiceChip(
                                    label: Text(val),
                                    selected: isSelected,
                                    showCheckmark: false,
                                    selectedColor: const Color(0xFFFDEBEB),
                                    backgroundColor:
                                        isAvailable
                                            ? Colors.grey[100]
                                            : Colors.grey[200],
                                    labelStyle: TextStyle(
                                      color:
                                          isSelected
                                              ? Colors.red
                                              : (isAvailable
                                                  ? Colors.black87
                                                  : Colors.grey[400]),
                                      fontWeight:
                                          isSelected
                                              ? FontWeight.w600
                                              : FontWeight.normal,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      side: BorderSide(
                                        color:
                                            isSelected
                                                ? Colors.red
                                                : Colors.transparent,
                                        width: 1.5,
                                      ),
                                    ),
                                    onSelected: (bool selected) {
                                      if (!isAvailable && !isSelected) return;

                                      setModalState(() {
                                        if (selected) {
                                          _selectedAttributes[attrName] = val;
                                          _quantity = 1;
                                        }

                                        bool foundMatch = false;
                                        if (_selectedAttributes.length ==
                                            availableAttributes.length) {
                                          for (var v
                                              in widget.product.variants) {
                                            bool isMatch = true;
                                            for (var key
                                                in _selectedAttributes.keys) {
                                              if (v.attributes[key] !=
                                                  _selectedAttributes[key]) {
                                                isMatch = false;
                                                break;
                                              }
                                            }
                                            if (isMatch) {
                                              _currentStock = v.stock;
                                              _currentVariantImage = v.image;
                                              setState(
                                                () => _currentPrice = v.price,
                                              );
                                              foundMatch = true;
                                              break;
                                            }
                                          }
                                        }

                                        if (!foundMatch) {
                                          _currentStock = widget.product.stock;
                                          _currentVariantImage = null;
                                          setState(
                                            () =>
                                                _currentPrice =
                                                    widget.product.price,
                                          );
                                        }
                                      });
                                      setState(() {});
                                    },
                                  );
                                }).toList(),
                          ),
                          const SizedBox(height: 20),
                        ],
                      );
                    }).toList(),
              ),
            ),
          ),
          const Divider(height: 1, thickness: 1, color: Colors.black12),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Số lượng',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                Container(
                  height: 35,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 35),
                        icon: Icon(
                          Icons.remove,
                          size: 18,
                          color: _quantity > 1 ? Colors.black : Colors.grey,
                        ),
                        onPressed:
                            _quantity > 1
                                ? () {
                                  setModalState(() => _quantity--);
                                  setState(() {});
                                }
                                : null,
                      ),
                      Container(
                        width: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          border: Border.symmetric(
                            vertical: BorderSide(color: Colors.grey[300]!),
                          ),
                        ),
                        child: Text(
                          '$_quantity',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 35),
                        icon: Icon(
                          Icons.add,
                          size: 18,
                          color:
                              (_currentStock != null &&
                                      _quantity < _currentStock!)
                                  ? Colors.black
                                  : Colors.grey,
                        ),
                        onPressed:
                            (_currentStock != null &&
                                    _quantity < _currentStock!)
                                ? () {
                                  setModalState(() => _quantity++);
                                  setState(() {});
                                }
                                : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: ElevatedButton(
              onPressed: () {
                if (_selectedAttributes.length < availableAttributes.length) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Vui lòng chọn đầy đủ phân loại hàng!'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                  return;
                }
                if (_currentStock == 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Sản phẩm đã hết hàng!'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                Navigator.pop(context);
                if (onSuccess != null) {
                  onSuccess();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE50914),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                actionName ?? 'Xác nhận',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShippingInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.local_shipping_outlined, color: Colors.blue[700]),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Giao hàng nhanh',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                Text(
                  'Miễn phí vận chuyển cho đơn từ 300K',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
                ),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[500]),
        ],
      ),
    );
  }

  Widget _buildStoreSection() {
    final product = widget.product;
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child:
                    product.storeAvatar.isNotEmpty
                        ? Image.network(
                          product.storeAvatar,
                          fit: BoxFit.cover,
                          errorBuilder:
                              (_, __, ___) => const Icon(
                                Icons.store,
                                color: Colors.grey,
                                size: 30,
                              ),
                        )
                        : const Icon(Icons.store, color: Colors.grey, size: 30),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.storeName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "4.9 ★ (10k+ đánh giá)",
                    style: TextStyle(color: Colors.amber[700], fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        product.storeAddress,
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              children: [
                Container(
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.pink.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: TextButton.icon(
                    onPressed: () {},
                    icon: const Icon(
                      Icons.storefront_outlined,
                      size: 14,
                      color: Colors.pink,
                    ),
                    label: const Text(
                      "Xem shop",
                      style: TextStyle(
                        color: Colors.pink,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: TextButton.icon(
                    onPressed: () async {
                      final authService = Provider.of<AuthService>(
                        context,
                        listen: false,
                      );
                      final chatService = Provider.of<ChatService>(
                        context,
                        listen: false,
                      );
                      final user = authService.currentUser;

                      if (user == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Vui lòng đăng nhập để nhắn tin!'),
                            backgroundColor: Colors.orange,
                          ),
                        );
                        return;
                      }

                      // Hiển thị loading mờ mờ trong lúc chờ API tạo phòng chat
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Đang kết nối tới cửa hàng...'),
                          duration: Duration(seconds: 1),
                        ),
                      );

                      // Gọi API lấy hoặc tạo phòng chat dựa trên storeId của sản phẩm
                      final chat = await chatService.getOrCreateChatWithStore(
                        product.storeId.toString(),
                      );

                      if (chat != null && context.mounted) {
                        // Thành công -> Chuyển sang màn hình ChatDetail
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (context) => UserChatDetailScreen(chat: chat),
                          ),
                        );
                      } else if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Không thể kết nối. Vui lòng thử lại!',
                            ),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    },
                    icon: const Icon(
                      Icons.message_outlined,
                      size: 14,
                      color: Colors.blue,
                    ),
                    label: const Text(
                      "Nhắn tin",
                      style: TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSpecTable(Map<String, dynamic> specs) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children:
            specs.entries.map((e) {
              final isLast = e.key == specs.entries.last.key;
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    bottom:
                        isLast
                            ? BorderSide.none
                            : BorderSide(color: Colors.grey[200]!),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        e.key,
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        e.value.toString(),
                        style: const TextStyle(
                          color: Colors.black87,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
      ),
    );
  }

  Widget _buildReviewSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        const Text(
          'Đánh giá sản phẩm',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.amber[50],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Column(
                children: [
                  Text(
                    '${widget.product.rating}',
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.amber,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _SimpleRatingBar(rating: widget.product.rating),
                  const SizedBox(height: 4),
                  Text(
                    '${widget.product.reviewCount} đánh giá',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  children:
                      widget.product.ratingBreakdown.map((stat) {
                        double percentage =
                            (stat['percentage'] as num).toDouble();
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              Text(
                                '${stat['stars']} sao',
                                style: const TextStyle(fontSize: 12),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Stack(
                                  children: [
                                    Container(
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: Colors.grey[200],
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                    ),
                                    LayoutBuilder(
                                      builder: (context, constraints) {
                                        return Container(
                                          height: 6,
                                          width:
                                              constraints.maxWidth * percentage,
                                          decoration: BoxDecoration(
                                            color: Colors.amber,
                                            borderRadius: BorderRadius.circular(
                                              3,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${stat['count']}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 40,
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              dragDevices: {
                PointerDeviceKind.touch,
                PointerDeviceKind.mouse,
                PointerDeviceKind.trackpad,
              },
            ),
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _buildReviewTab('Tất cả', 0),
                _buildReviewTab('5 sao', 1),
                _buildReviewTab('4 sao', 2),
                _buildReviewTab('3 sao', 3),
                _buildReviewTab('2 sao', 4),
                _buildReviewTab('1 sao', 5),
                _buildReviewTab('Có hình ảnh', 6),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<Review>>(
          future: _reviewsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Text(
                    'Chưa có đánh giá nào.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              );
            }

            final realReviews = snapshot.data!;
            return Column(
              children:
                  realReviews.map((review) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ClipOval(
                                child: Image.network(
                                  review.userAvatar,
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover,
                                  errorBuilder:
                                      (_, __, ___) => Container(
                                        width: 40,
                                        height: 40,
                                        color: Colors.grey[200],
                                        child: const Icon(
                                          Icons.person,
                                          color: Colors.grey,
                                        ),
                                      ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      review.userName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    _SimpleRatingBar(
                                      rating: review.rating.toDouble(),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                DateFormat(
                                  'dd/MM/yyyy',
                                ).format(review.createdAt),
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (review.variant.isNotEmpty)
                            Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                'Phân loại hàng: ${review.variant}',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          Text(
                            review.comment,
                            style: const TextStyle(fontSize: 14, height: 1.5),
                          ),
                          if (review.images.isNotEmpty)
                            const SizedBox(height: 12),
                          if (review.images.isNotEmpty)
                            SizedBox(
                              height: 80,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: review.images.length,
                                itemBuilder: (context, index) {
                                  return Container(
                                    margin: const EdgeInsets.only(right: 8),
                                    width: 80,
                                    height: 80,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(8),
                                      image: DecorationImage(
                                        image: NetworkImage(
                                          Helpers.getCloudinaryUrl(
                                            review.images[index],
                                          ),
                                        ),
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    );
                  }).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildReviewTab(String text, int index) {
    final isSelected = _selectedReviewTab == index;
    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(text),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _selectedReviewTab = selected ? index : 0;
            int? ratingFilter;
            bool? hasImageFilter;
            if (_selectedReviewTab >= 1 && _selectedReviewTab <= 5) {
              ratingFilter = 6 - _selectedReviewTab;
            } else if (_selectedReviewTab == 6)
              // ignore: curly_braces_in_flow_control_structures
              hasImageFilter = true;
            _reviewsFuture = ReviewService().fetchReviews(
              widget.product.id,
              rating: ratingFilter,
              hasImage: hasImageFilter,
            );
          });
        },
        selectedColor: Colors.blue.withOpacity(0.2),
        backgroundColor: Colors.grey[100],
        labelStyle: TextStyle(
          color: isSelected ? Colors.blue : Colors.grey[700],
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isSelected ? Colors.blue : Colors.grey[300]!,
            width: isSelected ? 1.5 : 1,
          ),
        ),
      ),
    );
  }

  void _performAddToCart() {
    if (_currentStock != null && _currentStock == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sản phẩm này đã hết hàng!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    String selectedVariant = 'Mặc định';
    if (widget.product.attributes?.isNotEmpty == true) {
      selectedVariant = _selectedAttributes.entries
          .map((e) => "${e.key}: ${e.value}")
          .join(", ");
    }
    Provider.of<CartService>(
      context,
      listen: false,
    ).addItem(widget.product, quantity: _quantity, variant: selectedVariant);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã thêm ${widget.product.name} vào giỏ!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  // 👉 HÀM 2: XỬ LÝ MUA NGAY
  void _performBuyNow() {
    if (_currentStock != null && _currentStock == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sản phẩm này đã hết hàng!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    String selectedVariant = 'Mặc định';
    if (widget.product.attributes?.isNotEmpty == true) {
      selectedVariant = _selectedAttributes.entries
          .map((e) => "${e.key}: ${e.value}")
          .join(", ");
    }
    Provider.of<CartService>(
      context,
      listen: false,
    ).addItem(widget.product, quantity: _quantity, variant: selectedVariant);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) => CheckoutScreen(
              checkoutItems: [
                CartItem(
                  id: 'buy_now_${widget.product.id}',
                  storeId: widget.product.storeId,
                  storeName: widget.product.storeName,
                  storeAddress: widget.product.storeAddress,
                  productId: widget.product.id.toString(),
                  productName: widget.product.name,
                  price: _currentPrice ?? widget.product.price,
                  quantity: _quantity,
                  imageUrl:
                      _currentVariantImage ??
                      (widget.product.image.isNotEmpty
                          ? widget.product.image[0]
                          : ''),
                  variant: selectedVariant,
                ),
              ],
            ),
      ),
    );
  }

  // 👉 THAY ĐỔI: Dùng biến isWeb để xóa phần bóng đổ/viền nếu nút Mua Hàng đang đặt trực tiếp trên Layout Web
  Widget _buildBottomBar(Product product, {required bool isWeb}) {
    final availableAttributes = product.attributes ?? {};
    final bool hasVariants = availableAttributes.isNotEmpty;

    return Container(
      height: isWeb ? null : 90,
      padding: EdgeInsets.symmetric(
        horizontal: isWeb ? 0 : 20,
        vertical: isWeb ? 0 : 12,
      ),
      decoration:
          isWeb
              ? null
              : BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 20,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton(
              onPressed: () {
                if (hasVariants &&
                    _selectedAttributes.length < availableAttributes.length) {
                  _showVariantModal(
                    actionName: 'Thêm vào giỏ',
                    onSuccess: _performAddToCart,
                  );
                  return;
                }
                if (_currentStock != null && _currentStock == 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Sản phẩm này đã hết hàng!'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                String selectedVariant = 'Mặc định';
                if (hasVariants) {
                  selectedVariant = _selectedAttributes.entries
                      .map((e) => "${e.key}: ${e.value}")
                      .join(", ");
                }

                Provider.of<CartService>(context, listen: false).addItem(
                  product,
                  quantity: _quantity,
                  variant: selectedVariant,
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Đã thêm ${product.name} vào giỏ!'),
                    backgroundColor: Colors.green,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.pink,
                side: const BorderSide(color: Colors.pink, width: 2),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shopping_cart_outlined, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Thêm vào giỏ',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: () {
                if (hasVariants &&
                    _selectedAttributes.length < availableAttributes.length) {
                  _showVariantModal(
                    actionName: 'Mua ngay',
                    onSuccess: _performBuyNow,
                  );
                  return;
                }
                if (_currentStock != null && _currentStock == 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Sản phẩm này đã hết hàng!'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                String selectedVariant = 'Mặc định';
                if (hasVariants) {
                  selectedVariant = _selectedAttributes.entries
                      .map((e) => "${e.key}: ${e.value}")
                      .join(", ");
                }

                Provider.of<CartService>(context, listen: false).addItem(
                  product,
                  quantity: _quantity,
                  variant: selectedVariant,
                );
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (context) => CheckoutScreen(
                          checkoutItems: [
                            CartItem(
                              id: 'buy_now_${product.id}',
                              storeId: product.storeId,
                              storeName: product.storeName,
                              storeAddress: product.storeAddress,
                              productId: product.id.toString(),
                              productName: product.name,
                              price: _currentPrice ?? product.price,
                              quantity: _quantity,
                              imageUrl:
                                  _currentVariantImage ??
                                  (product.image.isNotEmpty
                                      ? product.image[0]
                                      : ''),
                              variant: selectedVariant,
                            ),
                          ],
                        ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.pink,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 3,
              ),
              child: const Text(
                'Mua ngay',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------
// WIDGET ẢNH SẢN PHẨM (Giữ nguyên)
// ---------------------------------------------------------
class _ProductImageSection extends StatefulWidget {
  final List<String> images;
  const _ProductImageSection({required this.images});

  @override
  State<_ProductImageSection> createState() => _ProductImageSectionState();
}

class _ProductImageSectionState extends State<_ProductImageSection> {
  final PageController _pageController = PageController();
  int _selectedPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _pageController,
            scrollBehavior: ScrollConfiguration.of(context).copyWith(
              dragDevices: {
                PointerDeviceKind.touch,
                PointerDeviceKind.mouse,
                PointerDeviceKind.trackpad,
              },
            ),
            itemCount: widget.images.isEmpty ? 1 : widget.images.length,
            onPageChanged: (val) => setState(() => _selectedPage = val),
            itemBuilder: (context, index) {
              if (widget.images.isEmpty) {
                return Container(
                  color: Colors.grey[100],
                  child: const Center(
                    child: Icon(Icons.image, size: 80, color: Colors.grey),
                  ),
                );
              }
              return Container(
                color: Colors.grey[100],
                width: double.infinity,
                height: double.infinity,
                child: Image.network(
                  Helpers.getCloudinaryUrl(widget.images[index]),
                  fit: BoxFit.contain,
                  errorBuilder:
                      (_, __, ___) => const Center(
                        child: Icon(
                          Icons.broken_image,
                          size: 50,
                          color: Colors.grey,
                        ),
                      ),
                ),
              );
            },
          ),
          if (widget.images.length > 1)
            Positioned(
              bottom: 30,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  widget.images.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _selectedPage == index ? 20 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color:
                          _selectedPage == index ? Colors.pink : Colors.white,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.black26, width: 0.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SimpleRatingBar extends StatelessWidget {
  final double rating;
  const _SimpleRatingBar({required this.rating});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        if (index < rating.floor()) {
          return const Icon(Icons.star, color: Colors.amber, size: 18);
        } else if (index < rating && rating % 1 != 0)
          // ignore: curly_braces_in_flow_control_structures
          return const Icon(Icons.star_half, color: Colors.amber, size: 18);
        else
          // ignore: curly_braces_in_flow_control_structures
          return const Icon(Icons.star_border, color: Colors.amber, size: 18);
      }),
    );
  }
}
