// seller_main_screen.dart
import 'package:e_commerce/services/chat_service.dart';
import 'package:flutter/material.dart';
import 'package:e_commerce/screens/seller/seller_dashboard.dart';
import 'package:e_commerce/screens/seller/product_management_screen.dart';
import 'package:e_commerce/screens/seller/store_message_screen.dart';
import 'package:e_commerce/screens/seller/seller_profile_screen.dart';
import 'package:provider/provider.dart';

class SellerMainScreen extends StatefulWidget {
  const SellerMainScreen({super.key});

  @override
  State<SellerMainScreen> createState() => _SellerMainScreenState();
}

class _SellerMainScreenState extends State<SellerMainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const SellerDashboard(),
    const ProductManagementScreen(),
    const StoreMessageScreen(),
    const SellerProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.3),
            spreadRadius: 2,
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(15),
          topRight: Radius.circular(15),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: Theme.of(context).primaryColor,
          unselectedItemColor: Colors.grey[600],
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal),
          showSelectedLabels: true,
          showUnselectedLabels: true,
          items: [
            BottomNavigationBarItem(
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color:
                      _currentIndex == 0
                          ? Theme.of(context).primaryColor.withOpacity(0.15)
                          : Colors.transparent,
                ),
                child: Icon(
                  Icons.dashboard,
                  size: 24,
                  color:
                      _currentIndex == 0
                          ? Theme.of(context).primaryColor
                          : Colors.grey[600],
                ),
              ),
              label: 'Dashboard',
            ),
            BottomNavigationBarItem(
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color:
                      _currentIndex == 1
                          ? Theme.of(context).primaryColor.withOpacity(0.15)
                          : Colors.transparent,
                ),
                child: Icon(
                  Icons.inventory_2,
                  size: 24,
                  color:
                      _currentIndex == 1
                          ? Theme.of(context).primaryColor
                          : Colors.grey[600],
                ),
              ),
              label: 'Sản phẩm',
            ),
            BottomNavigationBarItem(
              icon: Consumer<ChatService>(
                builder: (context, chatService, child) {
                  final unreadCount =
                      chatService
                          .unreadStoreChatsCount; // 👉 ĐẾM RIÊNG CỦA SHOP
                  return Badge(
                    label: Text(unreadCount.toString()),
                    isLabelVisible: unreadCount > 0,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color:
                            _currentIndex == 2
                                ? Theme.of(
                                  context,
                                ).primaryColor.withOpacity(0.15)
                                : Colors.transparent,
                      ),
                      child: Icon(
                        Icons.chat,
                        size: 24,
                        color:
                            _currentIndex == 2
                                ? Theme.of(context).primaryColor
                                : Colors.grey[600],
                      ),
                    ),
                  );
                },
              ),
              label: 'Tin nhắn',
            ),
            BottomNavigationBarItem(
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color:
                      _currentIndex == 3
                          ? Theme.of(context).primaryColor.withOpacity(0.15)
                          : Colors.transparent,
                ),
                child: Icon(
                  Icons.person,
                  size: 24,
                  color:
                      _currentIndex == 3
                          ? Theme.of(context).primaryColor
                          : Colors.grey[600],
                ),
              ),
              label: 'Hồ sơ',
            ),
          ],
        ),
      ),
    );
  }
}
