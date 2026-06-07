import 'package:e_commerce/services/product_service.dart';
import 'package:e_commerce/services/store_service.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:e_commerce/models/product.dart';
import 'package:e_commerce/services/auth_service.dart';
import 'package:e_commerce/widgets/image_picker_grid.dart';

class AddProductScreen extends StatefulWidget {
  final Product? product;
  const AddProductScreen({super.key, this.product});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _categoryController = TextEditingController();
  final _discountController = TextEditingController();

  List<String> _images = [];
  bool _isLoading = false;
  final List<Map<String, dynamic>> _variants = [];

  @override
  void initState() {
    super.initState();
    if (widget.product != null) {
      _nameController.text = widget.product!.name;
      _priceController.text = widget.product!.price.toString();
      _stockController.text = widget.product!.stock.toString();
      _descriptionController.text = widget.product!.description;
      _categoryController.text = widget.product!.category;
      _discountController.text = widget.product!.discount.toString();
      _images = List.from(widget.product!.image);

      if (widget.product!.variantDetails.isNotEmpty) {
        for (var v in widget.product!.variantDetails) {
          // Backend trả về attributes dạng Map: {"Màu sắc": "Đen", "Phiên bản": "8GB"}
          // Ta cần nối nó thành chuỗi: "Màu sắc: Đen, Phiên bản: 8GB"
          Map<String, dynamic> attrsMap = v['attributes'] ?? {};
          String attrString = attrsMap.entries
              .map((e) => '${e.key}: ${e.value}')
              .join(', ');

          _variants.add({
            'id': v['id'], // Giữ lại ID để Backend biết là đang sửa cái cũ
            'attributes': attrString,
            'price':
                double.tryParse(v['price'].toString()) ?? widget.product!.price,
            'stock': v['stock'] ?? 0,
            'image_path': v['image'] != '' ? v['image'] : null,
          });
        }
      }
    } else {
      _stockController.text = '1';
    }
  }

  Future<void> _pickImages() async {
    final pickedFiles = await ImagePicker().pickMultiImage(imageQuality: 80);
    if (pickedFiles.isNotEmpty) {
      setState(() {
        _images.addAll(pickedFiles.map((f) => f.path));
      });
    }
  }

  Future<void> _saveProduct() async {
    final int discountValue =
        int.tryParse(_discountController.text.trim()) ?? 0;
    if (!_formKey.currentState!.validate()) {
      print('Form không hợp lệ!');
      _formKey.currentState!.save();
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 2. Lấy Token đăng nhập
      final token =
          Provider.of<AuthService>(context, listen: false).currentUser?.token;
      if (token == null) throw Exception("Chưa đăng nhập");

      // 3. Tải thông tin Cửa hàng (Tự động tải nếu bị null)
      final storeService = Provider.of<StoreService>(context, listen: false);
      var currentStore = storeService.currentStore;

      if (currentStore == null) {
        await storeService.fetchMyStore(token);
        currentStore = storeService.currentStore;
      }

      if (currentStore == null) {
        throw Exception(
          "Không tìm thấy thông tin Cửa hàng của bạn trên hệ thống.",
        );
      }

      // 4. Đóng gói dữ liệu Product
      final productData = Product(
        id: widget.product?.id ?? '',
        storeId: currentStore.id.toString(),
        storeName: currentStore.storeName,
        storeAddress: currentStore.address ?? '',
        storeAvatar: currentStore.avatarUrl ?? '',
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        price: double.parse(_priceController.text.trim().replaceAll(',', '')),
        category: _categoryController.text.trim(),
        image: _images,
        stock: int.parse(_stockController.text.trim()),
        discount: discountValue,
        rating: widget.product?.rating ?? 0.0,
        reviewCount: widget.product?.reviewCount ?? 0,
        createdAt: widget.product?.createdAt ?? DateTime.now(),
        tags: widget.product?.tags ?? [],
        specifications: widget.product?.specifications ?? {},
        variants: [], // Truyền danh sách variants (nếu có)
        variantDetails: [], // Truyền chi tiết variant (nếu có)
        ratingBreakdown: [], // Truyền rating breakdown (nếu có)
      );

      // 5. Gửi dữ liệu lên API
      final productService = Provider.of<ProductService>(
        context,
        listen: false,
      );

      if (widget.product == null) {
        await productService.addProduct(
          productData,
          token,
          variants: _variants,
        );
      } else {
        await productService.updateProduct(
          productData,
          token,
          variants: _variants,
        );
      }

      // 6. Thông báo thành công và trở về màn hình trước
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lưu sản phẩm thành công!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      // 7. Thông báo lỗi (đã làm sạch)
      if (mounted) {
        final errorMessage = e.toString().replaceAll('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi: $errorMessage'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Hàm tạo giao diện nhập liệu (InputDecoration) dùng chung
  InputDecoration _buildInputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: Colors.grey[600]),
      filled: true,
      fillColor: Colors.grey[50],
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.product != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        title: Text(
          isEditing ? 'Chỉnh sửa sản phẩm' : 'Thêm sản phẩm mới',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      // Dùng BottomNavigationBar để ghim nút Lưu xuống đáy màn hình
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: ElevatedButton(
            onPressed: () {
              _saveProduct();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
            child:
                _isLoading
                    ? const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                    : Text(
                      isEditing ? 'CẬP NHẬT SẢN PHẨM' : 'LƯU SẢN PHẨM MỚI',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        letterSpacing: 1,
                      ),
                    ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ─── KHỐI 1: HÌNH ẢNH ───
              _buildSectionTitle('Hình ảnh minh họa'),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.03),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: ImagePickerGrid(
                  images: _images,
                  onAdd: _pickImages,
                  onRemove: (index) => setState(() => _images.removeAt(index)),
                ),
              ),
              const SizedBox(height: 24),

              // ─── KHỐI 2: THÔNG TIN CƠ BẢN ───
              _buildSectionTitle('Thông tin cơ bản'),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.03),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: _buildInputDecoration(
                        'Tên sản phẩm',
                        Icons.shopping_bag_outlined,
                      ),
                      validator:
                          (v) =>
                              v!.trim().isEmpty
                                  ? 'Vui lòng nhập tên sản phẩm'
                                  : null,
                    ),

                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _priceController,
                            keyboardType: TextInputType.number,
                            decoration: _buildInputDecoration(
                              'Giá bán (VNĐ)',
                              Icons.attach_money_rounded,
                            ),
                            validator:
                                (v) => v!.trim().isEmpty ? 'Bắt buộc' : null,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextFormField(
                            controller: _stockController,
                            keyboardType: TextInputType.number,
                            decoration: _buildInputDecoration(
                              'Số lượng kho',
                              Icons.inventory_2_outlined,
                            ),
                            validator:
                                (v) => v!.trim().isEmpty ? 'Bắt buộc' : null,
                          ),
                        ),
                        const SizedBox(width: 16), // Thêm khoảng cách
                        Expanded(
                          child: TextFormField(
                            controller: _discountController,
                            keyboardType: TextInputType.number,
                            decoration: _buildInputDecoration(
                              'Giảm giá (%)',
                              Icons.percent_outlined,
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) return null;
                              final d = int.tryParse(v);
                              if (d == null || d < 0 || d > 100) {
                                return 'Nhập 0-100';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildSectionTitle('Phân loại hàng (Biến thể)'),
                  TextButton.icon(
                    onPressed: _showAutoGenerateVariantsDialog,
                    icon: const Icon(Icons.add),
                    label: const Text('Thêm loại'),
                  ),
                ],
              ),
              if (_variants.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.03),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _variants.length,
                    separatorBuilder:
                        (context, index) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final v = _variants[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        // 👉 BỔ SUNG ĐOẠN NÀY ĐỂ HIỆN ẢNH THU NHỎ BÊN TRÁI
                        leading:
                            v['image_path'] != null
                                ? ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: Image.network(
                                    v['image_path'],
                                    width: 40,
                                    height: 40,
                                    fit: BoxFit.cover,
                                  ),
                                )
                                : Icon(
                                  Icons.image,
                                  size: 40,
                                  color: Colors.grey[400],
                                ),

                        title: Text(
                          v['attributes'],
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.pink,
                          ),
                        ),
                        subtitle: Text(
                          'Giá: ${v['price']}₫ | Kho: ${v['stock']}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.edit_outlined,
                                color: Colors.blue,
                              ),
                              onPressed:
                                  () => _showEditSpecificVariantDialog(index),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              onPressed:
                                  () =>
                                      setState(() => _variants.removeAt(index)),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 24),

              // ─── KHỐI 3: CHI TIẾT SẢN PHẨM ───
              _buildSectionTitle('Chi tiết sản phẩm'),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.03),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    TextFormField(
                      controller: _categoryController,
                      decoration: _buildInputDecoration(
                        'Danh mục',
                        Icons.category_outlined,
                      ),
                      validator:
                          (v) =>
                              v!.trim().isEmpty
                                  ? 'Vui lòng nhập danh mục'
                                  : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 5,
                      decoration: InputDecoration(
                        labelText: 'Mô tả sản phẩm',
                        alignLabelWithHint: true,
                        filled: true,
                        fillColor: Colors.grey[50],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey[300]!),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey[300]!),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: Theme.of(context).primaryColor,
                            width: 2,
                          ),
                        ),
                      ),
                      validator:
                          (v) =>
                              v!.trim().isEmpty ? 'Vui lòng nhập mô tả' : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }

  // 👉 HÀM HIỂN THỊ POPUP THÊM BIẾN THỂ
  void _showAutoGenerateVariantsDialog() {
    final group1Name = TextEditingController(text: 'Phiên bản');
    final group1Values = TextEditingController();

    final group2Name = TextEditingController(text: 'Màu sắc');
    final group2Values = TextEditingController();

    final basePriceController = TextEditingController();
    final baseStockController = TextEditingController();

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text(
              'Tạo biến thể hàng loạt',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        TextField(
                          controller: group1Name,
                          decoration: const InputDecoration(
                            labelText: 'Tên nhóm 1 (VD: Phiên bản)',
                          ),
                        ),
                        TextField(
                          controller: group1Values,
                          decoration: const InputDecoration(
                            labelText:
                                'Các lựa chọn (Cách nhau bằng dấu phẩy ,)',
                            hintText: 'VD: 8GB-256GB, 16GB-512GB',
                          ),
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.pink[50],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        TextField(
                          controller: group2Name,
                          decoration: const InputDecoration(
                            labelText: 'Tên nhóm 2 (VD: Màu sắc - Tùy chọn)',
                          ),
                        ),
                        TextField(
                          controller: group2Values,
                          decoration: const InputDecoration(
                            labelText:
                                'Các lựa chọn (Cách nhau bằng dấu phẩy ,)',
                            hintText: 'VD: Đen, Trắng, Bạc, Xám',
                          ),
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Thiết lập chung:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: basePriceController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Giá chung (VNĐ)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: baseStockController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Kho chung',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Hủy'),
              ),
              ElevatedButton(
                onPressed: () {
                  // 1. Lọc và tách chuỗi thành mảng các lựa chọn
                  List<String> list1 =
                      group1Values.text
                          .split(',')
                          .map((e) => e.trim())
                          .where((e) => e.isNotEmpty)
                          .toList();
                  List<String> list2 =
                      group2Values.text
                          .split(',')
                          .map((e) => e.trim())
                          .where((e) => e.isNotEmpty)
                          .toList();

                  double basePrice =
                      double.tryParse(
                        basePriceController.text.trim().replaceAll(',', ''),
                      ) ??
                      0;
                  int baseStock =
                      int.tryParse(baseStockController.text.trim()) ?? 0;

                  if (list1.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Vui lòng nhập ít nhất 1 lựa chọn cho Nhóm 1',
                        ),
                      ),
                    );
                    return;
                  }

                  // 2. Thuật toán nhân chéo (Cartesian Product)
                  setState(() {
                    if (list2.isEmpty) {
                      // Trường hợp chỉ có 1 nhóm (Ví dụ chỉ có Size)
                      for (var val1 in list1) {
                        _variants.add({
                          'attributes': '${group1Name.text.trim()}: $val1',
                          'price': basePrice,
                          'stock': baseStock,
                        });
                      }
                    } else {
                      // Trường hợp có 2 nhóm (Ví dụ Phiên bản x Màu sắc)
                      for (var val1 in list1) {
                        for (var val2 in list2) {
                          _variants.add({
                            'attributes':
                                '${group1Name.text.trim()}: $val1, ${group2Name.text.trim()}: $val2',
                            'price': basePrice,
                            'stock': baseStock,
                          });
                        }
                      }
                    }
                  });
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Tạo tự động'),
              ),
            ],
          ),
    );
  }

  void _showEditSpecificVariantDialog(int index) {
    final variant = _variants[index];
    final priceController = TextEditingController(
      text: variant['price'].toString(),
    );
    final stockController = TextEditingController(
      text: variant['stock'].toString(),
    );
    String? currentImagePath = variant['image_path'];

    showDialog(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder: (BuildContext context, StateSetter setDialogState) {
              return AlertDialog(
                title: const Text(
                  'Chỉnh sửa chi tiết',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        variant['attributes'],
                        style: const TextStyle(
                          color: Colors.pink,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 👉 HÀNG NGANG 1: CHỌN ẢNH
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () async {
                              final pickedFile = await ImagePicker().pickImage(
                                source: ImageSource.gallery,
                              );
                              if (pickedFile != null) {
                                setDialogState(() {
                                  currentImagePath = pickedFile.path;
                                });
                              }
                            },
                            child: Container(
                              width: 70,
                              height: 70,
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey[300]!),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child:
                                  currentImagePath != null
                                      ? ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.network(
                                          currentImagePath!,
                                          fit: BoxFit.cover,
                                        ),
                                      )
                                      : const Icon(
                                        Icons.add_a_photo,
                                        color: Colors.grey,
                                      ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Ảnh phân loại\n(Tùy chọn)',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // 👉 HÀNG NGANG 2: GIÁ VÀ KHO
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: priceController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Giá mới (VNĐ)',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: stockController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Kho mới',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Hủy'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _variants[index]['price'] =
                            double.tryParse(
                              priceController.text.trim().replaceAll(',', ''),
                            ) ??
                            variant['price'];
                        _variants[index]['stock'] =
                            int.tryParse(stockController.text.trim()) ??
                            variant['stock'];
                        _variants[index]['image_path'] = currentImagePath;
                      });
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Cập nhật'),
                  ),
                ],
              );
            },
          ),
    );
  }

  @override
  void dispose() {
    _discountController.dispose();
    _nameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _descriptionController.dispose();
    _categoryController.dispose();
    super.dispose();
  }
}
