import 'package:e_commerce/main.dart';
import 'package:e_commerce/services/cart_service.dart';
import 'package:e_commerce/utils/helpers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:e_commerce/services/auth_service.dart';
import 'package:e_commerce/screens/auth/login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _otpController = TextEditingController(); // Bộ gõ mã OTP Gmail

  bool _isLoading = false;
  bool _obscurePassword = true;

  // ✉️ LUỒNG XỬ LÝ CHÍNH: BẤM ĐĂNG KÝ -> GỬI OTP TRƯỚC
  Future<void> _handleRegisterClick() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() => _isLoading = true);

    final authService = Provider.of<AuthService>(context, listen: false);
    final email = _emailController.text.trim();

    // 1. Gọi API Backend gửi mã OTP về Gmail
    final isSent = await authService.sendOTPMail(email);

    setState(() => _isLoading = false);

    if (mounted) {
      if (isSent) {
        // 2. Nếu gửi thành công -> Kích hoạt hiển thị Dialog bắt nhập mã OTP
        _showRegisterOTPDialog();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🛑 Email đã tồn tại hoặc Máy chủ SMTP gặp sự cố!'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  // 🛡️ DIALOG XÁC THỰC MÃ OTP ĐĂNG KÝ
  void _showRegisterOTPDialog() {
    final email = _emailController.text.trim();
    final authService = Provider.of<AuthService>(context, listen: false);

    // 👉 LƯU LẠI: Context của màn hình gốc (Không bao giờ chết cho đến khi chuyển trang)
    final screenContext = context;

    showDialog(
      context: screenContext,
      barrierDismissible: false,
      builder: (dialogContext) {
        // 👉 ĐỔI TÊN: Context riêng của cửa sổ Dialog
        return StatefulBuilder(
          builder: (statefulContext, setDialogState) {
            // 👉 ĐỔI TÊN: Context của trạng thái nội bộ
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Column(
                children: [
                  Icon(
                    Icons.mark_email_read_outlined,
                    size: 48,
                    color: Colors.green,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Xác Thực Tạo Tài Khoản',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Vui lòng nhập mã OTP 6 số đã được gửi tới:\n$email',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.black54, fontSize: 13),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _otpController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 8,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: '000000',
                      hintStyle: TextStyle(color: Colors.grey.shade300),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                    ),
                  ),
                ],
              ),
              actionsAlignment: MainAxisAlignment.spaceBetween,
              actions: [
                TextButton(
                  onPressed: () {
                    _otpController.clear();
                    Navigator.pop(dialogContext); // Tắt bằng dialogContext
                  },
                  child: const Text(
                    'Hủy bỏ',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade700,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () async {
                    final otpCode = _otpController.text.trim();
                    if (otpCode.length == 6) {
                      // Gọi API đối chiếu OTP lên Django Backend
                      final isOtpCorrect = await authService.verifyOTPCode(
                        email,
                        otpCode,
                      );

                      if (statefulContext.mounted) {
                        if (isOtpCorrect) {
                          // 1. Tắt Dialog OTP bằng context của chính nó
                          Navigator.pop(dialogContext);
                          _otpController.clear();

                          // 2. Hiện Loading Dialog bằng context của màn hình chính
                          Helpers.showLoadingDialog(screenContext);

                          // 3. CHÍNH THỨC GỌI API REGISTER ĐỂ LƯU THÔNG TIN VÀO DATABASE
                          final success = await authService.register(
                            email,
                            _passwordController.text.trim(),
                            _nameController.text.trim(),
                          );

                          // 4. KIỂM TRA MÀN HÌNH CHÍNH CÒN SỐNG KHÔNG (Chắc chắn False sẽ không xảy ra nữa)
                          if (screenContext.mounted) {
                            Navigator.pop(screenContext); // Tắt Loading Dialog

                            if (success) {
                              Helpers.showLoadingDialog(
                                screenContext,
                              ); // Hiện lại loading mượt mà

                              final loginSuccess = await authService.login(
                                email,
                                _passwordController.text.trim(),
                              );

                              if (screenContext.mounted) {
                                Navigator.pop(
                                  screenContext,
                                ); // Tắt loading đăng nhập

                                if (loginSuccess) {
                                  // Khởi tạo giỏ hàng trống cho người dùng mới
                                  await Provider.of<CartService>(
                                    screenContext,
                                    listen: false,
                                  ).fetchCartFromServer();

                                  // Đẩy thẳng vào trang chủ và xóa sạch lịch sử màn hình trước đó
                                  Navigator.pushAndRemoveUntil(
                                    screenContext,
                                    MaterialPageRoute(
                                      builder: (context) => const MainScreen(),
                                    ),
                                    (route) =>
                                        false, // false nghĩa là không cho phép bấm nút "Back" quay lại trang đăng ký
                                  );

                                  ScaffoldMessenger.of(
                                    screenContext,
                                  ).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        '🎉 Xác thực thành công! Chào mừng bạn đến với hệ thống.',
                                      ),
                                      backgroundColor: Colors.green,
                                    ),
                                  );
                                } else {
                                  // Phương án dự phòng: Nếu lỗi đăng nhập ngầm thì vẫn đưa về trang Login
                                  Navigator.pushReplacement(
                                    screenContext,
                                    MaterialPageRoute(
                                      builder: (context) => const LoginScreen(),
                                    ),
                                  );
                                }
                              }
                            } else {
                              Helpers.showSnackBar(
                                screenContext,
                                'Tạo tài khoản thất bại tại bước lưu DB!',
                              );
                            }
                          }
                        } else {
                          ScaffoldMessenger.of(screenContext).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Mã OTP không chính xác hoặc đã hết hạn!',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    } else {
                      ScaffoldMessenger.of(screenContext).showSnackBar(
                        const SnackBar(
                          content: Text('Vui lòng nhập đủ 6 chữ số!'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  child: const Text(
                    'Xác nhận',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isWeb = size.width >= 800;

    return Scaffold(
      body: Row(
        children: [
          if (isWeb)
            Expanded(
              flex: 5,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Colors.green.shade800, Colors.teal.shade600],
                  ),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.assignment_ind_outlined,
                      size: 100,
                      color: Colors.white,
                    ),
                    SizedBox(height: 24),
                    Text(
                      'Tham Gia Hệ Thống C2C',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Xác thực an toàn thông qua cổng kết nối Gmail điện toán',
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),

          Expanded(
            flex: 5,
            child: Container(
              color: isWeb ? Colors.grey.shade50 : Colors.green.shade700,
              child: Center(
                child: Container(
                  width: 450,
                  margin: const EdgeInsets.all(24),
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _formKey,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: CircleAvatar(
                              radius: 32,
                              backgroundColor: Colors.green.shade50,
                              child: Icon(
                                Icons.person_add_alt_1_outlined,
                                size: 36,
                                color: Colors.green.shade700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Đăng Ký Thành Viên',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                          const SizedBox(height: 24),

                          // TÊN NGƯỜI DÙNG
                          TextFormField(
                            controller: _nameController,
                            decoration: InputDecoration(
                              labelText: 'Họ và tên của bạn',
                              prefixIcon: Icon(
                                Icons.face_outlined,
                                color: Colors.green.shade600,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              filled: true,
                              fillColor: Colors.grey.shade50,
                            ),
                            validator:
                                (val) =>
                                    val!.isEmpty
                                        ? 'Vui lòng điền họ và tên'
                                        : null,
                          ),
                          const SizedBox(height: 18),

                          // EMAIL ĐĂNG KÝ
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: 'Địa chỉ Email',
                              prefixIcon: Icon(
                                Icons.email_outlined,
                                color: Colors.green.shade600,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              filled: true,
                              fillColor: Colors.grey.shade50,
                            ),
                            validator:
                                (val) =>
                                    val!.isEmpty || !val.contains('@')
                                        ? 'Vui lòng nhập Email hợp lệ'
                                        : null,
                          ),
                          const SizedBox(height: 18),

                          // MẬT KHẨU
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              labelText: 'Mật khẩu',
                              prefixIcon: Icon(
                                Icons.lock_outline,
                                color: Colors.green.shade600,
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                ),
                                onPressed:
                                    () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              filled: true,
                              fillColor: Colors.grey.shade50,
                            ),
                            validator:
                                (val) =>
                                    val!.length < 6
                                        ? 'Mật khẩu phải từ 6 ký tự trở lên'
                                        : null,
                          ),
                          const SizedBox(height: 28),

                          // NÚT ĐĂNG KÝ CHÍNH
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed:
                                  _isLoading ? null : _handleRegisterClick,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green.shade800,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child:
                                  _isLoading
                                      ? const CircularProgressIndicator(
                                        color: Colors.white,
                                      )
                                      : const Text(
                                        'TIẾP TỤC ĐỂ NHẬN OTP GMAIL',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                            ),
                          ),
                          const SizedBox(height: 30),

                          // QUAY LẠI ĐĂNG NHẬP
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Đã có tài khoản? ',
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const LoginScreen(),
                                    ),
                                  );
                                },
                                child: Text(
                                  'Đăng nhập ngay',
                                  style: TextStyle(
                                    color: Colors.green.shade800,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _otpController.dispose();
    super.dispose();
  }
}
