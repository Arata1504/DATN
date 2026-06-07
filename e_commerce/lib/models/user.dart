class User {
  final String id;
  final String email;
  final String username;
  final String role;
  final DateTime createdAt;
  final String? phone;
  final String? address;
  final String? avatarUrl;
  final String? token;
  final DateTime? lastLogin;

  User({
    required this.id,
    required this.email,
    required this.username,
    required this.role,
    required this.createdAt,
    this.phone,
    this.address,
    this.avatarUrl,
    required this.token, // Thêm token vào constructor
    this.lastLogin,
  });

  factory User.fromJson(Map<String, dynamic> json, String token) {
    return User(
      id: json['id'].toString(),
      email: json['email'],
      username: json['username'],
      role: json['role'],
      phone: json['phone'],
      address: json['address'],
      avatarUrl: json['avatarUrl'],
      token: token,
      createdAt:
          json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt']) ?? DateTime.now()
              : DateTime.now(),
      lastLogin:
          json['lastLogin'] != null
              ? DateTime.tryParse(json['lastLogin'])
              : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'username': username,
      'role': role,
      'createdAt': createdAt,
      'phone': phone,
      'address': address,
      'avatarUrl': avatarUrl,
      'lastLogin': lastLogin,
    };
  }
}
