import 'package:e_commerce/services/chat_service.dart';
import 'package:e_commerce/services/store_service.dart';
import 'package:e_commerce/utils/helpers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:e_commerce/services/auth_service.dart';

class SellerProfileScreen extends StatefulWidget {
  const SellerProfileScreen({super.key});

  @override
  State<SellerProfileScreen> createState() => _SellerProfileScreenState();
}

class _SellerProfileScreenState extends State<SellerProfileScreen> {
  // 🛡️ HÀM CHUYỂN HƯỚNG AVATAR SANG CLOUDINARY BẤT TỬ
  String _getCloudinaryAvatar(String? rawPath) {
    if (rawPath == null || rawPath.isEmpty) return '';
    if (rawPath.startsWith('http')) return rawPath;

    String current = rawPath;
    final invalidPercentRegex = RegExp(r'%(?![0-9a-fA-F]{2})');
    while (true) {
      String sanitized = current.replaceAll(invalidPercentRegex, '%25');
      try {
        String decoded = Uri.decodeFull(sanitized);
        if (decoded == current) break;
        current = decoded;
      } catch (_) {
        break;
      }
    }

    String fileName = current.split('/').last;
    int dotIndex = fileName.lastIndexOf('.');
    if (dotIndex != -1) {
      String namePart = fileName.substring(0, dotIndex);
      String extPart = fileName.substring(dotIndex);

      namePart = namePart
          .replaceAll('(', '')
          .replaceAll(')', '')
          .replaceAll(',', '');
      namePart = namePart.replaceAll(' ', '_').replaceAll('-', '_');
      namePart = namePart.replaceAll(RegExp(r'_{2,}'), '_');

      fileName = namePart + extPart;
    }
    return 'https://res.cloudinary.com/ditenqkxk/image/upload/$fileName';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authService = Provider.of<AuthService>(context, listen: false);
      if (authService.token != null) {
        Provider.of<StoreService>(
          context,
          listen: false,
        ).fetchMyStore(authService.token!);
      }
    });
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

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final user = authService.currentUser;
    final storeService = Provider.of<StoreService>(context);
    final store = storeService.currentStore;

    String storeImg = _getCloudinaryAvatar(store?.avatarUrl);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Hồ sơ cửa hàng',
          style: TextStyle(color: Colors.black),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body:
          storeService.isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Center(
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 50,
                            backgroundColor: Colors.pink,
                            backgroundImage:
                                (store?.avatarUrl != null &&
                                        store!.avatarUrl!.isNotEmpty)
                                    ? NetworkImage(
                                      Uri.encodeFull(
                                        Helpers.getCloudinaryAvatar(
                                          store.avatarUrl,
                                        ),
                                      ),
                                    )
                                    : null,
                            child:
                                storeImg.isEmpty
                                    ? const Icon(
                                      Icons.store,
                                      size: 50,
                                      color: Colors.white,
                                    )
                                    : null,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            store?.storeName ?? 'Cửa hàng của tôi',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            user?.email ?? '',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  store?.verificationStatus == 'verified'
                                      ? Colors.green[100]
                                      : Colors.orange[100],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              store?.verificationStatus == 'verified'
                                  ? 'ĐÃ XÁC THỰC'
                                  : 'ĐANG CHỜ DUYỆT',
                              style: TextStyle(
                                color:
                                    store?.verificationStatus == 'verified'
                                        ? Colors.green
                                        : Colors.orange,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                    Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(
                              Icons.storefront,
                              color: Colors.blue,
                            ),
                            title: const Text('Thông tin cửa hàng'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Đang phát triển'),
                                ),
                              );
                            },
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(
                              Icons.account_balance,
                              color: Colors.green,
                            ),
                            title: const Text('Tài khoản ngân hàng'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Đang phát triển'),
                                ),
                              );
                            },
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(
                              Icons.logout,
                              color: Colors.red,
                            ),
                            title: const Text(
                              'Đăng xuất',
                              style: TextStyle(color: Colors.red),
                            ),
                            onTap: () => _confirmSignOut(context, authService),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
    );
  }
}
