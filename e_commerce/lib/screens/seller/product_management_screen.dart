import 'package:e_commerce/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:e_commerce/services/product_service.dart';
import 'package:e_commerce/models/product.dart';
import 'package:intl/intl.dart';

// Đảm bảo bạn đã import đúng đường dẫn đến file AddProductScreen của bạn
import 'package:e_commerce/screens/seller/add_product_screen.dart';

class ProductManagementScreen extends StatefulWidget {
  const ProductManagementScreen({super.key});

  @override
  State<ProductManagementScreen> createState() =>
      _ProductManagementScreenState();
}

class _ProductManagementScreenState extends State<ProductManagementScreen> {
  late Future<List<Product>> _productsFuture;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final token = authService.currentUser?.token;

    if (token != null) {
      setState(() {
        _productsFuture = Provider.of<ProductService>(
          context,
          listen: false,
        ).fetchMyStoreProducts(token);
      });
    } else {
      print("❌ Lỗi: Không tìm thấy Token người dùng");
    }
  }

  String _formatPrice(double price) {
    return NumberFormat('#,###', 'vi_VN').format(price);
  }

  // Hàm hiển thị hộp thoại xác nhận xóa
  void _showDeleteDialog(Product product) {
    showDialog(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text(
              'Xóa sản phẩm',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            content: Text('Bạn có chắc chắn muốn xóa "${product.name}" không?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Hủy', style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () async {
                  Navigator.pop(dialogContext); // Đóng hộp thoại trước cho mượt

                  try {
                    final token =
                        Provider.of<AuthService>(
                          context,
                          listen: false,
                        ).currentUser?.token;

                    await Provider.of<ProductService>(
                      context,
                      listen: false,
                    ).deleteProduct(product.id, token!);

                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Đã xóa sản phẩm thành công!'),
                          backgroundColor: Colors.green,
                        ),
                      );
                      _loadProducts();
                    }
                  } catch (e) {
                    if (mounted) {
                      final errorMessage = e.toString().replaceAll(
                        'Exception: ',
                        '',
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Lỗi xóa sản phẩm: $errorMessage'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
                child: const Text('Xóa', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9), // Nền xám nhạt hiện đại
      appBar: AppBar(
        title: const Text(
          'Quản lý Sản phẩm',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: _loadProducts, // Kéo xuống để làm mới danh sách
        child: FutureBuilder<List<Product>>(
          future: _productsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 60,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Lỗi: ${snapshot.error}',
                      style: const TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _loadProducts,
                      child: const Text('Thử lại'),
                    ),
                  ],
                ),
              );
            }

            final products = snapshot.data ?? [];

            if (products.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.inventory_2_rounded,
                      size: 80,
                      color: Colors.grey[300],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Cửa hàng chưa có sản phẩm nào',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.add),
                      label: const Text('Thêm sản phẩm mới'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AddProductScreen(),
                          ),
                        );
                        _loadProducts();
                      },
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              physics:
                  const AlwaysScrollableScrollPhysics(), // Đảm bảo luôn cuộn được để Refresh
              itemCount: products.length,
              itemBuilder: (context, index) {
                final product = products[index];
                final inStock = product.stock > 0;

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Ảnh sản phẩm
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: 80,
                            height: 80,
                            color: Colors.grey[100],
                            child:
                                product.image.isNotEmpty
                                    ? Image.network(
                                      product.image[0],
                                      fit: BoxFit.contain,
                                      errorBuilder:
                                          (_, __, ___) => const Icon(
                                            Icons.image_not_supported,
                                            color: Colors.grey,
                                          ),
                                    )
                                    : const Icon(
                                      Icons.image_not_supported,
                                      color: Colors.grey,
                                    ),
                          ),
                        ),
                        const SizedBox(width: 16),

                        // Thông tin sản phẩm
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.black87,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${_formatPrice(product.price)}đ',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: Colors.redAccent,
                                ),
                              ),
                              const SizedBox(height: 8),
                              // Badge Tồn kho
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      inStock
                                          ? Colors.green[50]
                                          : Colors.red[50],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  inStock
                                      ? 'Kho: ${product.stock}'
                                      : 'Hết hàng',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color:
                                        inStock
                                            ? Colors.green[700]
                                            : Colors.red[700],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Nút thao tác (Sửa / Xóa)
                        Column(
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.edit_rounded,
                                color: Colors.blueAccent,
                              ),
                              tooltip: 'Chỉnh sửa',
                              onPressed: () async {
                                // Mở màn hình Sửa và làm mới danh sách khi quay lại
                                bool? updated = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder:
                                        (_) =>
                                            AddProductScreen(product: product),
                                  ),
                                );
                                if (updated == true) {
                                  _loadProducts(); // Tải lại danh sách
                                }
                              },
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: Colors.redAccent,
                              ),
                              tooltip: 'Xóa',
                              onPressed: () => _showDeleteDialog(product),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          // Điều hướng sang trang thêm sản phẩm và load lại dữ liệu sau khi thêm
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddProductScreen()),
          );
          _loadProducts();
        },
        backgroundColor: Theme.of(context).primaryColor,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Thêm mới',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
