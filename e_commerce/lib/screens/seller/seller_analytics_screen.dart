import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:e_commerce/services/order_service.dart';
import 'package:e_commerce/services/product_service.dart';
import 'package:e_commerce/services/auth_service.dart';
import 'package:e_commerce/models/order.dart';
import 'package:e_commerce/models/product.dart';

class SellerAnalyticsScreen extends StatefulWidget {
  const SellerAnalyticsScreen({super.key});

  @override
  State<SellerAnalyticsScreen> createState() => _SellerAnalyticsScreenState();
}

class _SellerAnalyticsScreenState extends State<SellerAnalyticsScreen> {
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 7));
  DateTime _endDate = DateTime.now();
  bool _isMonthlyView = false;

  List<Order> _orders = [];
  List<Product> _products = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _showMonthPicker() async {
    final List<String> months = List.generate(12, (i) => 'Tháng ${i + 1}');
    final int? selectedMonth = await showDialog<int>(
      context: context,
      builder:
          (context) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text(
              'Chọn tháng thống kê',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: months.length,
                itemBuilder:
                    (context, index) => ListTile(
                      title: Text(
                        months[index],
                        style: const TextStyle(fontSize: 16),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right,
                        size: 20,
                        color: Colors.grey,
                      ),
                      onTap: () => Navigator.pop(context, index + 1),
                    ),
              ),
            ),
          ),
    );

    if (selectedMonth != null) {
      setState(() {
        final now = DateTime.now();
        _startDate = DateTime(now.year, selectedMonth, 1);
        _endDate = DateTime(now.year, selectedMonth + 1, 0);
      });
    }
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final token =
          Provider.of<AuthService>(context, listen: false).currentUser?.token;
      if (token == null) return;

      final results = await Future.wait([
        Provider.of<OrderService>(
          context,
          listen: false,
        ).fetchSellerOrders(token),
        Provider.of<ProductService>(
          context,
          listen: false,
        ).fetchMyStoreProducts(token),
      ]);

      if (mounted) {
        setState(() {
          _orders = results[0] as List<Order>;
          _products = results[1] as List<Product>;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Thống kê kinh doanh'),
          backgroundColor: Theme.of(context).primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final filteredOrders = _filterOrdersByDate(_orders);
    final analytics = _calculateAnalytics(filteredOrders, _products);
    final revenueData = _calculateRevenueData(filteredOrders);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9), // Màu nền xám nhạt hiện đại
      appBar: AppBar(
        title: const Text(
          'Thống kê kinh doanh',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list_rounded),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: (value) {
              if (value == 'select_month') {
                _showMonthPicker();
              } else {
                setState(() {
                  switch (value) {
                    case '7_days':
                      _startDate = DateTime.now().subtract(
                        const Duration(days: 7),
                      );
                      break;
                    case '30_days':
                      _startDate = DateTime.now().subtract(
                        const Duration(days: 30),
                      );
                      break;
                    case 'all_time':
                      _startDate = DateTime(2020);
                      break;
                  }
                  _endDate = DateTime.now();
                });
              }
            },
            itemBuilder:
                (context) => [
                  const PopupMenuItem(
                    value: '7_days',
                    child: Text('7 ngày qua'),
                  ),
                  const PopupMenuItem(
                    value: '30_days',
                    child: Text('30 ngày qua'),
                  ),
                  const PopupMenuItem(
                    value: 'select_month',
                    child: Text('Chọn tháng cụ thể'),
                  ),
                  const PopupMenuItem(
                    value: 'all_time',
                    child: Text('Tất cả thời gian'),
                  ),
                ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPeriodBadge(),
            const SizedBox(height: 20),

            // 1. TỔNG QUAN (HERO CARDS)
            _buildOverviewCards(analytics),
            const SizedBox(height: 24),

            // 2. BIỂU ĐỒ DOANH THU (BAR CHART)
            _buildBarChartCard(revenueData),
            const SizedBox(height: 24),

            // 3. TỈ LỆ ĐƠN HÀNG (PIE CHART)
            _buildPieChartCard(filteredOrders),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // Bảng thông báo thời gian siêu mượt
  Widget _buildPeriodBadge() {
    String label =
        '${DateFormat('dd/MM/yyyy').format(_startDate)} – ${DateFormat('dd/MM/yyyy').format(_endDate)}';
    if (_startDate.year == 2020) label = 'Toàn bộ thời gian hoạt động';

    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.calendar_month_rounded,
              size: 18,
              color: Theme.of(context).primaryColor,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Nút gạt (Toggle) Doanh thu
  Widget _buildRevenueToggle() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2F5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _toggleBtn('Ngày', !_isMonthlyView),
          _toggleBtn('Tháng', _isMonthlyView),
        ],
      ),
    );
  }

  Widget _toggleBtn(String text, bool active) {
    return GestureDetector(
      onTap: () => setState(() => _isMonthlyView = (text == 'Tháng')),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: active ? Colors.blueAccent : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          boxShadow:
              active
                  ? [const BoxShadow(color: Colors.black12, blurRadius: 4)]
                  : [],
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: active ? FontWeight.bold : FontWeight.w500,
            color: active ? Colors.white : Colors.grey[600],
          ),
        ),
      ),
    );
  }

  // --- LOGIC LỌC DỮ LIỆU ---

  List<Order> _filterOrdersByDate(List<Order> orders) {
    return orders.where((order) {
      return order.createdAt.isAfter(
            _startDate.subtract(const Duration(seconds: 1)),
          ) &&
          order.createdAt.isBefore(_endDate.add(const Duration(days: 1)));
    }).toList();
  }

  Map<String, dynamic> _calculateAnalytics(
    List<Order> orders,
    List<Product> products,
  ) {
    double totalRevenue = 0;
    int completedOrders = 0;
    for (final order in orders) {
      if (order.status == 'completed' || order.status == 'delivered') {
        totalRevenue += order.totalAmount;
        completedOrders++;
      }
    }
    double conversionRate =
        orders.isNotEmpty ? (completedOrders / orders.length) * 100 : 0;
    return {
      'totalRevenue': totalRevenue,
      'totalOrders': orders.length,
      'completedOrders': completedOrders,
      'conversionRate': conversionRate,
    };
  }

  List<MapEntry<String, double>> _calculateRevenueData(List<Order> orders) {
    final Map<String, double> map = {};
    for (final order in orders) {
      if (order.status == 'completed' || order.status == 'delivered') {
        final key =
            _isMonthlyView
                ? DateFormat('MM/yyyy').format(order.createdAt)
                : DateFormat('dd/MM').format(order.createdAt);
        map[key] = (map[key] ?? 0) + order.totalAmount;
      }
    }
    var entries = map.entries.toList();
    return entries;
  }

  // --- GIAO DIỆN BIỂU ĐỒ TRÒN ---

  Widget _buildPieChartCard(List<Order> orders) {
    final statusCount = <String, int>{
      'completed': 0,
      'delivered': 0,
      'cancelled': 0,
      'pending': 0,
      'processing': 0,
      'shipped': 0,
    };
    for (final o in orders) {
      statusCount[o.status] = (statusCount[o.status] ?? 0) + 1;
    }

    int successCount =
        (statusCount['completed'] ?? 0) + (statusCount['delivered'] ?? 0);
    int cancelCount = statusCount['cancelled'] ?? 0;
    int processingCount =
        (statusCount['pending'] ?? 0) +
        (statusCount['processing'] ?? 0) +
        (statusCount['shipped'] ?? 0);

    final total = successCount + cancelCount + processingCount;

    final sections = <PieChartSectionData>[];
    if (successCount > 0) {
      sections.add(
        PieChartSectionData(
          color: const Color(0xFF10B981),
          value: successCount.toDouble(),
          radius: 50,
          title: '${((successCount / total) * 100).toStringAsFixed(0)}%',
          titleStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      );
    }
    if (processingCount > 0) {
      sections.add(
        PieChartSectionData(
          color: const Color(0xFFF59E0B),
          value: processingCount.toDouble(),
          radius: 50,
          title: '${((processingCount / total) * 100).toStringAsFixed(0)}%',
          titleStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      );
    }
    if (cancelCount > 0) {
      sections.add(
        PieChartSectionData(
          color: const Color(0xFFEF4444),
          value: cancelCount.toDouble(),
          radius: 50,
          title: '${((cancelCount / total) * 100).toStringAsFixed(0)}%',
          titleStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tỉ lệ trạng thái đơn hàng',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          total == 0
              ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'Chưa có phát sinh đơn hàng',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              )
              : Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: SizedBox(
                      height: 160,
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 3,
                          centerSpaceRadius: 35,
                          sections: sections,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildLegendItem(
                          'Thành công',
                          const Color(0xFF10B981),
                          successCount,
                          total,
                        ),
                        const SizedBox(height: 12),
                        _buildLegendItem(
                          'Đang xử lý',
                          const Color(0xFFF59E0B),
                          processingCount,
                          total,
                        ),
                        const SizedBox(height: 12),
                        _buildLegendItem(
                          'Đã hủy',
                          const Color(0xFFEF4444),
                          cancelCount,
                          total,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color, int count, int total) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: Colors.black87),
          ),
        ),
        Text(
          '$count',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  // --- GIAO DIỆN BIỂU ĐỒ CỘT ---

  Widget _buildBarChartCard(List<MapEntry<String, double>> data) {
    final maxRevenue =
        data.isEmpty ? 1.0 : data.map((e) => e.value).reduce(math.max);

    List<BarChartGroupData> barGroups = [];
    for (int i = 0; i < data.length; i++) {
      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: data[i].value,
              gradient: const LinearGradient(
                colors: [Color(0xFF60A5FA), Color(0xFF2563EB)],
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
              ),
              width: 22,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(6),
              ),
              backDrawRodData: BackgroundBarChartRodData(
                show: true,
                toY: maxRevenue * 1.1,
                color: const Color(0xFFF3F4F6),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Biểu đồ doanh thu',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              _buildRevenueToggle(),
            ],
          ),
          const SizedBox(height: 32),
          data.isEmpty
              ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'Chưa có doanh thu',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              )
              : AspectRatio(
                aspectRatio: 1.6,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: maxRevenue * 1.2,
                    barTouchData: BarTouchData(
                      enabled: true,
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          return BarTooltipItem(
                            '${data[group.x.toInt()].key}\n${_formatPrice(rod.toY)}đ',
                            const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      show: true,
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            int index = value.toInt();
                            if (index >= 0 && index < data.length) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Text(
                                  data[index].key,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              );
                            }
                            return const Text('');
                          },
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 40,
                          getTitlesWidget: (value, meta) {
                            if (value == 0) return const Text('');
                            return Text(
                              '${(value / 1000000).toStringAsFixed(1)}Tr',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                                fontWeight: FontWeight.w500,
                              ),
                            );
                          },
                        ),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine:
                          (value) => FlLine(
                            color: const Color(0xFFF3F4F6),
                            strokeWidth: 1,
                          ),
                    ),
                    borderData: FlBorderData(show: false),
                    barGroups: barGroups,
                  ),
                ),
              ),
        ],
      ),
    );
  }

  // --- GIAO DIỆN TỔNG QUAN (OVERVIEW) ---

  Widget _buildOverviewCards(Map<String, dynamic> analytics) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      childAspectRatio: 1.4,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      children: [
        _buildGradientCard(
          'Doanh thu',
          '${_formatPrice(analytics['totalRevenue'])}đ',
          Icons.account_balance_wallet_rounded,
          const [Color(0xFF34D399), Color(0xFF059669)],
        ),
        _buildGradientCard(
          'Tổng đơn',
          '${analytics['totalOrders']}',
          Icons.inventory_2_rounded,
          const [Color(0xFF60A5FA), Color(0xFF2563EB)],
        ),
        _buildGradientCard(
          'Đã giao',
          '${analytics['completedOrders']}',
          Icons.check_circle_rounded,
          const [Color(0xFFA78BFA), Color(0xFF7C3AED)],
        ),
        _buildGradientCard(
          'Tỉ lệ chốt',
          '${analytics['conversionRate'].toStringAsFixed(1)}%',
          Icons.insights_rounded,
          const [Color(0xFFFBBF24), Color(0xFFD97706)],
        ),
      ],
    );
  }

  Widget _buildGradientCard(
    String title,
    String value,
    IconData icon,
    List<Color> gradientColors,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: gradientColors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  String _formatPrice(double price) =>
      NumberFormat('#,###', 'vi_VN').format(price);
}
