import 'package:e_commerce/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:e_commerce/models/order.dart';
import 'package:e_commerce/services/order_service.dart';

class OrderManagementScreen extends StatefulWidget {
  const OrderManagementScreen({super.key});

  @override
  State<OrderManagementScreen> createState() => _OrderManagementScreenState();
}

class _OrderManagementScreenState extends State<OrderManagementScreen> {
  String _searchQuery = '';
  List<Order> _allOrders = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  // Tải danh sách đơn hàng 1 lần duy nhất bằng Future
  Future<void> _loadOrders() async {
    setState(() => _isLoading = true);
    try {
      final token =
          Provider.of<AuthService>(context, listen: false).currentUser?.token;
      if (token != null) {
        final orders = await Provider.of<OrderService>(
          context,
          listen: false,
        ).fetchSellerOrders(token);
        if (mounted) {
          setState(() {
            _allOrders = orders;
          });
        }
      }
    } catch (e) {
      print('Lỗi tải đơn hàng: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 6,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Quản lý Đơn hàng'),
          backgroundColor: const Color.fromARGB(255, 244, 164, 46),
          foregroundColor: Colors.black,
          elevation: 1,
          bottom: const TabBar(
            isScrollable: true,
            labelColor: Colors.pink,
            unselectedLabelColor: Colors.black,
            indicatorColor: Colors.pink,
            tabs: [
              Tab(text: 'Tất cả'),
              Tab(text: 'Chờ xác nhận'),
              Tab(text: 'Chờ lấy hàng'),
              Tab(text: 'Đang giao'),
              Tab(text: 'Đã giao'),
              Tab(text: 'Đã hủy'),
            ],
          ),
        ),
        body: Column(
          children: [
            // Search Bar
            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                height: 45,
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Tìm kiếm theo mã đơn hàng, tên sản phẩm...',
                    prefixIcon: Icon(Icons.search, color: Colors.grey),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(horizontal: 16),
                  ),
                  onChanged: (value) => setState(() => _searchQuery = value),
                ),
              ),
            ),
            Expanded(
              child:
                  _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : TabBarView(
                        children: [
                          _buildOrderList(null),
                          _buildOrderList('pending'),
                          _buildOrderList('processing'),
                          _buildOrderList('shipping'),
                          _buildOrderList('completed'),
                          _buildOrderList('cancelled'),
                        ],
                      ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderList(String? status) {
    List<Order> filteredOrders = _allOrders;

    // Lọc theo status
    if (status != null) {
      filteredOrders =
          filteredOrders.where((order) => order.status == status).toList();
    }

    // Lọc theo search query
    if (_searchQuery.isNotEmpty) {
      filteredOrders =
          filteredOrders.where((order) {
            return order.id.toString().toLowerCase().contains(
                  _searchQuery.toLowerCase(),
                ) ||
                (order.address).toLowerCase().contains(
                  _searchQuery.toLowerCase(),
                ) ||
                order.items.any(
                  (item) => item.productName.toLowerCase().contains(
                    _searchQuery.toLowerCase(),
                  ),
                );
          }).toList();
    }

    if (filteredOrders.isEmpty) {
      return _buildEmptyState(status);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: filteredOrders.length,
      itemBuilder: (context, index) {
        return _buildOrderItem(context, filteredOrders[index]);
      },
    );
  }

  Widget _buildOrderItem(BuildContext context, Order order) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Builder(
                      builder: (context) {
                        String displayId = order.id.toString();
                        // Kiểm tra độ dài, nếu lớn hơn 8 mới cắt, nếu không thì giữ nguyên
                        if (displayId.length > 8) {
                          displayId = displayId.substring(0, 8);
                        }
                        return Text(
                          'Mã đơn: #${displayId.toUpperCase()}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Ngày: ${DateFormat('dd/MM/yyyy HH:mm').format(order.createdAt)}',
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _getStatusColor(order.status),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    _getStatusText(order.status),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.person_outline, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${order.userName} - ${order.address}',
                    style: const TextStyle(fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...order.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        width: 50,
                        height: 50,
                        color: Colors.grey[200],
                        child:
                            item.productImage.isNotEmpty
                                ? Image.network(
                                  item.productImage,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) {
                                    return const Icon(
                                      Icons.broken_image,
                                      color: Colors.grey,
                                      size: 24,
                                    );
                                  },
                                )
                                : const Icon(
                                  Icons.image_not_supported,
                                  color: Colors.grey,
                                  size: 24,
                                ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.productName,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'SL: ${item.quantity} x ${_formatPrice(item.price)}đ',
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${_formatPrice(item.price * item.quantity)}đ',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tổng tiền:',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    Text(
                      '${_formatPrice(order.totalAmount)}đ',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
                if (_canUpdateStatus(order.status))
                  Row(children: _buildActionButtons(order)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // 1. CHỈNH SỬA LẠI CÁC NÚT BẤM (Truyền thẳng order.id vào)
  List<Widget> _buildActionButtons(Order order) {
    switch (order.status) {
      case 'pending':
        return [
          ElevatedButton(
            onPressed: () => _updateOrderStatus(order.id, 'processing'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.pink,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            child: const Text('Xác nhận'),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () => _showCancelDialog(order.id),
            child: const Text('Từ chối'),
          ),
        ];
      case 'processing':
        return [
          ElevatedButton(
            onPressed: () => _updateOrderStatus(order.id, 'shipping'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            child: const Text('Đã đóng gói'),
          ),
        ];
      case 'shipping':
        return [
          ElevatedButton(
            onPressed: () => _updateOrderStatus(order.id, 'completed'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            child: const Text('Đã giao'),
          ),
        ];
      default:
        return [];
    }
  }

  // 2. SỬA HÀM CẬP NHẬT TRẠNG THÁI (Dùng tham số dynamic)
  void _updateOrderStatus(dynamic rawOrderId, String status) async {
    // Ép kiểu an toàn 100% sang String ở đây
    String orderId = rawOrderId.toString();

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đang cập nhật...'),
          duration: Duration(milliseconds: 500),
        ),
      );

      // Gọi API từ OrderService
      final success = await Provider.of<OrderService>(
        context,
        listen: false,
      ).updateOrderStatus(orderId, status);

      if (success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Đã cập nhật trạng thái thành ${_getStatusText(status)}',
              ),
              backgroundColor: Colors.green,
            ),
          );
          // Tải lại danh sách để UI tự động chuyển đơn hàng sang tab mới
          _loadOrders();
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cập nhật thất bại. Vui lòng thử lại!'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  // 3. SỬA HÀM HIỂN THỊ POPUP HỦY (Dùng tham số dynamic)
  void _showCancelDialog(dynamic rawOrderId) {
    // Ép kiểu an toàn 100% sang String ở đây
    String orderId = rawOrderId.toString();

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Từ chối đơn hàng'),
            content: const Text('Bạn có chắc chắn muốn từ chối đơn hàng này?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Hủy'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  // Đã có orderId dạng chuỗi an toàn, truyền vào hàm _updateOrderStatus
                  _updateOrderStatus(orderId, 'cancelled');
                },
                child: const Text(
                  'Từ chối',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
    );
  }

  bool _canUpdateStatus(String status) =>
      ['pending', 'processing', 'shipping'].contains(status);

  Widget _buildEmptyState(String? status) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_bag_outlined, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            _getEmptyMessage(status),
            style: const TextStyle(fontSize: 18, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  String _getEmptyMessage(String? status) {
    switch (status) {
      case 'pending':
        return 'Chưa có đơn hàng chờ xác nhận';
      case 'processing':
        return 'Chưa có đơn hàng chờ lấy hàng';
      case 'shipping':
        return 'Chưa có đơn hàng đang giao';
      case 'completed':
        return 'Chưa có đơn hàng đã giao';
      case 'cancelled':
        return 'Chưa có đơn hàng bị hủy';
      default:
        return 'Chưa có đơn hàng nào';
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'processing':
        return Colors.blue;
      case 'shipping':
        return Colors.purple;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'pending':
        return 'Chờ xác nhận';
      case 'processing':
        return 'Chờ lấy hàng';
      case 'shipping':
        return 'Đang giao';
      case 'completed':
        return 'Đã giao';
      case 'cancelled':
        return 'Đã hủy';
      default:
        return status;
    }
  }

  String _formatPrice(double price) =>
      NumberFormat('#,###', 'vi_VN').format(price);
}
