/*import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:e_commerce/models/product.dart';
import 'package:e_commerce/services/wishlist_service.dart';
import 'package:e_commerce/widgets/product_card.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final wishlistService = Provider.of<WishlistService>(context);

    return Scaffold(
      appBar: AppBar(title: Text('Yêu thích')),
      body: StreamBuilder<List<Product>>(
        stream: wishlistService.wishlistItems,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(child: Text('Chưa có sản phẩm yêu thích'));
          }

          final products = snapshot.data!;
          return GridView.builder(
            padding: EdgeInsets.all(8),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.7,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: products.length,
            itemBuilder: (context, index) {
              return ProductCard(product: products[index]);
            },
          );
        },
      ),
    );
  }
}
*/
