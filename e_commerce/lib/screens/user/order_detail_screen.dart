import 'package:e_commerce/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:e_commerce/models/order.dart' as order_model;
import 'package:provider/provider.dart';

class OrderDetailScreen extends StatelessWidget {
  final order_model.Order order;

  const OrderDetailScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final currentUser = authService.currentUser;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text(
          'Chi tiết đơn hàng',
          style: TextStyle(color: Colors.black),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                // 1. KHỐI THÔNG TIN GIAO HÀNG
                _buildInfoCard("Thông tin giao hàng", [
                  _buildDeliveryInfoRow(
                    Icons.person,
                    "Người nhận",
                    currentUser?.username ?? "Chưa cập nhật",
                  ),
                  _buildDeliveryInfoRow(
                    Icons.phone,
                    "Số điện thoại",
                    currentUser?.phone ?? "Chưa cập nhật",
                  ),
                  _buildDeliveryInfoRow(
                    Icons.location_on,
                    "Địa chỉ",
                    currentUser?.address ?? "Chưa cập nhật",
                  ),
                ]),
                const SizedBox(height: 12),

                // 2. THÔNG TIN ĐƠN HÀNG
                _buildInfoCard("Thông tin đơn hàng", [
                  _infoRow("Mã đơn:", order.id.toString()),
                  _infoRow("Trạng thái:", _getStatusText(order.status)),
                  _infoRow(
                    "Ngày đặt:",
                    DateFormat('dd/MM/yyyy HH:mm').format(order.createdAt),
                  ),
                ]),
                const SizedBox(height: 12),

                // 3. DANH SÁCH SẢN PHẨM
                _buildInfoCard(
                  "Sản phẩm",
                  order.items
                      .map(
                        (item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8.0),
                          child: Row(
                            children: [
                              Image.network(
                                item.productImage,
                                width: 60,
                                height: 60,
                                fit: BoxFit.cover,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.productName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text("x${item.quantity}"),
                                  ],
                                ),
                              ),
                              Text(
                                "${(item.price * item.quantity).toStringAsFixed(0)} đ",
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),

                // 4. THANH TOÁN
                _buildInfoCard("Thanh toán", [
                  const Divider(),
                  _infoRow(
                    "Tổng cộng:",
                    "${order.totalAmount.toStringAsFixed(0)} đ",
                    isBold: true,
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- WIDGET HỖ TRỢ ---

  Widget _buildInfoCard(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const Divider(),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey),
          const SizedBox(width: 8),
          Expanded(child: Text("$label: $value")),
        ],
      ),
    );
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'pending':
        return 'Chờ xác nhận';
      case 'delivered':
        return 'Đã giao';
      default:
        return status;
    }
  }
}
