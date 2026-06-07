import 'package:e_commerce/models/order.dart';
import 'package:e_commerce/screens/seller/voucher_management_screen.dart';
import 'package:e_commerce/services/auth_service.dart';
import 'package:e_commerce/services/order_service.dart';
import 'package:e_commerce/services/voucher_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:e_commerce/services/product_service.dart';

// 👉 IMPORT THÊM CÁC TRANG CẦN CHUYỂN HƯỚNG TỚI
import 'package:e_commerce/screens/seller/seller_analytics_screen.dart';
import 'package:e_commerce/screens/seller/order_management_screen.dart';
import 'package:e_commerce/screens/seller/product_management_screen.dart';
import 'package:e_commerce/screens/seller/add_product_screen.dart';

class SellerDashboard extends StatefulWidget {
  const SellerDashboard({super.key});

  @override
  State<SellerDashboard> createState() => _SellerDashboardState();
}

class _SellerDashboardState extends State<SellerDashboard> {
  bool _isLoading = true;
  int _totalProducts = 0;
  int _totalOrders = 0;
  int _pendingOrders = 0;
  double _totalRevenue = 0;
  int _totalVouchers = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  // Tải danh sách sản phẩm bằng Future thay vì Stream
  Future<void> _loadData() async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final token = authService.currentUser?.token;

      if (token == null) throw Exception("Chưa đăng nhập");

      // Khai báo VoucherService
      final voucherProvider = Provider.of<VoucherService>(
        context,
        listen: false,
      );

      final results = await Future.wait([
        Provider.of<ProductService>(
          context,
          listen: false,
        ).fetchMyStoreProducts(token),
        Provider.of<OrderService>(
          context,
          listen: false,
        ).fetchSellerOrders(token),
        voucherProvider.fetchMyVouchers(token),
      ]);

      // Bóc tách kết quả
      final myProducts = results[0] as List;
      final myOrders = results[1] as List<Order>;

      // Tính toán thống kê
      int pending =
          myOrders
              .where((o) => o.status == 'pending' || o.status == 'processing')
              .length;
      double revenue = _calculateTotalRevenue(myOrders);

      if (mounted) {
        setState(() {
          _totalProducts = myProducts.length;
          _totalOrders = myOrders.length;
          _pendingOrders = pending;
          _totalRevenue = revenue;
          _totalVouchers = voucherProvider.vouchers.length;
          _isLoading = false;
        });
      }
    } catch (e) {
      print("❌ Lỗi tải dashboard: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Chỉ cộng tiền những đơn đã Giao thành công
  double _calculateTotalRevenue(List<Order> orders) {
    double total = 0;
    for (final order in orders) {
      if (order.status == 'completed') {
        total += order.totalAmount;
      }
    }
    return total;
  }

  String _formatPrice(double price) {
    final formatter = NumberFormat('#,###', 'vi_VN');
    return formatter.format(price);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: Colors.pink)),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Tổng quan cửa hàng',
          style: TextStyle(color: Colors.black),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false, // Ẩn nút Back
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Xin chào Chủ Shop!',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Đây là bảng tổng quan cửa hàng của bạn',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),

            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              childAspectRatio: 1.2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              children: [
                // 👉 BẤM VÀO SẼ CHUYỂN TRANG
                _buildMetricCard(
                  'Doanh thu',
                  '${_formatPrice(_totalRevenue)}đ',
                  Icons.attach_money,
                  Colors.green,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SellerAnalyticsScreen(),
                    ),
                  ),
                ),
                _buildMetricCard(
                  'Tổng đơn hàng',
                  '$_totalOrders',
                  Icons.shopping_cart,
                  Colors.blue,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const OrderManagementScreen(),
                    ),
                  ),
                ),
                _buildMetricCard(
                  'Sản phẩm',
                  '$_totalProducts',
                  Icons.inventory,
                  Colors.orange,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ProductManagementScreen(),
                    ),
                  ),
                ),
                _buildMetricCard(
                  'Quản lý mã giảm giá',
                  '$_totalVouchers',
                  Icons.local_offer_rounded,
                  Colors.purple,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const VoucherManagementScreen(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            const Text(
              'Thao tác nhanh',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              childAspectRatio: 1.5,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              children: [
                // 👉 BẤM VÀO SẼ CHUYỂN TRANG
                _buildActionCard(
                  context,
                  'Thêm sản phẩm',
                  Icons.add,
                  Colors.green,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AddProductScreen()),
                  ),
                ),
                _buildActionCard(
                  context,
                  'Đơn hàng',
                  Icons.list_alt,
                  Colors.blue,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const OrderManagementScreen(),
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

  // 👉 CẬP NHẬT: Thêm biến VoidCallback onTap và bọc thẻ trong InkWell
  Widget _buildMetricCard(
    String title,
    String value,
    IconData icon,
    Color color,
    VoidCallback onTap, // Nhận hành động chuyển trang
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap, // Gắn sự kiện click
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: color, size: 24),
                  const Spacer(),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(fontWeight: FontWeight.bold, color: color),
            ),
          ],
        ),
      ),
    );
  }
}
