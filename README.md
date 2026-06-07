# C2C E-commerce Platform

Dự án nền tảng thương mại điện tử C2C (Consumer-to-Consumer) được xây dựng nhằm kết nối người bán và người mua, cho phép người bán quản lý gian hàng, sản phẩm, mã giảm giá và quản lý đơn hàng.

## Công nghệ sử dụng

### Backend
- **Framework:** Django & Django REST Framework
- **Database:** PostgreSQL
- **Deployment:** Render

### Frontend
- **Framework:** Flutter & Dart
- **State Management:** Provider
- **Networking:** HTTP Client
- **Local Storage:** SharedPreferences

---

## Hướng dẫn cài đặt

### 1. Backend (Django)
```bash
# Clone dự án
git clone <link-repo-backend>
cd backend

# Tạo và kích hoạt môi trường ảo
python -m venv venv
# Windows:
venv\Scripts\activate
# Linux/Mac:
source venv/bin/activate

# Cài đặt thư viện
pip install -r requirements.txt


# Cấu hình Database: Cài đặt PostgreSQL và thiết lập các biến môi trường trong file .env (DB URL, Cloudinary).

# Chạy Migration:

python manage.py makemigrations
python manage.py migrate


# Chạy server:
python manage.py runserver
```
### 2.  Frontend (Flutter)
Clone dự án:
```bash
git clone <link-repo-frontend>
cd e_commerce

# Cài đặt thư viện:
flutter pub get

# Cấu hình API: Mở file lib/utils/api_constants.dart. Thay đổi host thành địa chỉ IP server hoặc URL của Backend trên Render.

#Chạy ứng dụng:
flutter run
```
### 3. Các tính năng chính

- Quản lý người dùng: Đăng ký, đăng nhập.

- Gian hàng (Store): Người dùng có thể đăng ký làm người bán, quản lý sản phẩm.

- Sản phẩm: Tìm kiếm, lọc theo giá, danh mục, phân trang.

- Giỏ hàng & Đặt hàng: Tính toán phí ship, thanh toán, đánh giá.

- Mã giảm giá (Voucher):

    + Tạo mã (Giảm cố định, % hoặc Freeship).

    + Giới hạn lượt dùng và mức giảm tối đa.

    + Áp dụng mã thông minh (tự lọc mã khả dụng dựa trên sản phẩm trong giỏ).

    + Đồng bộ dữ liệu: Cơ chế cập nhật lượt dùng (Atomic Update) tránh xung đột khi đặt hàng.
