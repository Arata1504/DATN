class ApiConstants {
  static String get host => 'https://ecomhub-6vca.onrender.com';
  //static String get host => 'http://localhost:8000';

  // Các đường dẫn sẽ tự động ghép với host ở trên
  static String get baseUrl => '$host/api';
  static String get mediaUrl => host;

  static String get login => '$baseUrl/auth/login/';
  static String get register => '$baseUrl/auth/register/';
  static String get stores => '$baseUrl/stores/';
  static String get products => '$baseUrl/products/';
  static String get orders => '$baseUrl/orders/';
  static String get cart => '$baseUrl/cart/';
  static String get review => '$baseUrl/reviews/';
  static String get vouchers => '$baseUrl/vouchers/';
}
