import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';
import '../../../models/student.dart';
import '../../../db/database_helper.dart';
import '../../../utils/arabic_numbers.dart';

class QuickPaymentDialog {
  static Future<void> show({
    required BuildContext context,
    required Student student,
    required VoidCallback onSaved,
  }) async {
    final dbHelper = DatabaseHelper();
    final formKey = GlobalKey<FormState>();

    final amountController = TextEditingController(
      text: student.remainingFee > 0
          ? _formatNum(student.remainingFee)
          : '',
    );
    final notesController = TextEditingController(text: student.paymentNotes);

    bool isExempt = student.paymentStatus == 'exempt';
    bool isSaving = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              title: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD7F5F0),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.payments_rounded,
                      color: Color(0xFF00796B),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'تسجيل دفعة مالية',
                          style: GoogleFonts.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryTeal,
                          ),
                        ),
                        Text(
                          '${student.name} ${student.surname}'.trim(),
                          style: GoogleFonts.cairo(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Current Summary Box
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3FAF9),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          children: [
                            _summaryRow('المطلوب:', _formatNum(student.requiredFee), AppColors.textDark),
                            const SizedBox(height: 4),
                            _summaryRow('المدفوع سابقاً:', _formatNum(student.paidAmount), const Color(0xFF00796B)),
                            const SizedBox(height: 4),
                            _summaryRow(
                              'المتبقي الحالي:',
                              _formatNum(student.remainingFee),
                              student.remainingFee > 0 ? Colors.red.shade700 : Colors.green.shade700,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Exempt toggle
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'إعفاء الطالب من الرسوم (منحة)',
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),
                        value: isExempt,
                        activeThumbColor: const Color(0xFF00796B),
                        onChanged: (val) => setDialogState(() => isExempt = val),
                      ),

                      if (!isExempt) ...[
                        const SizedBox(height: 6),
                        Text(
                          'مبلغ الدفعة الجديدة *',
                          style: GoogleFonts.cairo(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryTeal,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: amountController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold),
                          decoration: InputDecoration(
                            hintText: 'أدخل المبلغ المدفوع الآن...',
                            hintStyle: GoogleFonts.cairo(fontSize: 12, color: AppColors.inputHint),
                            prefixIcon: const Icon(Icons.attach_money_rounded, color: AppColors.primaryTeal),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          validator: (val) {
                            if (isExempt) return null;
                            final parsed = ArabicNumbers.parseDouble(val);
                            if (parsed == null || parsed <= 0) {
                              return 'يرجى إدخال مبلغ صحيح أكبر من 0';
                            }
                            return null;
                          },
                        ),
                      ],

                      const SizedBox(height: 12),
                      Text(
                        'ملاحظات / رقم الوصل',
                        style: GoogleFonts.cairo(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryTeal,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: notesController,
                        maxLines: 2,
                        style: GoogleFonts.cairo(fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'مثال: وصل رقم 105 - دفعة ثانية...',
                          hintStyle: GoogleFonts.cairo(fontSize: 12, color: AppColors.inputHint),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(ctx),
                  child: Text(
                    'إلغاء',
                    style: GoogleFonts.cairo(color: AppColors.textMuted, fontWeight: FontWeight.bold),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00796B),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setDialogState(() => isSaving = true);

                          final messenger = ScaffoldMessenger.of(context);
                          try {
                            final addedAmount = isExempt
                                ? 0.0
                                : (ArabicNumbers.parseDouble(amountController.text) ?? 0.0);
                            final newPaid = student.paidAmount + addedAmount;

                            String newStatus;
                            if (isExempt) {
                              newStatus = 'exempt';
                            } else if (student.requiredFee > 0 && newPaid >= student.requiredFee) {
                              newStatus = 'paid';
                            } else if (newPaid > 0) {
                              newStatus = 'partial';
                            } else {
                              newStatus = 'unpaid';
                            }

                            final now = DateTime.now();
                            final todayStr =
                                '${now.day.toString().padLeft(2, '0')}-${now.month.toString().padLeft(2, '0')}-${now.year}';

                            final updatedStudent = student.copyWith(
                              paidAmount: newPaid,
                              paymentStatus: newStatus,
                              paymentDate: todayStr,
                              paymentNotes: notesController.text.trim(),
                            );

                            await dbHelper.updateStudent(updatedStudent);
                            onSaved();

                            if (ctx.mounted) Navigator.pop(ctx);
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  isExempt
                                      ? 'تم تحديث حالة الطالب إلى معفى بنجاح'
                                      : 'تم تسجيل الدفعة (${_formatNum(addedAmount)}) بنجاح ✅',
                                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                                ),
                                backgroundColor: const Color(0xFF00796B),
                              ),
                            );
                          } catch (e) {
                            if (ctx.mounted) setDialogState(() => isSaving = false);
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text('فشل حفظ الدفعة: $e', style: GoogleFonts.cairo()),
                                backgroundColor: Colors.red.shade700,
                              ),
                            );
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : Text(
                          'حفظ الدفعة',
                          style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  static String _formatNum(double val) {
    return val % 1 == 0 ? val.toInt().toString() : val.toStringAsFixed(1);
  }

  static Widget _summaryRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: GoogleFonts.cairo(fontSize: 12, color: AppColors.textMuted)),
        Text(
          value,
          style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: valueColor),
        ),
      ],
    );
  }
}
