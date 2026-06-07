import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:e_commerce/services/auth_service.dart';
import 'package:e_commerce/utils/api_constants.dart';

class CreateStoreScreen extends StatefulWidget {
  const CreateStoreScreen({super.key});

  @override
  State<CreateStoreScreen> createState() => _CreateStoreScreenState();
}

class _CreateStoreScreenState extends State<CreateStoreScreen> {
  final _formKey = GlobalKey<FormState>();
  int _currentStep = 0;
  bool _isLoading = false;

  // Controllers cho Step 1 - Thông tin cửa hàng
  final _storeNameController = TextEditingController();
  final _storeAddressController = TextEditingController();
  final _phoneNumberController = TextEditingController();
  final _emailController = TextEditingController();
  final _storeDescriptionController = TextEditingController();

  // Controllers cho Step 2 - Thông tin định danh
  final _idNumberController = TextEditingController();
  final _ownerNameController = TextEditingController();
  Uint8List? _frontIdBytes;
  Uint8List? _backIdBytes;
  final ImagePicker _imagePicker = ImagePicker();

  // Controllers cho Step 3 - Thông tin thuế/ngân hàng
  final _taxCodeController = TextEditingController();
  final _businessLicenseController = TextEditingController();
  String? _selectedTaxType;
  final _bankAccountController = TextEditingController();
  final _bankNameController = TextEditingController();

  Future<void> _pickImage(bool isFront) async {
    final XFile? image = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      imageQuality: 80,
    );

    if (image != null) {
      final bytes = await image.readAsBytes();

      setState(() {
        if (isFront) {
          _frontIdBytes = bytes;
        } else {
          _backIdBytes = bytes;
        }
      });
    }
  }

  // 👉 HÀM QUAN TRỌNG NHẤT: GỬI DỮ LIỆU VỀ DJANGO
  // 👉 HÀM QUAN TRỌNG NHẤT: GỬI DỮ LIỆU VỀ DJANGO
  Future<void> _completeRegistration() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final token = authService.currentUser?.token;

      if (token == null) throw Exception("Bạn cần đăng nhập lại");

      // 👉 1. CHỈ GỬI CÁC TRƯỜNG CHẮC CHẮN CÓ TRONG DJANGO
      final Map<String, dynamic> storeData = {
        'store_name':
            _storeNameController.text
                .trim(), // Đổi lại thành 'name' thay vì 'store_name'
        'address': _storeAddressController.text.trim(),
        'description': _storeDescriptionController.text.trim(),
        // Tạm thời comment các trường mới lại.
        // Khi nào bạn thêm các cột này vào Django Models, thì hãy mở ra nhé!
        'phone_number': _phoneNumberController.text.trim(),
        'email': _emailController.text.trim(),
        'owner_name': _ownerNameController.text.trim(),
        'id_number': _idNumberController.text.trim(),
        'tax_type': _selectedTaxType,
        'tax_code': _taxCodeController.text.trim(),
        'bank_account': _bankAccountController.text.trim(),
        'bank_name': _bankNameController.text.trim(),
      };

      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/stores/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: json.encode(storeData),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        // Thành công
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                '🎉 Đăng ký mở shop thành công! Vui lòng đăng nhập lại để cập nhật quyền.',
              ),
              backgroundColor: Colors.green,
            ),
          );
          await authService.logout();
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      } else {
        // 👉 2. IN NGUYÊN BẢN LỜI TỪ CHỐI CỦA DJANGO RA MÀN HÌNH
        final errorString = utf8.decode(response.bodyBytes);
        print("🛑 LỖI DJANGO: $errorString");
        throw Exception(errorString); // Hiện toàn bộ JSON lỗi lên thông báo đỏ
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Lỗi: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Đăng ký bán hàng'),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body:
          _isLoading
              ? const Center(
                child: CircularProgressIndicator(color: Colors.pink),
              )
              : Stepper(
                type: StepperType.vertical,
                currentStep: _currentStep,
                onStepContinue: () {
                  if (_currentStep < 2) {
                    setState(() => _currentStep += 1);
                  } else {
                    _completeRegistration();
                  }
                },
                onStepCancel: () {
                  if (_currentStep > 0) {
                    setState(() => _currentStep -= 1);
                  } else {
                    Navigator.pop(context);
                  }
                },
                steps: [
                  Step(
                    title: const Text('Thông tin cửa hàng'),
                    content: _buildStoreInfoStep(),
                    isActive: _currentStep >= 0,
                  ),
                  Step(
                    title: const Text('Định danh chủ shop'),
                    content: _buildIdentityStep(),
                    isActive: _currentStep >= 1,
                  ),
                  Step(
                    title: const Text('Thông tin thanh toán'),
                    content: _buildTaxInfoStep(),
                    isActive: _currentStep >= 2,
                  ),
                ],
              ),
    );
  }

  Widget _buildStoreInfoStep() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          _buildTextField(_storeNameController, 'Tên cửa hàng *', Icons.store),
          const SizedBox(height: 12),
          _buildTextField(
            _storeAddressController,
            'Địa chỉ lấy hàng *',
            Icons.location_on,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            _phoneNumberController,
            'Số điện thoại shop *',
            Icons.phone,
            keyboard: TextInputType.phone,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            _emailController,
            'Email liên hệ *',
            Icons.email,
            keyboard: TextInputType.emailAddress,
          ),
        ],
      ),
    );
  }

  Widget _buildIdentityStep() {
    return Column(
      children: [
        _buildTextField(
          _ownerNameController,
          'Họ tên chủ shop (theo CCCD) *',
          Icons.person,
        ),
        const SizedBox(height: 12),
        _buildTextField(
          _idNumberController,
          'Số CCCD (12 số) *',
          Icons.badge,
          keyboard: TextInputType.number,
        ),
        const SizedBox(height: 16),
        const Text(
          "Hình ảnh CCCD (Mặt trước & sau)",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildIdPicker(
                "Mặt trước",
                _frontIdBytes,
                () => _pickImage(true),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildIdPicker(
                "Mặt sau",
                _backIdBytes,
                () => _pickImage(false),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTaxInfoStep() {
    return Column(
      children: [
        _buildTextField(
          _bankNameController,
          'Tên ngân hàng *',
          Icons.account_balance,
        ),
        const SizedBox(height: 12),
        _buildTextField(
          _bankAccountController,
          'Số tài khoản *',
          Icons.numbers,
          keyboard: TextInputType.number,
        ),
        const SizedBox(height: 12),
        _buildTextField(
          _taxCodeController,
          'Mã số thuế (nếu có)',
          Icons.description,
        ),
      ],
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType keyboard = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      validator:
          (value) =>
              (value == null || value.isEmpty) ? "Không được bỏ trống" : null,
    );
  }

  Widget _buildIdPicker(
    String label,
    Uint8List? imageBytes,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 100,
        decoration: BoxDecoration(
          color: Colors.grey[100],
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(8),
        ),
        child:
            imageBytes != null
                ? ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(imageBytes, fit: BoxFit.cover),
                )
                : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.add_a_photo, color: Colors.grey),
                    Text(
                      label,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
      ),
    );
  }

  @override
  void dispose() {
    // Giải phóng bộ nhớ cho tất cả controllers
    _storeNameController.dispose();
    _storeAddressController.dispose();
    _phoneNumberController.dispose();
    _emailController.dispose();
    _storeDescriptionController.dispose();
    _idNumberController.dispose();
    _ownerNameController.dispose();
    _taxCodeController.dispose();
    _businessLicenseController.dispose();
    _bankAccountController.dispose();
    _bankNameController.dispose();
    super.dispose();
  }
}
