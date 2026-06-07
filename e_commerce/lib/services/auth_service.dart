import 'dart:convert';
import 'package:e_commerce/main.dart';
import 'package:e_commerce/models/user.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_commerce/utils/api_constants.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService with ChangeNotifier {
  User? _currentUser;
  User? get currentUser => _currentUser;

  bool get isAuth => _currentUser != null;
  bool get isSeller => _currentUser?.role == 'seller';

  String? _token;
  String? _userId;

  String? get token => _token;

  bool _isWebListenerAdded = false;

  bool _isGoogleInitialized = false;

  Future<void> initGoogleSignIn() async {
    if (!_isGoogleInitialized) {
      await GoogleSignIn.instance.initialize(
        clientId:
            '212535286652-0vniohj0lult5drgpuf5ig4snq69ks6e.apps.googleusercontent.com',
        serverClientId:
            kIsWeb
                ? null
                : '212535286652-0vniohj0lult5drgpuf5ig4snq69ks6e.apps.googleusercontent.com',
      );
      _isGoogleInitialized = true;
    }
  }

  Future<bool> signInWithGoogle() async {
    try {
      // 1. KHỞI TẠO GOOGLE SIGN IN (Viết theo chuẩn mới)
      await initGoogleSignIn();

      // 2. MỞ BẢNG CHỌN TÀI KHOẢN (Dùng hàm authenticate thay vì signIn)
      // Lưu ý: Hàm này không trả về null, nếu người dùng bấm Hủy nó sẽ nhảy thẳng xuống catch
      final GoogleSignInAccount googleUser =
          await GoogleSignIn.instance.authenticate();

      // 3. LẤY THÔNG TIN XÁC THỰC (idToken)
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final String? idToken = googleAuth.idToken;

      if (idToken == null) return false;

      // 4. GỬI LÊN DJANGO BACKEND CỦA BẠN
      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/auth/google/'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'idToken': idToken}),
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);

        _token = responseData['access'];
        _userId = responseData['user_id'].toString();

        _currentUser = User(
          id: _userId!,
          email: responseData['email'] ?? '',
          username: responseData['name'] ?? '',
          role: responseData['role'] ?? 'customer',
          token: _token,
          createdAt: DateTime.now(),
          lastLogin:
              responseData['last_login'] != null
                  ? DateTime.parse(responseData['last_login'])
                  : DateTime.now(),
        );

        final prefs = await SharedPreferences.getInstance();
        prefs.setString('user_token', _token!);
        prefs.setString('user_id', _userId!);
        prefs.setString('user_email', responseData['email'] ?? '');
        prefs.setString(
          'user_name',
          responseData['name'] ?? 'Khách hàng Google',
        );
        prefs.setString('user_role', responseData['role'] ?? 'customer');
        prefs.setString(
          'user_last_login',
          responseData['last_login'] ?? DateTime.now().toIso8601String(),
        );

        notifyListeners();
        return true;
      }
      return false;
    } on GoogleSignInException catch (e) {
      // Bắt lỗi riêng nếu người dùng bấm nút Hủy không đăng nhập nữa
      print('Người dùng hủy đăng nhập hoặc lỗi Google: ${e.code}');
      return false;
    } catch (e) {
      print('Lỗi đăng nhập Google: $e');
      return false;
    }
  }

  void listenToWebGoogleLogin(BuildContext context) async {
    // Chỉ bật radar nếu đang chạy trên Web và chưa bật bao giờ
    if (kIsWeb && !_isWebListenerAdded) {
      await initGoogleSignIn();
      _isWebListenerAdded = true;

      GoogleSignIn.instance.authenticationEvents.listen((event) async {
        // Kiểm tra xem sự kiện có phải là Đăng nhập (SignIn) không
        if (event.toString().contains('SignIn')) {
          try {
            // Lấy tài khoản và idToken
            final user = (event as dynamic).user;
            final auth = await user.authentication;
            final String? idToken = auth.idToken;

            if (idToken != null) {
              // 👉 1. Gửi idToken lên Django Backend
              final response = await http.post(
                Uri.parse('${ApiConstants.baseUrl}/auth/google/'),
                headers: {'Content-Type': 'application/json'},
                body: json.encode({'idToken': idToken}),
              );

              if (response.statusCode == 200) {
                final responseData = json.decode(response.body);
                // 👉 2. Lưu thông tin (Copy y hệt đoạn lưu của Android xuống)
                _token = responseData['access'];
                _userId = responseData['user_id'].toString();

                _currentUser = User(
                  id: _userId!,
                  email: responseData['email'] ?? '',
                  username: responseData['name'] ?? '',
                  role: responseData['role'] ?? 'customer',
                  token: _token,
                  createdAt: DateTime.now(),
                  lastLogin:
                      responseData['last_login'] != null
                          ? DateTime.parse(responseData['last_login'])
                          : DateTime.now(),
                );

                final prefs = await SharedPreferences.getInstance();
                prefs.setString('user_token', _token!);
                prefs.setString('user_id', _userId!);
                prefs.setString('user_email', responseData['email'] ?? '');
                prefs.setString(
                  'user_name',
                  responseData['name'] ?? 'Khách hàng Google',
                );
                prefs.setString(
                  'user_role',
                  responseData['role'] ?? 'customer',
                );
                prefs.setString(
                  'user_last_login',
                  responseData['last_login'] ??
                      DateTime.now().toIso8601String(),
                );

                notifyListeners();

                // 👉 3. Chuyển thẳng sang trang chủ
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const MainScreen()),
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Đăng nhập thành công!')),
                );
              } else {
                // 👉 THÊM DÒNG NÀY ĐỂ XEM DJANGO TRẢ VỀ LỖI GÌ
                print(
                  'Backend từ chối token. Lỗi: ${response.statusCode} - ${response.body}',
                );
              }
            }
          } catch (e) {
            print('Lỗi gọi API Google Web: $e');
          }
        }
      });
    }
  }

  // 1. Đăng ký
  Future<bool> register(String email, String password, String username) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.register),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'email': email,
          'password': password,
          'username': username,
          'role': 'customer', // Mặc định là khách hàng
        }),
      );

      if (response.statusCode == 201) {
        return true; // Đăng ký thành công
      } else {
        print('Lỗi đăng ký: ${response.body}');
        return false;
      }
    } catch (e) {
      print('Lỗi kết nối: $e');
      return false;
    }
  }

  // 2. Đăng nhập
  Future<bool> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConstants.login),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': email, 'password': password}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _token = data['access'];
        _userId = data['user_id'].toString();

        final prefs = await SharedPreferences.getInstance();

        await prefs.setString('user_token', _token!);
        await prefs.setString('user_id', _userId!);
        await prefs.setString('user_email', email);
        await prefs.setString('user_name', data['username'] ?? 'Khách hàng');
        await prefs.setString('user_role', data['role'] ?? 'customer');
        await prefs.setString(
          'user_created_at',
          data['created_at'] ?? DateTime.now().toIso8601String(),
        );
        await prefs.setString('user_phone', data['phone'] ?? '');
        await prefs.setString('user_address', data['address'] ?? '');
        await prefs.setString('user_avatar', data['avatar'] ?? '');

        _currentUser = User(
          id: _userId!,
          email: email,
          username: data['username'] ?? 'Khách hàng',
          role: data['role'] ?? 'customer',
          createdAt:
              data['created_at'] != null
                  ? DateTime.parse(data['created_at'])
                  : DateTime.now(),
          token: _token,
          phone: data['phone'],
          address: data['address'],
          lastLogin:
              data['last_login'] != null
                  ? DateTime.parse(data['last_login'])
                  : DateTime.now(),
          avatarUrl: prefs.getString('user_avatar') ?? '',
        );
        notifyListeners();
        try {
          await http.put(
            Uri.parse('${ApiConstants.baseUrl}/chats/update-status/'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization':
                  'Token $_token', // Đảm bảo đúng định dạng Bearer hoặc Token
            },
            body: jsonEncode({'is_online': true}),
          );
        } catch (e) {
          print("Lỗi báo online khi login: $e");
        }
        return true;
      }
      return false;
    } catch (e) {
      print('Lỗi đăng nhập: $e');
      return false;
    }
  }

  // 3. Đăng xuất
  Future<void> logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');

      // 1. GỌI API KHI VẪN CÒN TOKEN
      if (token != null) {
        await http.put(
          Uri.parse('${ApiConstants.baseUrl}/chats/update-status/'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization':
                'Token $token', // Phải dùng Token vì bạn config trong settings.py
          },
          body: jsonEncode({'is_online': false}),
        );
      }
    } catch (e) {
      print("Lỗi báo offline: $e");
    }

    // 2. MỚI XÓA TOKEN SAU KHI GỌI XONG API
    await _clearToken();
    notifyListeners();
  }

  // 4. Tự động đăng nhập (Khi bật App lại)
  Future<void> tryAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey('user_token')) return;

    _token = prefs.getString('user_token');
    _userId = prefs.getString('user_id');
    _currentUser = User(
      id: _userId ?? '',
      email: prefs.getString('user_email') ?? '',
      username: prefs.getString('user_name') ?? 'Khách hàng',
      role: prefs.getString('user_role') ?? 'customer',
      createdAt: DateTime.parse(
        prefs.getString('user_created_at') ?? DateTime.now().toIso8601String(),
      ),
      token: _token,
      phone: prefs.getString('user_phone'),
      address: prefs.getString('user_address'),
      lastLogin:
          prefs.getString('user_last_login') != null &&
                  prefs.getString('user_last_login')!.isNotEmpty
              ? DateTime.tryParse(prefs.getString('user_last_login')!)
              : null,
      avatarUrl: prefs.getString('user_avatar') ?? '',
    );
    notifyListeners();
  }

  Future<String?> uploadAvatar(Uint8List imageBytes, String fileName) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse(
          '${ApiConstants.baseUrl}/update-avatar/',
        ), // Đường dẫn API vừa tạo
      );

      // Thêm Token để Django biết bạn là ai
      request.headers['Authorization'] = 'Token $_token';

      // Đóng gói mảng byte ảnh thành file để gửi đi
      request.files.add(
        http.MultipartFile.fromBytes(
          'avatar', // Phải khớp với tên 'avatar' trong request.FILES bên Django
          imageBytes,
          filename: fileName,
        ),
      );

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final newUrl = data['avatar_url']; // Lấy link ảnh từ Django

        // 👉 THÊM 2 DÒNG NÀY ĐỂ LƯU VÀO MÁY
        final prefs = await SharedPreferences.getInstance();
        prefs.setString('user_avatar', newUrl);

        return newUrl;
      } else {
        // 👉 IN RA LỖI NẾU DJANGO TỪ CHỐI
        print('🛑 Lỗi từ Django: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      print('Lỗi upload ảnh: $e');
      return null;
    }
  }

  Future<Map<String, String>> getUserDetails() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'username':
          prefs.getString('user_name') ??
          'Khách hàng', // Cần lưu cái này lúc login
      'email': prefs.getString('user_email') ?? 'Chưa cập nhật',
      'role': prefs.getString('user_role') ?? 'customer',
      'avatar': prefs.getString('user_avatar') ?? '', // Lấy link avatar nếu có
    };
  }

  Future<void> _clearToken() async {
    final prefs = await SharedPreferences.getInstance();

    // 👉 XÓA ĐÚNG CÁC KEY ĐÃ LƯU TRONG HÀM LOGIN & GOOGLE LOGIN
    await prefs.remove('user_token');
    await prefs.remove('user_id');
    await prefs.remove('user_email');
    await prefs.remove('user_name');
    await prefs.remove('user_role');
    await prefs.remove('user_created_at');
    await prefs.remove('user_phone');
    await prefs.remove('user_address');
    await prefs.remove('user_avatar');
    await prefs.remove('user_last_login');

    // Reset lại các biến trong class
    _token = null;
    _userId = null;
    _currentUser = null;

    notifyListeners(); // Cập nhật lại UI ngay lập tức
  }

  // ✉️ HÀM GỬI YÊU CẦU ĐẾN BACKEND ĐỂ BẮN OTP VỀ GMAIL
  Future<bool> sendOTPMail(String email) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/auth/send-otp/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      );

      if (response.statusCode == 200) {
        print('✉️ Backend thông báo: Đã gửi OTP Gmail.');
        return true;
      } else {
        final errorData = jsonDecode(response.body);
        print('🛑 Lỗi gửi OTP: ${errorData['error']}');
        return false;
      }
    } catch (e) {
      print('Lỗi kết nối API gửi OTP: $e');
      return false;
    }
  }

  // ✉️ HÀM GỬI MÃ KHÁCH HÀNG NHẬP LÊN SERVER ĐỂ KIỂM TRA ĐỐI CHIẾU
  Future<bool> verifyOTPCode(String email, String otpCode) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConstants.baseUrl}/auth/verify-otp/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'otp_code': otpCode}),
      );

      if (response.statusCode == 200) {
        print('🎉 Xác thực mã OTP thành công từ hệ thống.');
        return true;
      } else {
        final errorData = jsonDecode(response.body);
        print('🛑 Mã OTP không hợp lệ: ${errorData['error']}');
        return false;
      }
    } catch (e) {
      print('Lỗi kết nối API xác thực OTP: $e');
      return false;
    }
  }
}
