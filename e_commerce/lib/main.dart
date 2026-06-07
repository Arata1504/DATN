import 'package:e_commerce/screens/auth/login_screen.dart';
import 'package:e_commerce/screens/cart/cart_screen.dart';
import 'package:e_commerce/screens/user/profile_screen.dart';
import 'package:e_commerce/screens/user/user_message_screen.dart';
import 'package:e_commerce/services/cart_service.dart';
import 'package:e_commerce/services/chat_service.dart';
import 'package:e_commerce/services/notification_service.dart';
import 'package:e_commerce/services/order_service.dart';
import 'package:e_commerce/services/store_service.dart';
import 'package:e_commerce/services/voucher_service.dart';
import 'package:e_commerce/utils/responsive_layout.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:e_commerce/utils/theme.dart';
import 'package:e_commerce/services/auth_service.dart';
import 'package:e_commerce/services/product_service.dart';
import 'package:e_commerce/screens/home/home_screen.dart';

final GlobalKey<ScaffoldMessengerState> globalMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await NotificationService.initialize();

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => ProductService()),
        ChangeNotifierProvider(create: (_) => CartService()),
        ChangeNotifierProvider(create: (_) => OrderService()),
        ChangeNotifierProvider(create: (_) => StoreService()),
        ChangeNotifierProvider(create: (_) => ChatService()),
        ChangeNotifierProvider(create: (_) => VoucherService()),
      ],
      child: MaterialApp(
        scaffoldMessengerKey: globalMessengerKey,
        title: 'E-Commerce App',
        theme: appTheme,
        debugShowCheckedModeBanner: false,
        home: const MainScreen(),
        routes: {'/login': (context) => const LoginScreen()},
      ),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final authService = Provider.of<AuthService>(context, listen: false);
      final chatService = Provider.of<ChatService>(context, listen: false);
      // 1. Tự động đăng nhập
      await Provider.of<AuthService>(context, listen: false).tryAutoLogin();

      // 2. KÍCH HOẠT WEBSOCKET NGẦM TOÀN CẦU NGAY KHI VÀO APP
      if (authService.isAuth && authService.currentUser != null) {
        final userId = authService.currentUser!.id.toString();

        // Tải chat & cắm ăng-ten cho khách hàng
        chatService.getUserChats(userId);

        // 3. Kéo số lượng Giỏ hàng về luôn để hiện lên Badge đỏ cho đẹp
        Provider.of<CartService>(context, listen: false).fetchCartFromServer();
      }
    });
  }

  // Danh sách các màn hình tương ứng với 4 tab
  final List<Widget> _screens = [
    const HomeScreen(), // Tab 0: Trang chủ
    const UserMessageScreen(), // Tab 1: Tin nhắn (Placeholder)
    const CartScreen(), // Tab 2: Giỏ hàng
    const ProfileScreen(), // Tab 3: Tài khoản
  ];

  @override
  Widget build(BuildContext context) {
    if (ResponsiveLayout.isWeb(context)) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).primaryColor,
          title: Row(
            children: [
              const Icon(Icons.shopping_bag, color: Colors.white, size: 30),
              const SizedBox(width: 8),
              const Text(
                'E-COMMERCE',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              // Các nút Menu trên Web
              _buildWebMenuItem(Icons.home, 'Trang chủ', 0),
              Consumer<ChatService>(
                builder: (context, chatService, child) {
                  final unreadCount = chatService.unreadCustomerChatsCount;
                  final isSelected = _currentIndex == 1;

                  return TextButton.icon(
                    onPressed: () => setState(() => _currentIndex = 1),
                    icon: Badge(
                      label: Text(unreadCount.toString()),
                      isLabelVisible:
                          unreadCount > 0, // Chỉ hiện khi có tin nhắn chưa đọc
                      child: Icon(
                        Icons.chat_bubble,
                        color: isSelected ? Colors.yellow : Colors.white,
                      ),
                    ),
                    label: Text(
                      'Tin nhắn',
                      style: TextStyle(
                        color: isSelected ? Colors.yellow : Colors.white,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  );
                },
              ),
              Consumer<CartService>(
                builder: (context, cartService, child) {
                  final cartCount = cartService.items.length;
                  final isSelected = _currentIndex == 2;

                  return TextButton.icon(
                    onPressed: () => setState(() => _currentIndex = 2),
                    icon: Badge(
                      label: Text(cartCount.toString()),
                      isLabelVisible: cartCount > 0, // Ẩn đi nếu giỏ hàng trống
                      child: Icon(
                        Icons.shopping_cart,
                        color: isSelected ? Colors.yellow : Colors.white,
                      ),
                    ),
                    label: Text(
                      'Giỏ hàng',
                      style: TextStyle(
                        color: isSelected ? Colors.yellow : Colors.white,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  );
                },
              ),
              _buildWebMenuItem(Icons.person, 'Tài khoản', 3),
            ],
          ),
        ),
        body: Center(
          // Giới hạn chiều rộng tối đa trên Web để nội dung không bị dãn quá mức
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: _screens[_currentIndex],
          ),
        ),
      );
    }
    return Scaffold(
      // Phần thân đổi theo tab
      body: _screens[_currentIndex],

      // Thanh Taskbar cố định ở dưới
      bottomNavigationBar: Consumer<ProductService>(
        builder: (context, productService, child) {
          return IgnorePointer(
            // 👉 NẾU ĐANG TẢI (true) -> BỎ QUA MỌI CÚ CLICK VÀO TAB
            ignoring: productService.isLoading,

            // Trang trí thêm: Làm mờ thanh tab đi 50% để người dùng biết là đang bị khóa
            child: Opacity(
              opacity: productService.isLoading ? 0.5 : 1.0,
              child: BottomNavigationBar(
                currentIndex: _currentIndex,
                onTap: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                },
                type: BottomNavigationBarType.fixed, // Giữ cố định vị trí icon
                selectedItemColor: Colors.teal, // Màu khi chọn
                unselectedItemColor: Colors.grey, // Màu khi chưa chọn
                showUnselectedLabels: true,
                items: [
                  // 1. Home
                  const BottomNavigationBarItem(
                    icon: Icon(Icons.home_outlined),
                    activeIcon: Icon(Icons.home),
                    label: 'Trang chủ',
                  ),
                  // 2. Tin nhắn
                  BottomNavigationBarItem(
                    icon: Consumer<ChatService>(
                      builder: (_, chatService, __) {
                        final unreadCount =
                            chatService.unreadCustomerChatsCount;
                        return Badge(
                          label: Text(unreadCount.toString()),
                          isLabelVisible:
                              unreadCount > 0, // Chỉ hiện đỏ nếu > 0
                          child: const Icon(Icons.chat_bubble_outline),
                        );
                      },
                    ),
                    activeIcon: const Icon(Icons.chat_bubble),
                    label: 'Tin nhắn',
                  ),
                  // 3. Giỏ hàng (Có số đỏ thông báo)
                  BottomNavigationBarItem(
                    icon: Consumer<CartService>(
                      builder:
                          (_, cart, __) => Badge(
                            label: Text(cart.items.length.toString()),
                            isLabelVisible:
                                cart.items.isNotEmpty, // Chỉ hiện khi có hàng
                            child: const Icon(Icons.shopping_cart_outlined),
                          ),
                    ),
                    activeIcon: const Icon(Icons.shopping_cart),
                    label: 'Giỏ hàng',
                  ),
                  // 4. Tài khoản
                  const BottomNavigationBarItem(
                    icon: Icon(Icons.person_outline),
                    activeIcon: Icon(Icons.person),
                    label: 'Tài khoản',
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildWebMenuItem(IconData icon, String title, int index) {
    final isSelected = _currentIndex == index;
    return TextButton.icon(
      onPressed: () => setState(() => _currentIndex = index),
      icon: Icon(icon, color: isSelected ? Colors.yellow : Colors.white),
      label: Text(
        title,
        style: TextStyle(
          color: isSelected ? Colors.yellow : Colors.white,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }
}
