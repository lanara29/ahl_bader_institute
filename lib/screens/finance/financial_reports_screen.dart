import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import '../../models/course.dart';
import '../../models/student.dart';
import '../../db/database_helper.dart';
import '../../services/financial_pdf_service.dart';
import 'widgets/quick_payment_dialog.dart';

class FinancialReportsScreen extends StatefulWidget {
  const FinancialReportsScreen({super.key});

  @override
  State<FinancialReportsScreen> createState() => _FinancialReportsScreenState();
}

class _FinancialReportsScreenState extends State<FinancialReportsScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final TextEditingController _searchController = TextEditingController();

  List<Course> _courses = [];
  List<Student> _allStudents = [];
  String _selectedCourseId = 'all';
  String _selectedStatusFilter = 'all'; // 'all', 'paid', 'partial', 'unpaid', 'exempt'
  bool _isLoading = true;
  bool _isExportingPdf = false;

  @override
  void initState() {
    super.initState();
    _loadData();
    _searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData({bool forceRefresh = false}) async {
    if (forceRefresh || _allStudents.isEmpty) {
      setState(() => _isLoading = true);
    }
    try {
      final results = await Future.wait([
        _dbHelper.getCourses(forceRefresh: forceRefresh),
        _dbHelper.getAllStudents(forceRefresh: forceRefresh),
        _dbHelper.getActiveCourse(forceRefresh: forceRefresh),
      ]);

      final courses = results[0] as List<Course>;
      final students = results[1] as List<Student>;
      final activeCourse = results[2] as Course?;

      if (mounted) {
        setState(() {
          _courses = courses;
          _allStudents = students;
          if (_selectedCourseId == 'all' && activeCourse != null) {
            _selectedCourseId = activeCourse.id.toString();
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('حدث خطأ أثناء تحميل التقارير المالية: $e', style: GoogleFonts.cairo()),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    }
  }

  List<Student> get _courseStudents {
    if (_selectedCourseId == 'all') return _allStudents;
    final courseMatch = _courses.where((c) => c.id.toString() == _selectedCourseId);
    if (courseMatch.isEmpty) {
      return _allStudents.where((s) => s.matchesCourseIdOrName(_selectedCourseId)).toList();
    }
    return _allStudents.where((s) => s.matchesCourse(courseMatch.first)).toList();
  }

  List<Student> get _filteredStudents {
    final query = _searchController.text.trim().toLowerCase();
    return _courseStudents.where((s) {
      // Status filter
      if (_selectedStatusFilter != 'all' && s.paymentStatus != _selectedStatusFilter) {
        return false;
      }

      // Search query
      if (query.isNotEmpty) {
        final fullName = '${s.name} ${s.surname} ${s.fatherName} ${s.teacherName}'.toLowerCase();
        if (!fullName.contains(query) && !s.mobile.contains(query)) return false;
      }

      return true;
    }).toList();
  }

  String _formatMoney(double val) {
    return val % 1 == 0 ? val.toInt().toString() : val.toStringAsFixed(1);
  }

  Future<void> _exportPdfReport({
    required List<Student> studentsToPrint,
    required double totalRequired,
    required double totalCollected,
    required double totalRemaining,
    required int paidCount,
    required int partialCount,
    required int unpaidCount,
    required int exemptCount,
  }) async {
    if (_isExportingPdf) return;
    setState(() => _isExportingPdf = true);

    String courseTitle = 'جميع الدورات';
    if (_selectedCourseId != 'all') {
      final match = _courses.where((c) => c.id.toString() == _selectedCourseId);
      if (match.isNotEmpty) courseTitle = match.first.name;
    }

    try {
      await FinancialPdfService.previewAndPrintPaymentsReport(
        courseTitle: courseTitle,
        students: studentsToPrint,
        totalRequired: totalRequired,
        totalCollected: totalCollected,
        totalRemaining: totalRemaining,
        paidCount: paidCount,
        partialCount: partialCount,
        unpaidCount: unpaidCount,
        exemptCount: exemptCount,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تعذر توليد ملف PDF: $e', style: GoogleFonts.cairo()),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isExportingPdf = false);
    }
  }

  void _copySummaryReport(
    double totalRequired,
    double totalCollected,
    double totalRemaining,
    int paidCount,
    int partialCount,
    int unpaidCount,
    int exemptCount,
  ) {
    String courseTitle = 'جميع الدورات';
    if (_selectedCourseId != 'all') {
      final match = _courses.where((c) => c.id.toString() == _selectedCourseId);
      if (match.isNotEmpty) courseTitle = match.first.name;
    }

    final rate = totalRequired > 0
        ? ((totalCollected / totalRequired) * 100).clamp(0, 100).toStringAsFixed(0)
        : '0';

    final buffer = StringBuffer()
      ..writeln('📊 التقرير المالي - ساداتنا أهل بدر الكرام')
      ..writeln('📌 الدورة: $courseTitle')
      ..writeln('--------------------------')
      ..writeln('👥 عدد الطلاب: ${_courseStudents.length}')
      ..writeln('💰 إجمالي المطلوب: ${_formatMoney(totalRequired)}')
      ..writeln('✅ إجمالي المحصّل: ${_formatMoney(totalCollected)} ($rate%)')
      ..writeln('⏳ إجمالي المتبقي: ${_formatMoney(totalRemaining)}')
      ..writeln('--------------------------')
      ..writeln('• مسدد بالكامل: $paidCount')
      ..writeln('• دفعة جزئية: $partialCount')
      ..writeln('• غير مسدد: $unpaidCount')
      ..writeln('• معفى / منحة: $exemptCount');

    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم نسخ ملخص التقرير المالي للحافظة بنجاح 📋',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF00796B),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final students = _courseStudents;
    double totalRequired = 0;
    double totalCollected = 0;
    double totalRemaining = 0;
    int paidCount = 0;
    int partialCount = 0;
    int unpaidCount = 0;
    int exemptCount = 0;

    for (final s in students) {
      if (s.paymentStatus == 'exempt') {
        exemptCount++;
        totalCollected += s.paidAmount;
      } else {
        totalRequired += s.requiredFee;
        totalCollected += s.paidAmount;
        totalRemaining += s.remainingFee;
        if (s.paymentStatus == 'paid') {
          paidCount++;
        } else if (s.paymentStatus == 'partial') {
          partialCount++;
        } else {
          unpaidCount++;
        }
      }
    }

    final double collectionRate = totalRequired > 0
        ? (totalCollected / totalRequired).clamp(0.0, 1.0)
        : 0.0;

    final filtered = _filteredStudents;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3FAF9),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              _buildHeader(
                onExportPdf: () => _exportPdfReport(
                  studentsToPrint: filtered,
                  totalRequired: totalRequired,
                  totalCollected: totalCollected,
                  totalRemaining: totalRemaining,
                  paidCount: paidCount,
                  partialCount: partialCount,
                  unpaidCount: unpaidCount,
                  exemptCount: exemptCount,
                ),
                onCopy: () => _copySummaryReport(
                  totalRequired,
                  totalCollected,
                  totalRemaining,
                  paidCount,
                  partialCount,
                  unpaidCount,
                  exemptCount,
                ),
              ),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: AppColors.primaryTeal),
                      )
                    : RefreshIndicator(
                        color: AppColors.primaryTeal,
                        onRefresh: () => _loadData(forceRefresh: true),
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                          children: [
                            // Course Selector
                            _buildCourseSelector(),
                            const SizedBox(height: 14),

                            // Summary Hero Card
                            _buildSummaryCard(
                              totalRequired: totalRequired,
                              totalCollected: totalCollected,
                              totalRemaining: totalRemaining,
                              collectionRate: collectionRate,
                            ),
                            const SizedBox(height: 14),

                            // Status Filter Chips
                            _buildStatusFilterChips(
                              allCount: students.length,
                              paidCount: paidCount,
                              partialCount: partialCount,
                              unpaidCount: unpaidCount,
                              exemptCount: exemptCount,
                            ),
                            const SizedBox(height: 12),

                            // Search Box
                            _buildSearchField(),
                            const SizedBox(height: 12),

                            // Count header
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'تفاصيل مدفوعات الطلاب',
                                  style: GoogleFonts.cairo(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryTeal,
                                  ),
                                ),
                                Text(
                                  '${filtered.length} طالب',
                                  style: GoogleFonts.cairo(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFFC89336),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            if (filtered.isEmpty)
                              Container(
                                padding: const EdgeInsets.all(28),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Center(
                                  child: Text(
                                    'لا توجد نتائج مطابقة للبحث أو الفلترة الحالية',
                                    style: GoogleFonts.cairo(color: AppColors.textMuted),
                                  ),
                                ),
                              )
                            else
                              ...filtered.map(_buildStudentFinanceCard),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader({
    required VoidCallback onExportPdf,
    required VoidCallback onCopy,
  }) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF005045), Color(0xFF00796B)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(26),
          bottomRight: Radius.circular(26),
        ),
      ),
      padding: const EdgeInsets.only(top: 46, bottom: 18, left: 18, right: 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: IconButton(
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'التقارير المالية',
                    style: GoogleFonts.cairo(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'متابعة الصندوق والمتبقي وتحصيل الرسوم',
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      color: const Color(0xFFE8C882),
                    ),
                  ),
                ],
              ),
            ],
          ),
          Row(
            children: [
              // Export PDF Button
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                ),
                child: _isExportingPdf
                    ? const Padding(
                        padding: EdgeInsets.all(9),
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : IconButton(
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.picture_as_pdf_rounded, color: Colors.white, size: 20),
                        tooltip: 'تصدير PDF وطباعة',
                        onPressed: onExportPdf,
                      ),
              ),
              const SizedBox(width: 8),
              // Copy Summary Button
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                ),
                child: IconButton(
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.copy_all_rounded, color: Color(0xFFE8C882), size: 20),
                  tooltip: 'نسخ ملخص التقرير',
                  onPressed: onCopy,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCourseSelector() {
    final validCourseIds = {'all', ..._courses.map((c) => c.id.toString())};
    final currentVal = validCourseIds.contains(_selectedCourseId) ? _selectedCourseId : 'all';

    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: currentVal,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.primaryTeal),
          style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primaryTeal),
          items: [
            const DropdownMenuItem(
              value: 'all',
              child: Text('جميع الدورات'),
            ),
            ..._courses.map((c) {
              return DropdownMenuItem(
                value: c.id.toString(),
                child: Text('${c.isSummer ? '☀️' : '❄️'} ${c.name}'),
              );
            }),
          ],
          onChanged: (val) {
            if (val != null) setState(() => _selectedCourseId = val);
          },
        ),
      ),
    );
  }

  Widget _buildSummaryCard({
    required double totalRequired,
    required double totalCollected,
    required double totalRemaining,
    required double collectionRate,
  }) {
    final percentText = '${(collectionRate * 100).toStringAsFixed(0)}%';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFB2DFDB), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _metricTile(
                  label: 'المطلوب',
                  value: _formatMoney(totalRequired),
                  color: AppColors.primaryTeal,
                  icon: Icons.receipt_long_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _metricTile(
                  label: 'المحصّل',
                  value: _formatMoney(totalCollected),
                  color: Colors.green.shade700,
                  icon: Icons.check_circle_outline_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _metricTile(
                  label: 'المتبقي',
                  value: _formatMoney(totalRemaining),
                  color: totalRemaining > 0 ? Colors.red.shade700 : Colors.grey.shade600,
                  icon: Icons.hourglass_bottom_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'نسبة التحصيل المالي',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              Text(
                percentText,
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryTeal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: collectionRate,
              minHeight: 8,
              backgroundColor: Colors.grey.shade200,
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF00796B)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricTile({
    required String label,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: GoogleFonts.cairo(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
          Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: 11,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusFilterChips({
    required int allCount,
    required int paidCount,
    required int partialCount,
    required int unpaidCount,
    required int exemptCount,
  }) {
    final items = [
      {'key': 'all', 'label': 'الكل ($allCount)'},
      {'key': 'paid', 'label': 'مسدد ($paidCount)'},
      {'key': 'partial', 'label': 'جزئي ($partialCount)'},
      {'key': 'unpaid', 'label': 'غير مسدد ($unpaidCount)'},
      {'key': 'exempt', 'label': 'معفى ($exemptCount)'},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: items.map((item) {
          final key = item['key']!;
          final label = item['label']!;
          final isSelected = _selectedStatusFilter == key;
          return Padding(
            padding: const EdgeInsets.only(left: 8),
            child: InkWell(
              onTap: () => setState(() => _selectedStatusFilter = key),
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primaryTeal : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? AppColors.primaryTeal : Colors.grey.shade300,
                  ),
                ),
                child: Text(
                  label,
                  style: GoogleFonts.cairo(
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                    color: isSelected ? Colors.white : AppColors.textDark,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSearchField() {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: TextField(
        controller: _searchController,
        style: GoogleFonts.cairo(fontSize: 13),
        decoration: InputDecoration(
          hintText: 'ابحث باسم الطالب أو الآنسة...',
          hintStyle: GoogleFonts.cairo(fontSize: 12.5, color: AppColors.inputHint),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          suffixIcon: const Icon(Icons.search, color: AppColors.inputHint, size: 20),
        ),
      ),
    );
  }

  Widget _buildStudentFinanceCard(Student student) {
    final bool hasRemaining = student.paymentStatus != 'exempt' && student.remainingFee > 0;

    Color statusColor;
    Color statusBg;
    switch (student.paymentStatus) {
      case 'paid':
        statusColor = Colors.green.shade800;
        statusBg = const Color(0xFFE8F5E9);
        break;
      case 'partial':
        statusColor = Colors.orange.shade900;
        statusBg = const Color(0xFFFFF3E0);
        break;
      case 'exempt':
        statusColor = const Color(0xFF016574);
        statusBg = const Color(0xFFE0F7FA);
        break;
      default:
        statusColor = Colors.red.shade800;
        statusBg = const Color(0xFFFFEBEE);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Name + Status Pill
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${student.name} ${student.surname}'.trim(),
                      style: GoogleFonts.cairo(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryTeal,
                      ),
                    ),
                    Text(
                      'الآنسة: ${student.teacherName.isEmpty ? "غير معينة" : student.teacherName}',
                      style: GoogleFonts.cairo(fontSize: 11, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  student.paymentStatusArabic,
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 10),

          // Amounts + Quick Payment Action
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    _amountTag('المطلوب', _formatMoney(student.requiredFee), AppColors.textDark),
                    _amountTag('المدفوع', _formatMoney(student.paidAmount), Colors.green.shade700),
                    if (student.paymentStatus != 'exempt')
                      _amountTag(
                        'المتبقي',
                        _formatMoney(student.remainingFee),
                        hasRemaining ? Colors.red.shade700 : Colors.grey.shade600,
                      ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  QuickPaymentDialog.show(
                    context: context,
                    student: student,
                    onSaved: _loadData,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: hasRemaining ? const Color(0xFF00796B) : const Color(0xFFD7F5F0),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: Icon(
                  hasRemaining ? Icons.add_card_rounded : Icons.edit_outlined,
                  size: 15,
                  color: hasRemaining ? Colors.white : AppColors.primaryTeal,
                ),
                label: Text(
                  hasRemaining ? 'تسجيل دفعة' : 'تعديل',
                  style: GoogleFonts.cairo(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: hasRemaining ? Colors.white : AppColors.primaryTeal,
                  ),
                ),
              ),
            ],
          ),

          if (student.paymentNotes.isNotEmpty || student.paymentDate.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              [
                if (student.paymentDate.isNotEmpty) 'آخر تحديث: ${student.paymentDate}',
                if (student.paymentNotes.isNotEmpty) 'ملاحظة: ${student.paymentNotes}',
              ].join(' • '),
              style: GoogleFonts.cairo(fontSize: 10.5, color: AppColors.textMuted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _amountTag(String label, String value, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: GoogleFonts.cairo(fontSize: 11, color: AppColors.textMuted),
        ),
        Text(
          value,
          style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: color),
        ),
      ],
    );
  }
}
