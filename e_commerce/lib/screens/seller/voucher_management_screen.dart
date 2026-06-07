import 'package:e_commerce/services/auth_service.dart';
import 'package:e_commerce/services/voucher_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class VoucherManagementScreen extends StatefulWidget {
  const VoucherManagementScreen({super.key});

  @override
  State<VoucherManagementScreen> createState() =>
      _VoucherManagementScreenState();
}

class _VoucherManagementScreenState extends State<VoucherManagementScreen> {
  @override
  void initState() {
    super.initState();
    // Gọi API tải dữ liệu ngay khi vào màn hình
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final token =
          Provider.of<AuthService>(context, listen: false).currentUser?.token;
      if (token != null) {
        Provider.of<VoucherService>(
          context,
          listen: false,
        ).fetchMyVouchers(token);
      }
    });
  }

  String _formatPrice(double price) {
    return NumberFormat('#,###', 'vi_VN').format(price);
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy HH:mm').format(date);
  }

  void _openAddVoucherSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddVoucherBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final voucherService = Provider.of<VoucherService>(context);
    final authService = Provider.of<AuthService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý Mã giảm giá'),
        centerTitle: true,
      ),
      body:
          voucherService.isLoading
              ? const Center(child: CircularProgressIndicator())
              : voucherService.vouchers.isEmpty
              ? const Center(child: Text('Chưa có mã giảm giá nào.'))
              : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: voucherService.vouchers.length,
                itemBuilder: (context, index) {
                  final v = voucherService.vouchers[index];
                  final isExpired = v.endDate.isBefore(DateTime.now());
                  final isOutOflimit = v.usedCount >= v.usageLimit;
                  final canUse = v.isActive && !isExpired && !isOutOflimit;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      canUse
                                          ? Colors.green[100]
                                          : Colors.grey[300],
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  v.code,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color:
                                        canUse
                                            ? Colors.green[800]
                                            : Colors.grey[700],
                                  ),
                                ),
                              ),
                              Switch(
                                value: v.isActive,
                                onChanged: (val) {
                                  if (authService.currentUser?.token != null) {
                                    voucherService.toggleVoucherStatus(
                                      v.id,
                                      val,
                                      authService.currentUser!.token!,
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            v.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            v.discountType == 'percent'
                                ? 'Giảm ${v.discountValue}% (Đơn tối thiểu ${_formatPrice(v.minOrderValue)}đ)'
                                : 'Giảm ${_formatPrice(v.discountValue)}đ (Đơn tối thiểu ${_formatPrice(v.minOrderValue)}đ)',
                            style: TextStyle(color: Colors.grey[700]),
                          ),
                          const Divider(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Đã dùng: ${v.usedCount}/${v.usageLimit}',
                                style: TextStyle(
                                  color:
                                      isOutOflimit
                                          ? Colors.red
                                          : Colors.blue[700],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                'HSD: ${_formatDate(v.endDate)}',
                                style: TextStyle(
                                  color: isExpired ? Colors.red : Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddVoucherSheet,
        icon: const Icon(Icons.add),
        label: const Text('Tạo mã mới'),
      ),
    );
  }
}

// --- BOTTOM SHEET FORM TẠO MÃ MỚI ---
class AddVoucherBottomSheet extends StatefulWidget {
  const AddVoucherBottomSheet({super.key});

  @override
  State<AddVoucherBottomSheet> createState() => _AddVoucherBottomSheetState();
}

class _AddVoucherBottomSheetState extends State<AddVoucherBottomSheet> {
  final _formKey = GlobalKey<FormState>();

  String type = 'fixed';
  final TextEditingController codeCtrl = TextEditingController();
  final TextEditingController nameCtrl = TextEditingController();
  final TextEditingController discountCtrl = TextEditingController();
  final TextEditingController minOrderCtrl = TextEditingController();
  final TextEditingController limitCtrl = TextEditingController();
  final TextEditingController maxDiscountCtrl = TextEditingController();
  DateTime? endDate;
  bool _isSubmitting = false;

  void _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => endDate = picked);
    }
  }

  Future<void> _submit() async {
    if (_formKey.currentState!.validate() && endDate != null) {
      setState(() => _isSubmitting = true);

      final token =
          Provider.of<AuthService>(context, listen: false).currentUser?.token;
      if (token == null) return;

      final payload = {
        'code': codeCtrl.text.toUpperCase(),
        'name': nameCtrl.text,
        'discount_type': type,
        'discount_value': double.parse(discountCtrl.text),
        'min_order_value': double.parse(minOrderCtrl.text),
        'max_discount':
            (type == 'percent' && maxDiscountCtrl.text.isNotEmpty)
                ? double.parse(maxDiscountCtrl.text)
                : null,
        'usage_limit': int.parse(limitCtrl.text),
        'end_date': endDate!.toIso8601String(),
        'is_active': true,
      };

      try {
        await Provider.of<VoucherService>(
          context,
          listen: false,
        ).createVoucher(payload, token);
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Tạo mã giảm giá thành công!')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
          );
        }
      } finally {
        if (mounted) setState(() => _isSubmitting = false);
      }
    } else if (endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn ngày hết hạn!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Tạo Mã Giảm Giá',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: codeCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Mã Voucher (VD: TET2026)',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v!.isEmpty ? 'Vui lòng nhập mã' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tên chương trình',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v!.isEmpty ? 'Vui lòng nhập tên' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: type,
                decoration: const InputDecoration(
                  labelText: 'Loại giảm giá',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'fixed',
                    child: Text('Giảm số tiền cố định'),
                  ),
                  DropdownMenuItem(
                    value: 'percent',
                    child: Text('Giảm theo phần trăm (%)'),
                  ),
                  DropdownMenuItem(
                    value: 'shipping',
                    child: Text('Miễn phí vận chuyển'),
                  ),
                ],
                onChanged: (val) => setState(() => type = val!),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: discountCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText:
                            type == 'percent'
                                ? 'Mức giảm (%)'
                                : 'Mức giảm (VNĐ)',
                        border: const OutlineInputBorder(),
                      ),
                      validator: (v) => v!.isEmpty ? 'Nhập mức giảm' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: minOrderCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Đơn tối thiểu (VNĐ)',
                        border: OutlineInputBorder(),
                      ),
                      validator:
                          (v) => v!.isEmpty ? 'Nhập đơn tối thiểu' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (type == 'percent') ...[
                TextFormField(
                  controller: maxDiscountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Giảm tối đa (VNĐ) - Tùy chọn',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: limitCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Giới hạn số lượt',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => v!.isEmpty ? 'Nhập số lượt' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickEndDate,
                      icon: const Icon(Icons.calendar_today, size: 18),
                      label: Text(
                        endDate == null
                            ? 'Chọn HSD'
                            : DateFormat('dd/MM/yyyy').format(endDate!),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Theme.of(context).primaryColor,
                ),
                child:
                    _isSubmitting
                        ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                        : const Text(
                          'TẠO MÃ',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
