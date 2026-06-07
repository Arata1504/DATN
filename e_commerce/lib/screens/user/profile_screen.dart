import 'package:e_commerce/utils/helpers.dart';
import 'package:e_commerce/utils/responsive_layout.dart';
import 'package:flutter/foundation.dart';
import 'package:e_commerce/screens/seller/create_store_screen.dart';
import 'package:e_commerce/screens/seller/seller_main_screen.dart';
import 'package:e_commerce/screens/user/order_history_screen.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:e_commerce/services/auth_service.dart';
import 'package:e_commerce/services/order_service.dart';
import 'package:e_commerce/screens/auth/login_screen.dart';
import 'package:e_commerce/services/chat_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Uint8List? _imageBytes;
  int _orderCount = 0;
  final int _wishlistCount = 0;
  final int _voucherCount = 0;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    if (!authService.isAuth) return;

    final orderService = Provider.of<OrderService>(context, listen: false);
    final orders = await orderService.fetchMyOrders();

    if (mounted) {
      setState(() {
        _orderCount = orders.length;
      });
    }
  }

  void _confirmSignOut(BuildContext context, AuthService authService) {
    final parentContext = context;
    final chatService = Provider.of<ChatService>(context, listen: false);

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Đăng xuất'),
            content: const Text('Bạn có chắc chắn muốn đăng xuất không?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Hủy'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);
                  chatService.disconnectAllWebSockets();
                  await authService.logout();

                  if (mounted) {
                    chatService.disconnectAllWebSockets();
                    Navigator.of(
                      parentContext,
                    ).pushNamedAndRemoveUntil('/login', (route) => false);
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text(
                  'Đăng xuất',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
    );
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
    );

    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      if (!mounted) return;
      setState(() {
        _imageBytes = bytes;
      });
      final authService = Provider.of<AuthService>(context, listen: false);
      String? newUrl = await authService.uploadAvatar(bytes, pickedFile.name);
      if (!mounted) return;

      if (newUrl != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã cập nhật ảnh đại diện!')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final currentUser = authService.currentUser;
    final isWeb = ResponsiveLayout.isWeb(context);

    if (!authService.isAuth) {
      return Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                ),
            child: const Text("Đăng nhập ngay"),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar:
          isWeb
              ? null
              : AppBar(
                title: const Text(
                  'Hồ sơ',
                  style: TextStyle(color: Colors.black),
                ),
                backgroundColor: Colors.white,
                elevation: 0,
                automaticallyImplyLeading: false,
              ),
      body: RefreshIndicator(
        onRefresh: _loadAllData,
        child:
            isWeb
                ? _buildWebLayout(currentUser, authService)
                : _buildMobileLayout(currentUser, authService),
      ),
    );
  }

  Widget _buildMobileLayout(dynamic currentUser, AuthService authService) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _buildProfileHeader(currentUser),
                const SizedBox(height: 24),
                _buildStatsRow(),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _buildMenuOptions(currentUser),
          const SizedBox(height: 30),
          _buildLogoutButton(authService),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildWebLayout(dynamic currentUser, AuthService authService) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.03),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          _buildProfileHeader(currentUser),
                          const SizedBox(height: 24),
                          const Divider(),
                          const SizedBox(height: 16),
                          _buildStatsRow(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _buildLogoutButton(authService),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                flex: 7,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.03),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: _buildMenuOptions(currentUser),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader(dynamic currentUser) {
    // 🛡️ HÀM LÀM SẠCH VÀ ÉP ĐUÔI FILE AVATAR CHUẨN CLOUDINARY
    String profileImg = Helpers.getCloudinaryAvatar(currentUser?.avatarUrl);

    return Column(
      children: [
        GestureDetector(
          onTap: _pickImage,
          child: Stack(
            children: [
              CircleAvatar(
                radius: 50,
                backgroundColor: Colors.teal[100],
                backgroundImage:
                    _imageBytes != null
                        ? MemoryImage(_imageBytes!)
                        : (currentUser?.avatarUrl != null &&
                                    currentUser!.avatarUrl!.isNotEmpty
                                ? NetworkImage(
                                  Uri.encodeFull(
                                    Helpers.getCloudinaryAvatar(
                                      currentUser.avatarUrl,
                                    ),
                                  ),
                                ) // 👉 Ép qua hàm xử lý mới
                                : null)
                            as ImageProvider?,
              ),
              if (_imageBytes == null && profileImg.isEmpty)
                const Icon(Icons.person, size: 50, color: Colors.teal),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(Icons.edit, size: 16, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          currentUser?.username ?? 'Khách hàng',
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        Text(
          currentUser?.email ?? 'Email không có sẵn',
          style: TextStyle(color: Colors.grey[600], fontSize: 16),
        ),
        if (currentUser?.role != 'customer') ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color:
                  currentUser?.role == 'admin'
                      ? Colors.red[100]
                      : Colors.blue[100],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              currentUser?.role.toUpperCase() ?? '',
              style: TextStyle(
                color:
                    currentUser?.role == 'admin'
                        ? Colors.red[700]
                        : Colors.blue[700],
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStatsRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildStatCard(
          'Đơn hàng',
          '$_orderCount',
          Colors.blue,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const OrderHistoryScreen()),
          ),
        ),
        _buildStatCard('Yêu thích', '$_wishlistCount', Colors.red, () => {}),
        _buildStatCard('Voucher', '$_voucherCount', Colors.orange, () => {}),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        color: Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuOptions(dynamic currentUser) {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          _buildMenuTile(
            icon: Icons.history,
            title: 'Lịch sử đơn hàng',
            subtitle: 'Xem trạng thái $_orderCount đơn hàng',
            onTap:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const OrderHistoryScreen()),
                ),
          ),
          const Divider(height: 1),
          _buildMenuTile(
            icon: Icons.store,
            title: 'Kênh người bán',
            subtitle: 'Quản lý cửa hàng của bạn',
            onTap: () {
              if (currentUser?.role == 'seller') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SellerMainScreen()),
                );
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CreateStoreScreen()),
                );
              }
            },
          ),
          const Divider(height: 1),
          _buildMenuTile(
            icon: Icons.settings,
            title: 'Cài đặt tài khoản',
            subtitle: 'Bảo mật, Ngôn ngữ',
            onTap: () => {},
          ),
          const Divider(height: 1),
          _buildMenuTile(
            icon: Icons.help_outline,
            title: 'Trung tâm trợ giúp',
            subtitle: 'FAQ, Liên hệ hỗ trợ',
            onTap: () => {},
          ),
        ],
      ),
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: Colors.blueGrey),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: Colors.grey[600], fontSize: 13),
      ),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey),
      onTap: onTap,
    );
  }

  Widget _buildLogoutButton(AuthService authService) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: ResponsiveLayout.isWeb(context) ? 0 : 20,
      ),
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton.icon(
          onPressed: () => _confirmSignOut(context, authService),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red[50],
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: const Icon(Icons.logout, color: Colors.red),
          label: const Text(
            'Đăng xuất',
            style: TextStyle(
              color: Colors.red,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}
