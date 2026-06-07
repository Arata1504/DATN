import 'package:e_commerce/main.dart';
import 'package:e_commerce/services/cart_service.dart';
import 'package:e_commerce/utils/helpers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:e_commerce/services/auth_service.dart';
import 'package:e_commerce/screens/auth/register_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in_web/web_only.dart' as web;

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _otpController =
      TextEditingController(); // Bộ điều khiển cho mã OTP Gmail

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _isGoogleReady = false;

  @override
  void initState() {
    super.initState();
    _prepareGoogleSignIn();
  }

  Future<void> _prepareGoogleSignIn() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    await authService.initGoogleSignIn();
    authService.listenToWebGoogleLogin(context);
    if (mounted) {
      setState(() {
        _isGoogleReady = true;
      });
    }
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() => _isLoading = true);

    final authService = Provider.of<AuthService>(context, listen: false);
    final success = await authService.login(
      _emailController.text.trim(),
      _passwordController.text.trim(),
    );

    if (mounted) {
      setState(() => _isLoading = false);
      if (success) {
        await Provider.of<CartService>(
          context,
          listen: false,
        ).fetchCartFromServer();
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const MainScreen()),
          (route) => false,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🎉 Đăng nhập hệ thống thành công!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        _showErrorSnackBar('Tài khoản hoặc mật khẩu không chính xác.');
      }
    }
  }

  // 🛡️ CHỨC NĂNG MỚI: HIỂN THỊ KHUNG XÁC THỰC MÃ OTP QUA GMAIL
  void _showOTPVerificationDialog() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _showErrorSnackBar(
        'Vui lòng điền địa chỉ Email hợp lệ trước khi nhận mã!',
      );
      return;
    }

    // 1. Hiện thông báo đang xử lý và kích hoạt gửi OTP qua hàm của AuthService
    Helpers.showSnackBar(context, '✉️ Đang gửi mã OTP đến hòm thư $email...');
    final authService = Provider.of<AuthService>(context, listen: false);

    final isSent = await authService.sendOTPMail(email);
    if (!isSent) {
      _showErrorSnackBar(
        'Gửi mã OTP thất bại! Email không tồn tại hoặc lỗi máy chủ.',
      );
      return;
    }

    // 2. Nếu Backend báo gửi thành công -> Mở Dialog nhập mã 6 số
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Column(
                children: [
                  Icon(
                    Icons.mark_email_read_outlined,
                    size: 48,
                    color: Colors.blue,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Xác thực Gmail OTP',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Mã xác thực đã được gửi tới:\n$email',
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
                    Navigator.pop(context);
                  },
                  child: const Text(
                    'Hủy bỏ',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade700,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () async {
                    final otpCode = _otpController.text.trim();
                    if (otpCode.length == 6) {
                      // Gọi API đối chiếu mã OTP lên Django
                      final isCorrect = await authService.verifyOTPCode(
                        email,
                        otpCode,
                      );
                      if (context.mounted) {
                        if (isCorrect) {
                          Navigator.pop(context);
                          _otpController.clear();
                          Helpers.showSnackBar(
                            context,
                            '⚡ Xác thực thành công! Hệ thống đang xử lý bước tiếp theo...',
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Mã OTP nhập vào không chính xác hoặc hết hạn!',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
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

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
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
                    colors: [Colors.blue.shade800, Colors.teal.shade600],
                  ),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.shopping_cart_checkout_outlined,
                      size: 100,
                      color: Colors.white,
                    ),
                    SizedBox(height: 24),
                    Text(
                      'E-Commerce C2C Platform',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Kết nối giao thương thời gian thực an toàn và nhanh chóng',
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),

          Expanded(
            flex: 5,
            child: Container(
              color: isWeb ? Colors.grey.shade50 : Colors.blue.shade700,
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
                              backgroundColor: Colors.blue.shade50,
                              child: Icon(
                                Icons.storefront_outlined,
                                size: 36,
                                color: Colors.blue.shade700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          // 👉 ĐÃ SỬA: Thay đổi TextAlign.center và sửa mã màu Colors.black chuẩn xác
                          const Text(
                            'Đăng Nhập Hệ Thống',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                          const SizedBox(height: 24),

                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: 'Địa chỉ Email',
                              prefixIcon: Icon(
                                Icons.email_outlined,
                                color: Colors.blue.shade600,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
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

                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              labelText: 'Mật khẩu ứng dụng',
                              prefixIcon: Icon(
                                Icons.lock_outline,
                                color: Colors.blue.shade600,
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
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              filled: true,
                              fillColor: Colors.grey.shade50,
                            ),
                            validator:
                                (val) =>
                                    val!.length < 6
                                        ? 'Mật khẩu phải tối thiểu có 6 ký tự'
                                        : null,
                          ),

                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _showOTPVerificationDialog,
                              child: Text(
                                'Quên mật khẩu hoặc Đăng nhập bằng OTP?',
                                style: TextStyle(
                                  color: Colors.blue.shade800,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _login,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue.shade800,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 2,
                              ),
                              child:
                                  _isLoading
                                      ? const CircularProgressIndicator(
                                        color: Colors.white,
                                      )
                                      : const Text(
                                        'XÁC NHẬN ĐĂNG NHẬP',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                            ),
                          ),
                          const SizedBox(height: 32),

                          Row(
                            children: [
                              Expanded(
                                child: Divider(color: Colors.grey.shade300),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Text(
                                  'Hoặc kết nối qua',
                                  style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Divider(color: Colors.grey.shade300),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          kIsWeb
                              ? (_isGoogleReady
                                  ? SizedBox(
                                    width: double.infinity,
                                    height: 48,
                                    child: web.renderButton(),
                                  )
                                  : const Center(
                                    child: CircularProgressIndicator(),
                                  ))
                              // 👉 ĐÃ SỬA: Gọi thông qua Provider.of trực tiếp tránh lỗi Undefined authService
                              : OutlinedButton.icon(
                                onPressed: () async {
                                  setState(() => _isLoading = true);
                                  final success =
                                      await Provider.of<AuthService>(
                                        context,
                                        listen: false,
                                      ).signInWithGoogle();
                                  setState(() => _isLoading = false);
                                  if (success) {
                                    Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const MainScreen(),
                                      ),
                                    );
                                  } else {
                                    _showErrorSnackBar(
                                      'Đăng nhập thông qua Google thất bại!',
                                    );
                                  }
                                },
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  side: BorderSide(color: Colors.grey.shade300),
                                ),
                                icon: Image.network(
                                  'https://upload.wikimedia.org/wikipedia/commons/thumb/c/c1/Google_%22G%22_logo.svg/120px-Google_%22G%22_logo.svg.png',
                                  height: 22,
                                ),
                                label: const Text(
                                  'Tài khoản Google',
                                  style: TextStyle(
                                    color: Colors.black87,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                          const SizedBox(height: 32),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Thành viên mới? ',
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(
                                      builder:
                                          (context) => const RegisterScreen(),
                                    ),
                                  );
                                },
                                child: Text(
                                  'Đăng ký tài khoản',
                                  style: TextStyle(
                                    color: Colors.blue.shade800,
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
    _emailController.dispose();
    _passwordController.dispose();
    _otpController.dispose();
    super.dispose();
  }
}
