import 'package:e_commerce/utils/responsive_layout.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'package:e_commerce/models/product.dart';
import 'package:e_commerce/services/product_service.dart';
import 'package:e_commerce/widgets/product_card.dart';
import 'package:e_commerce/screens/home/product_detail_screen.dart'; // Đổi đường dẫn nếu cần

class SearchScreen extends StatefulWidget {
  final String initialQuery;
  final String searchQuery;
  final int? categoryId;

  const SearchScreen({
    super.key,
    required this.initialQuery,
    this.searchQuery = '',
    this.categoryId,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  TextEditingController _searchController = TextEditingController();

  // --- BIẾN CHO PHÂN TRANG ---
  List<Product> _products = [];
  int _currentPage = 1;
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  final ScrollController _scrollController = ScrollController();

  String _selectedTab = 'Liên quan';
  bool _isPriceAscending = true;
  Timer? _debounce;
  double? _minPrice;
  double? _maxPrice;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery);
    _performSearch(widget.initialQuery);

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 100) {
        _loadMoreSearch();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  // Hàm gọi API
  Future<void> _performSearch(String query) async {
    String? sortBy;
    setState(() {
      _isLoading = true;
      _currentPage = 1;
      _products.clear();
      _hasMore = true;
    });
    if (_selectedTab == 'Mới nhất') sortBy = 'newest';
    if (_selectedTab == 'Bán chạy') sortBy = 'sales';
    if (_selectedTab == 'Giá') {
      sortBy = _isPriceAscending ? 'price_asc' : 'price_desc';
    }
    final results = await Provider.of<ProductService>(
      context,
      listen: false,
    ).fetchProducts(
      searchQuery: query,
      page: _currentPage,
      categoryId: widget.categoryId,
    );

    setState(() {
      _products = results;
      _isLoading = false;
      _hasMore = results.isNotEmpty;
    });
  }

  void _loadMoreSearch() async {
    if (_isLoadingMore || !_hasMore) return;
    setState(() => _isLoadingMore = true);

    _currentPage++;
    final results = await Provider.of<ProductService>(
      context,
      listen: false,
    ).fetchProducts(
      searchQuery: _searchController.text,
      page: _currentPage,
      categoryId: widget.categoryId,
    );

    setState(() {
      if (results.isEmpty) {
        _hasMore = false;
      } else {
        _products.addAll(results);
      }
      _isLoadingMore = false;
    });
  }

  // Hàm chống spam API (Debounce) khi gõ tìm từ mới trên trang này
  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _performSearch(query);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        title: Container(
          height: 40,
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(8),
          ),
          child: TextField(
            controller: _searchController,
            onChanged: _onSearchChanged, // Gõ đến đâu tìm đến đó (có debounce)
            autofocus: true, // Tự động bật bàn phím
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Tìm kiếm sản phẩm...',
              prefixIcon: Icon(Icons.search, color: Colors.grey[600], size: 20),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
              // Nút X để xóa nhanh chữ
              suffixIcon: IconButton(
                icon: const Icon(Icons.clear, size: 18),
                onPressed: () {
                  _searchController.clear();
                  _performSearch('');
                },
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          _buildFilterBar(),

          Divider(height: 1, color: Colors.grey[300]),

          // 🌟 DANH SÁCH KẾT QUẢ (Bọc trong Expanded)
          // 🌟 DANH SÁCH KẾT QUẢ (Đã thay thế FutureBuilder)
          Expanded(
            child:
                _isLoading
                    ? const Center(
                      child: CircularProgressIndicator(),
                    ) // Đang tải lần đầu
                    : _products.isEmpty
                    ? Center(
                      // Không có kết quả
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.search_off,
                            size: 80,
                            color: Colors.grey[300],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Không tìm thấy sản phẩm nào',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    )
                    : GridView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount:
                            ResponsiveLayout.isWeb(context)
                                ? 5
                                : (ResponsiveLayout.isTablet(context) ? 3 : 2),
                        childAspectRatio:
                            ResponsiveLayout.isWeb(context) ? 0.76 : 0.72,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                      ),
                      itemCount: _products.length,
                      itemBuilder: (context, index) {
                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (context) => ProductDetailScreen(
                                      product: _products[index],
                                    ),
                              ),
                            );
                          },
                          child: ProductCard(product: _products[index]),
                        );
                      },
                    ),
          ),

          // Hiển thị vòng xoay loading khi kéo xuống đáy
          if (_isLoadingMore)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16.0),
              child: Center(
                child: CircularProgressIndicator(color: Colors.pink),
              ),
            ),
        ],
      ),

      //
    );
  }

  Widget _buildFilterItem(
    String title,
    IconData icon,
    Color bgColor,
    Color activeColor,
  ) {
    final isSelected = _selectedTab == title;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTab = title;
        });
        _performSearch(_searchController.text);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? bgColor : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color:
                isSelected ? activeColor.withOpacity(0.5) : Colors.grey[300]!,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? activeColor : Colors.grey[600],
            ),
            const SizedBox(width: 4),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? activeColor : Colors.grey[800],
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Cập nhật nút Giá
  Widget _buildPriceSortButton() {
    bool isPriceTab = _selectedTab == 'Giá';
    return GestureDetector(
      onTap: () {
        setState(() {
          if (isPriceTab) {
            _isPriceAscending = !_isPriceAscending;
          } else {
            _selectedTab = 'Giá';
            _isPriceAscending = true;
          }
        });
        _performSearch(_searchController.text);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color:
              isPriceTab
                  ? const Color(0xFFEEF2FF)
                  : Colors.transparent, // Nền xanh nhạt khi chọn
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color:
                isPriceTab ? Colors.blue.withOpacity(0.5) : Colors.grey[300]!,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.swap_vert,
              size: 16,
              color: isPriceTab ? Colors.blue : Colors.grey[600],
            ),
            const SizedBox(width: 4),
            Text(
              'Giá',
              style: TextStyle(
                color: isPriceTab ? Colors.blue : Colors.grey[800],
                fontWeight: isPriceTab ? FontWeight.w600 : FontWeight.normal,
                fontSize: 13,
              ),
            ),
            const SizedBox(width: 2),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.arrow_drop_up,
                  size: 14,
                  color:
                      (isPriceTab && _isPriceAscending)
                          ? Colors.blue
                          : Colors.grey[400],
                ),
                Icon(
                  Icons.arrow_drop_down,
                  size: 14,
                  color:
                      (isPriceTab && !_isPriceAscending)
                          ? Colors.blue
                          : Colors.grey[400],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Cập nhật nút Lọc (Mở BottomSheet)
  Widget _buildFilterButton() {
    bool hasFilter = _minPrice != null || _maxPrice != null;
    return GestureDetector(
      onTap: () => _showFilterBottomSheet(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: hasFilter ? const Color(0xFFF3F4F6) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: hasFilter ? Colors.black87 : Colors.grey[300]!,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.filter_alt_outlined,
              size: 16,
              color: hasFilter ? Colors.black87 : Colors.grey[600],
            ),
            const SizedBox(width: 4),
            Text(
              'Lọc',
              style: TextStyle(
                color: hasFilter ? Colors.black87 : Colors.grey[800],
                fontWeight: hasFilter ? FontWeight.w600 : FontWeight.normal,
                fontSize: 13,
              ),
            ),
            // Hiển thị chấm đỏ nếu đang có bộ lọc
            if (hasFilter) ...[
              const SizedBox(width: 4),
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      color: Colors.white, // Màu nền cho thanh lọc
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildFilterItem(
            'Liên quan',
            Icons.format_list_bulleted,
            const Color(0xFFF3F4F6),
            Colors.black87,
          ),
          _buildFilterItem(
            'Bán chạy',
            Icons.local_fire_department,
            const Color(0xFFFEF2F2),
            Colors.red,
          ),
          _buildPriceSortButton(),
          _buildFilterButton(),

          // Mục Giá đặc biệt với mũi tên
        ],
      ),
    );
  }

  // Bảng BottomSheet nhập khoảng giá
  void _showFilterBottomSheet() {
    final minController = TextEditingController(
      text: _minPrice?.toStringAsFixed(0) ?? '',
    );
    final maxController = TextEditingController(
      text: _maxPrice?.toStringAsFixed(0) ?? '',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Khoảng Giá',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: minController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: 'TỐI THIỂU',
                        filled: true,
                        fillColor: Colors.grey[200],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text(' - '),
                  ),
                  Expanded(
                    child: TextField(
                      controller: maxController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: 'TỐI ĐA',
                        filled: true,
                        fillColor: Colors.grey[200],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _minPrice = null;
                          _maxPrice = null;
                        });
                        Navigator.pop(context);
                        _performSearch(_searchController.text);
                      },
                      child: const Text('Thiết lập lại'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.pink,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        setState(() {
                          _minPrice = double.tryParse(minController.text);
                          _maxPrice = double.tryParse(maxController.text);
                        });
                        Navigator.pop(context);
                        _performSearch(_searchController.text);
                      },
                      child: const Text('Áp dụng'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}
