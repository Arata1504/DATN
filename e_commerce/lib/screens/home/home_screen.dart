import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';
import 'package:e_commerce/screens/home/system_chat_widget.dart'; // Đã import SystemChatWidget của bạn
import 'package:e_commerce/services/auth_service.dart';
import 'package:e_commerce/screens/home/product_detail_screen.dart';
import 'package:e_commerce/screens/home/search_screen.dart';
import 'package:e_commerce/utils/api_constants.dart';
import 'package:e_commerce/utils/helpers.dart';
import 'package:e_commerce/utils/responsive_layout.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'dart:async';
import 'package:e_commerce/models/product.dart';
import 'package:e_commerce/services/product_service.dart';
import 'package:e_commerce/widgets/product_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Product> _products = [];
  int _currentPage = 1;
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  List<dynamic> _categories = [];
  bool _isLoadingCategories = true;
  int? _selectedCategoryId;
  final ScrollController _scrollController = ScrollController();

  Uint8List? _imageBytes;

  // 👉 THÊM BIẾN TRẠNG THÁI BẬT/TẮT CHAT
  bool _isChatOpen = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final productService = Provider.of<ProductService>(
        context,
        listen: false,
      );

      productService.setLoading(true);

      try {
        await _loadInitialProducts();
        await _fetchCategories();
      } finally {
        if (mounted) {
          productService.setLoading(false);
        }
      }
    });

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 200) {
        _loadMoreProducts();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchCategories() async {
    try {
      final url = '${ApiConstants.baseUrl}/categories/';

      final response = await http.get(
        Uri.parse(url),
        headers: {'Accept': 'application/json; charset=utf-8'},
      );

      if (response.statusCode == 200) {
        setState(() {
          _categories = json.decode(utf8.decode(response.bodyBytes));
          _isLoadingCategories = false;
        });
      } else {
        print('Lỗi server trả về mã: ${response.statusCode}');
        setState(() {
          _isLoadingCategories = false;
        });
      }
    } catch (e) {
      print('--- ❌ LỖI MẠNG/CODE: $e ---');
      setState(() {
        _isLoadingCategories = false;
      });
    }
  }

  Future<void> _loadInitialProducts() async {
    setState(() {
      _isLoading = true;
      _currentPage = 1;
      _products.clear();
      _hasMore = true;
    });
    try {
      final newProducts = await Provider.of<ProductService>(
        context,
        listen: false,
      ).fetchProducts(page: _currentPage, categoryId: _selectedCategoryId);
      setState(() {
        _products = newProducts;
        _hasMore = newProducts.isNotEmpty;
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMoreProducts() async {
    if (_isLoadingMore || !_hasMore) return;
    setState(() => _isLoadingMore = true);

    try {
      _currentPage++;
      final moreProducts = await Provider.of<ProductService>(
        context,
        listen: false,
      ).fetchProducts(page: _currentPage, categoryId: _selectedCategoryId);
      setState(() {
        if (moreProducts.isEmpty) {
          _hasMore = false;
        } else {
          _products.addAll(moreProducts);
        }
      });
    } finally {
      setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _refreshProducts() async {
    await _loadInitialProducts();
  }

  void _navigateToProductDetail(BuildContext context, Product product) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProductDetailScreen(product: product),
      ),
    );
  }

  IconData getIconForCategory(String categoryName) {
    switch (categoryName.toLowerCase()) {
      case 'điện tử':
        return Icons.smartphone;
      case 'thời trang':
        return Icons.checkroom;
      case 'gia dụng':
        return Icons.kitchen;
      case 'mỹ phẩm':
        return Icons.face;
      default:
        return Icons.category;
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final currentUser = authService.currentUser;
    final isWeb = ResponsiveLayout.isWeb(context);
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar:
          isWeb
              ? null
              : AppBar(
                backgroundColor: Colors.white,
                elevation: 0,
                automaticallyImplyLeading: false,
                title: Row(
                  children: [
                    Icon(Icons.location_on, color: Colors.grey[600], size: 20),
                    const SizedBox(width: 4),
                    const Text(
                      'Vietnam',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                actions: [
                  IconButton(
                    icon: const Icon(
                      Icons.notifications_none,
                      color: Colors.black,
                    ),
                    onPressed: () {},
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: Builder(
                      builder: (context) {
                        String homeAvatarUrl = Helpers.getCloudinaryAvatar(
                          currentUser?.avatarUrl,
                        );
                        return CircleAvatar(
                          radius: 16,
                          backgroundColor: Colors.teal[50],
                          backgroundImage:
                              _imageBytes != null
                                  ? MemoryImage(_imageBytes!)
                                  : (homeAvatarUrl.isNotEmpty
                                          ? NetworkImage(
                                            Uri.encodeFull(homeAvatarUrl),
                                          )
                                          : null)
                                      as ImageProvider?,
                          child:
                              (_imageBytes == null && homeAvatarUrl.isEmpty)
                                  ? const Icon(
                                    Icons.person,
                                    size: 18,
                                    color: Colors.teal,
                                  )
                                  : null,
                        );
                      },
                    ),
                  ),
                ],
              ),

      // 👉 BỌC BODY BẰNG STACK ĐỂ XẾP CHỒNG GIAO DIỆN CHAT LÊN
      body: Stack(
        children: [
          // 1. GIAO DIỆN TRANG CHỦ (Danh sách sản phẩm)
          RefreshIndicator(
            onRefresh: _refreshProducts,
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  // THANH TÌM KIẾM
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isWeb ? 0 : 16,
                      vertical: 16,
                    ),
                    color: isWeb ? Colors.transparent : Colors.white,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[200]!),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.02),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: TextField(
                        textInputAction: TextInputAction.search,
                        onSubmitted: (value) {
                          if (value.trim().isNotEmpty) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (context) => SearchScreen(
                                      searchQuery: value,
                                      initialQuery: value,
                                      categoryId: null,
                                    ),
                              ),
                            );
                          }
                        },
                        decoration: InputDecoration(
                          hintText:
                              'Tìm kiếm sản phẩm, thương hiệu mong muốn...',
                          prefixIcon: Icon(
                            Icons.search,
                            color: Colors.grey[600],
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // BANNER KHUYẾN MÃI
                  Container(
                    margin: EdgeInsets.symmetric(horizontal: isWeb ? 0 : 16),
                    height: isWeb ? 280 : 180,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(isWeb ? 12 : 16),
                      gradient: LinearGradient(
                        colors: [Colors.teal[400]!, Colors.blue[500]!],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          left: isWeb ? 50 : 20,
                          top: isWeb ? 60 : 30,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Siêu Hội Mua Sắm C2C',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: isWeb ? 36 : 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Ưu đãi giảm giá lên đến 50% cho toàn bộ mặt hàng',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: isWeb ? 18 : 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // DANH MỤC SẢN PHẨM
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(isWeb ? 12 : 0),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: _buildCategorySection(),
                  ),

                  const SizedBox(height: 16),

                  // GRID SẢN PHẨM GỢI Ý
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(isWeb ? 12 : 0),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Gợi ý hôm nay',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),

                        if (_isLoading)
                          const Center(child: CircularProgressIndicator())
                        else if (_products.isEmpty)
                          const Center(child: Text("Chưa có sản phẩm nào"))
                        else
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount:
                                      isWeb
                                          ? 5
                                          : (ResponsiveLayout.isTablet(context)
                                              ? 3
                                              : 2),
                                  childAspectRatio: isWeb ? 0.76 : 0.72,
                                  crossAxisSpacing: 14,
                                  mainAxisSpacing: 14,
                                ),
                            itemCount: _products.length,
                            itemBuilder: (context, index) {
                              return GestureDetector(
                                onTap:
                                    () => _navigateToProductDetail(
                                      context,
                                      _products[index],
                                    ),
                                child: ProductCard(product: _products[index]),
                              );
                            },
                          ),

                        if (_isLoadingMore)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 👉 2. KHUNG CHAT NỔI (Chỉ hiện ra khi bấm nút)
          if (_isChatOpen)
            Positioned(
              bottom: 80, // Nằm trên nút FloatingActionButton
              right: 16, // Cách lề phải 16px
              child: SystemChatWidget(
                onClose: () {
                  setState(() {
                    _isChatOpen = false; // Tắt chat khi bấm dấu X
                  });
                },
              ),
            ),
        ],
      ),

      // 👉 ĐỔI NÚT CHUYỂN TRANG THÀNH NÚT BẬT TẮT CHAT
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.green.shade700,
        onPressed: () {
          setState(() {
            _isChatOpen = !_isChatOpen;
          });
        },
        child: Icon(
          _isChatOpen ? Icons.close : Icons.support_agent_rounded,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildCategorySection() {
    if (_isLoadingCategories) {
      return const SizedBox(
        height: 100,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_categories.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 110,
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          dragDevices: {
            PointerDeviceKind.touch,
            PointerDeviceKind.mouse,
            PointerDeviceKind.trackpad,
          },
        ),
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: _categories.length,
          itemBuilder: (context, index) {
            final category = _categories[index];

            String? iconUrl = category['icon']?.toString();
            if (iconUrl != null) {
              String fileName = iconUrl.split('/').last;
              iconUrl =
                  'https://res.cloudinary.com/ditenqkxk/image/upload/$fileName';
            }

            return Container(
              width: 75,
              margin: const EdgeInsets.only(right: 16),
              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (context) => SearchScreen(
                            initialQuery: '',
                            searchQuery: '',
                            categoryId: category['id'],
                          ),
                    ),
                  );
                },
                child: Column(
                  children: [
                    Container(
                      height: 52,
                      width: 52,
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.grey[100]!),
                      ),
                      child:
                          (iconUrl != null && iconUrl.startsWith('http'))
                              ? ClipOval(
                                child: Image.network(
                                  iconUrl,
                                  fit: BoxFit.cover,
                                ),
                              )
                              : Icon(
                                getIconForCategory(category['name'] ?? ''),
                                color: Colors.teal,
                                size: 26,
                              ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      category['name'] ?? '',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
