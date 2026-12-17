import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../models/student.dart';
import '../models/teacher.dart';
import '../models/course.dart';
import '../db/database_helper.dart';
import '../utils/arabic_numbers.dart';

class AddStudentScreen extends StatefulWidget {
  final Student? student;

  const AddStudentScreen({super.key, this.student});

  @override
  State<AddStudentScreen> createState() => _AddStudentScreenState();
}

class _AddStudentScreenState extends State<AddStudentScreen> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseHelper _dbHelper = DatabaseHelper();

  // Controllers for Personal Info
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _surnameController = TextEditingController();
  final TextEditingController _fatherNameController = TextEditingController();
  final TextEditingController _motherNameController = TextEditingController();
  final TextEditingController _fatherJobController = TextEditingController();
  final TextEditingController _motherJobController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  // Controllers for Contact Info
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _parentMobileController = TextEditingController();

  // Memorization / Grade Controller & Notes
  final TextEditingController _gradeController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  // Payment Controllers & State
  final TextEditingController _requiredFeeController = TextEditingController();
  final TextEditingController _paidAmountController = TextEditingController();
  final TextEditingController _paymentNotesController = TextEditingController();
  String _selectedPaymentStatus = 'unpaid';

  // Dropdown States
  String? _selectedSocialStatus;
  Teacher? _selectedTeacher;
  String? _selectedTeacherId;
  List<Teacher> _teachersList = [];
  bool _isLoadingTeachers = true;

  // Course State
  Course? _selectedCourse;
  String? _selectedCourseId;
  List<Course> _coursesList = [];
  bool _isLoadingCourses = true;
  bool _isSaving = false;

  // Existing Students Search & Copy State
  List<Student> _allExistingStudents = [];
  Student? _matchedExistingStudent;
  bool _hasCopiedData = false;

  final List<String> _socialStatusOptions = [
    'عزباء',
    'أعزب / عزباء',
    'يتيم الأب',
    'يتيم الأم',
    'يتيم الأبوين',
    'مكفول',
    'أخرى',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.student != null) {
      final s = widget.student!;
      _nameController.text = s.name;
      _surnameController.text = s.surname;
      _fatherNameController.text = s.fatherName;
      _motherNameController.text = s.motherName;
      _fatherJobController.text = s.fatherJob;
      _motherJobController.text = s.motherJob;
      _addressController.text = s.address;
      _mobileController.text = s.mobile;
      _parentMobileController.text = s.parentMobile;
      _gradeController.text = s.grade;
      _notesController.text = s.notes;
      if (s.requiredFee > 0) {
        _requiredFeeController.text = s.requiredFee % 1 == 0
            ? s.requiredFee.toInt().toString()
            : s.requiredFee.toString();
      }
      if (s.paidAmount > 0) {
        _paidAmountController.text = s.paidAmount % 1 == 0
            ? s.paidAmount.toInt().toString()
            : s.paidAmount.toString();
      }
      _paymentNotesController.text = s.paymentNotes;
      _selectedPaymentStatus = s.paymentStatus.isNotEmpty
          ? s.paymentStatus
          : 'unpaid';

      if (_socialStatusOptions.contains(s.socialStatus)) {
        _selectedSocialStatus = s.socialStatus;
      } else if (s.socialStatus.isNotEmpty) {
        _socialStatusOptions.add(s.socialStatus);
        _selectedSocialStatus = s.socialStatus;
      }
    } else {
      _loadExistingStudents();
      _nameController.addListener(_checkForExistingStudentMatch);
    }
    _loadTeachers();
    _loadCourses();
  }

  @override
  void dispose() {
    _nameController.removeListener(_checkForExistingStudentMatch);
    _nameController.dispose();
    _surnameController.dispose();
    _fatherNameController.dispose();
    _motherNameController.dispose();
    _fatherJobController.dispose();
    _motherJobController.dispose();
    _addressController.dispose();
    _mobileController.dispose();
    _parentMobileController.dispose();
    _gradeController.dispose();
    _notesController.dispose();
    _requiredFeeController.dispose();
    _paidAmountController.dispose();
    _paymentNotesController.dispose();
    super.dispose();
  }

  Future<void> _loadExistingStudents() async {
    final list = await _dbHelper.getAllStudents();
    if (mounted) {
      setState(() {
        _allExistingStudents = list;
      });
    }
  }

  void _checkForExistingStudentMatch() {
    if (widget.student != null || _hasCopiedData) return;

    final input = _nameController.text.trim().toLowerCase();
    if (input.length < 2) {
      if (_matchedExistingStudent != null) {
        setState(() => _matchedExistingStudent = null);
      }
      return;
    }

    final matches = _allExistingStudents.where((s) {
      final sFullName = '${s.name} ${s.surname} ${s.fatherName}'
          .trim()
          .toLowerCase();
      final sName = s.name.trim().toLowerCase();
      return sName.contains(input) || sFullName.contains(input);
    }).toList();

    if (matches.isNotEmpty) {
      if (_matchedExistingStudent != matches.first) {
        setState(() {
          _matchedExistingStudent = matches.first;
        });
      }
    } else {
      if (_matchedExistingStudent != null) {
        setState(() {
          _matchedExistingStudent = null;
        });
      }
    }
  }

  void _importExistingStudentData(Student s) {
    setState(() {
      _hasCopiedData = true;
      _nameController.text = s.name;
      _surnameController.text = s.surname;
      _fatherNameController.text = s.fatherName;
      _motherNameController.text = s.motherName;
      _fatherJobController.text = s.fatherJob;
      _motherJobController.text = s.motherJob;
      _addressController.text = s.address;
      _mobileController.text = s.mobile;
      _parentMobileController.text = s.parentMobile;
      _gradeController.text = s.grade;
      _notesController.text = s.notes;

      if (_socialStatusOptions.contains(s.socialStatus)) {
        _selectedSocialStatus = s.socialStatus;
      }

      _matchedExistingStudent = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم نسخ بيانات الطالب (${s.name} ${s.surname}) بنجاح! اختر الدورة الجديدة والآنسة ثم اضغط حفظ.',
          style: GoogleFonts.cairo(),
        ),
        backgroundColor: const Color(0xFF00796B),
      ),
    );
  }

  void _showImportStudentBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        String searchQuery = '';
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final filtered = _allExistingStudents.where((s) {
              final q = searchQuery.trim().toLowerCase();
              if (q.isEmpty) return true;
              final full = '${s.name} ${s.surname} ${s.fatherName}'
                  .toLowerCase();
              return full.contains(q) ||
                  s.mobile.contains(q) ||
                  s.parentMobile.contains(q);
            }).toList();

            return Directionality(
              textDirection: TextDirection.rtl,
              child: Container(
                height: MediaQuery.of(context).size.height * 0.75,
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Icon(
                          Icons.person_search_rounded,
                          color: Color(0xFFC89336),
                          size: 24,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'استيراد/نسخ بيانات طالب مسجل بدورة سابقة',
                            style: GoogleFonts.cairo(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryTeal,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      autofocus: true,
                      onChanged: (val) =>
                          setSheetState(() => searchQuery = val),
                      style: GoogleFonts.cairo(fontSize: 13),
                      decoration: InputDecoration(
                        hintText:
                            'ابحث عن اسم الطالب، الكنية، أو برقم الموبايل...',
                        hintStyle: GoogleFonts.cairo(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.primaryTeal,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF3FAF9),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Expanded(
                      child: filtered.isEmpty
                          ? Center(
                              child: Text(
                                'لم يتم العثور على طالب يطابق البحث',
                                style: GoogleFonts.cairo(
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            )
                          : ListView.separated(
                              itemCount: filtered.length,
                              separatorBuilder: (context, index) =>
                                  const Divider(height: 1),
                              itemBuilder: (_, index) {
                                final st = filtered[index];
                                return ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  leading: CircleAvatar(
                                    backgroundColor: const Color(0xFFFEF3D6),
                                    child: Text(
                                      st.name.isNotEmpty ? st.name[0] : 'ط',
                                      style: GoogleFonts.cairo(
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFFC89336),
                                      ),
                                    ),
                                  ),
                                  title: Text(
                                    '${st.name} ${st.surname} ${st.fatherName.isNotEmpty ? "بن ${st.fatherName}" : ""}',
                                    style: GoogleFonts.cairo(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'الدورة: ${st.courseName.isNotEmpty ? st.courseName : "دورة سابقة"} • الآنسة: ${st.teacherName.isNotEmpty ? st.teacherName : "غير محدد"}',
                                    style: GoogleFonts.cairo(
                                      fontSize: 11,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  trailing: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFC89336),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      elevation: 0,
                                    ),
                                    onPressed: () {
                                      Navigator.pop(ctx);
                                      _importExistingStudentData(st);
                                    },
                                    child: Text(
                                      'نسخ البيانات',
                                      style: GoogleFonts.cairo(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _autoDetectPaymentStatus() {
    final req = ArabicNumbers.parseDouble(_requiredFeeController.text) ?? 0.0;
    final paid = ArabicNumbers.parseDouble(_paidAmountController.text) ?? 0.0;

    if (_selectedPaymentStatus == 'exempt') return;

    setState(() {
      if (req > 0 && paid >= req) {
        _selectedPaymentStatus = 'paid';
      } else if (paid > 0 && paid < req) {
        _selectedPaymentStatus = 'partial';
      } else {
        _selectedPaymentStatus = 'unpaid';
      }
    });
  }

  // Fetch teachers dynamically from Firebase Firestore
  Future<void> _loadTeachers() async {
    final list = await _dbHelper.getTeachers();
    if (mounted) {
      setState(() {
        _teachersList = list;
        if (widget.student != null) {
          final tMatch = list.where(
            (t) =>
                (t.id != null &&
                    t.id.toString() == widget.student!.teacherId.toString()) ||
                t.name == widget.student!.teacherName,
          );
          if (tMatch.isNotEmpty) {
            _selectedTeacher = tMatch.first;
          } else if (list.isNotEmpty) {
            _selectedTeacher = list.first;
          }
        } else if (list.isNotEmpty) {
          _selectedTeacher = list.first;
        }
        _selectedTeacherId =
            _selectedTeacher?.id?.toString() ?? _selectedTeacher?.name;
        _isLoadingTeachers = false;
      });
    }
  }

  // Fetch courses dynamically and auto-fill fee from active course
  Future<void> _loadCourses() async {
    final courses = await _dbHelper.getCourses();
    final activeCourse = await _dbHelper.getActiveCourse();

    if (mounted) {
      setState(() {
        _coursesList = courses;

        if (widget.student != null) {
          // Editing existing student
          final cMatch = courses.where(
            (c) =>
                (c.id != null &&
                    c.id.toString() == widget.student!.courseId.toString()) ||
                c.name == widget.student!.courseName,
          );
          if (cMatch.isNotEmpty) {
            _selectedCourse = cMatch.first;
          } else {
            _selectedCourse = courses.any((c) => c.isActive)
                ? courses.firstWhere((c) => c.isActive)
                : (courses.isNotEmpty ? courses.first : null);
          }
        } else {
          // New student: default to active course from the list
          Course? defaultCourse;
          if (courses.isNotEmpty) {
            defaultCourse = courses.firstWhere(
              (c) => c.isActive,
              orElse: () =>
                  activeCourse != null &&
                      courses.any(
                        (c) => c.id.toString() == activeCourse.id.toString(),
                      )
                  ? courses.firstWhere(
                      (c) => c.id.toString() == activeCourse.id.toString(),
                    )
                  : courses.first,
            );
          }
          _selectedCourse = defaultCourse;

          if (_selectedCourse != null &&
              _selectedCourse!.fee > 0 &&
              _requiredFeeController.text.isEmpty) {
            _requiredFeeController.text = _selectedCourse!.fee % 1 == 0
                ? _selectedCourse!.fee.toInt().toString()
                : _selectedCourse!.fee.toString();
            _autoDetectPaymentStatus();
          }
        }
        _selectedCourseId =
            _selectedCourse?.id?.toString() ?? _selectedCourse?.name;
        _isLoadingCourses = false;
      });
    }
  }

  void _handleSaveStudent() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final isEditing = widget.student != null;

      final student = Student(
        id: widget.student?.id,
        name: _nameController.text.trim(),
        surname: _surnameController.text.trim(),
        fatherName: _fatherNameController.text.trim(),
        motherName: _motherNameController.text.trim(),
        fatherJob: _fatherJobController.text.trim(),
        motherJob: _motherJobController.text.trim(),
        socialStatus: _selectedSocialStatus ?? '',
        address: _addressController.text.trim(),
        mobile: _mobileController.text.trim(),
        parentMobile: _parentMobileController.text.trim(),
        teacherId: _selectedTeacher?.id ?? '',
        teacherName: _selectedTeacher?.name ?? '',
        grade: _gradeController.text.trim(),
        joinDate:
            widget.student?.joinDate ??
            '${DateTime.now().day.toString().padLeft(2, '0')}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().year}',
        notes: _notesController.text.trim(),
        requiredFee:
            ArabicNumbers.parseDouble(_requiredFeeController.text) ?? 0.0,
        paidAmount:
            ArabicNumbers.parseDouble(_paidAmountController.text) ?? 0.0,
        paymentStatus: _selectedPaymentStatus,
        paymentDate: widget.student?.paymentDate.isNotEmpty == true
            ? widget.student!.paymentDate
            : '${DateTime.now().day.toString().padLeft(2, '0')}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().year}',
        paymentNotes: _paymentNotesController.text.trim(),
        courseId: _selectedCourse?.id ?? '',
        courseName: _selectedCourse?.name ?? '',
      );

      if (isEditing) {
        await _dbHelper.updateStudent(student);
      } else {
        await _dbHelper.insertStudent(student);
      }

      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isEditing
                  ? 'تم تعديل بيانات الطالب بنجاح!'
                  : 'تم حفظ بيانات الطالب بنجاح!',
            ),
            backgroundColor: AppColors.primaryTeal,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('حدث خطأ أثناء الحفظ: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.student != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF3FAF9),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              // Top Header Bar (Screenshot 4 & 5)
              _buildHeaderSection(isEditing),

              // Scrollable Form Body
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!isEditing && _allExistingStudents.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: OutlinedButton.icon(
                              onPressed: _showImportStudentBottomSheet,
                              icon: const Icon(
                                Icons.person_search_rounded,
                                color: Color(0xFFC89336),
                                size: 20,
                              ),
                              label: Text(
                                'استيراد/نسخ بيانات طالب مسجل بدورة سابقة 📋',
                                style: GoogleFonts.cairo(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFFC89336),
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(
                                  color: Color(0xFFC89336),
                                  width: 1.5,
                                ),
                                backgroundColor: const Color(0xFFFFF8E1),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                  horizontal: 16,
                                ),
                              ),
                            ),
                          ),

                        // Card 1: البيانات الشخصية
                        _buildPersonalDataCard(),

                        const SizedBox(height: 14),

                        // Card 2: بيانات التواصل
                        _buildContactDataCard(),

                        const SizedBox(height: 14),

                        // Card 3: بيانات الحفظ
                        _buildMemorizationDataCard(),

                        const SizedBox(height: 14),

                        // Card 4: البيانات المالية والرسوم
                        _buildPaymentDataCard(),

                        const SizedBox(height: 14),

                        // Card 5: ملاحظات
                        _buildNotesCard(),

                        const SizedBox(height: 18),

                        // Fixed Bottom Button: إضافة الطالب / حفظ التعديلات
                        SizedBox(
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _isSaving ? null : _handleSaveStudent,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF00897B),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              elevation: 0,
                            ),
                            child: _isSaving
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    isEditing
                                        ? 'حفظ التعديلات'
                                        : 'إضافة الطالب',
                                    style: GoogleFonts.cairo(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
                        ),

                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderSection(bool isEditing) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFF00796B),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      padding: const EdgeInsets.only(top: 48, bottom: 16, left: 16, right: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            isEditing ? 'تعديل بيانات الطالب' : 'إضافة طالب جديد',
            style: GoogleFonts.cairo(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.arrow_forward_rounded,
              color: Colors.white,
              size: 22,
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  // Card 1: البيانات الشخصية
  Widget _buildPersonalDataCard() {
    return _formCard(
      title: 'البيانات الشخصية',
      icon: Icons.person,
      iconColor: const Color(0xFF1976D2),
      children: [
        // Name & Surname
        Row(
          children: [
            Expanded(
              child: _buildFormField(
                controller: _nameController,
                label: 'الاسم *',
                hint: 'الاسم',
                isRequired: true,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildFormField(
                controller: _surnameController,
                label: 'الكنية',
                hint: 'الكنية / اللقب',
              ),
            ),
          ],
        ),

        // Suggestion Card for Returning Student (نسخ بيانات طالب سابق)
        if (_matchedExistingStudent != null && !_hasCopiedData) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFFC107), width: 1.2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.person_search_rounded,
                      color: Color(0xFFC89336),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'عُثر على طالب سابق باسم: ${_matchedExistingStudent!.name} ${_matchedExistingStudent!.surname}',
                        style: GoogleFonts.cairo(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF5D4037),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_matchedExistingStudent!.courseName.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 4),
                    child: Text(
                      'مسجل سابقاً في: ${_matchedExistingStudent!.courseName} (${_matchedExistingStudent!.teacherName})',
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  height: 38,
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        _importExistingStudentData(_matchedExistingStudent!),
                    icon: const Icon(
                      Icons.copy_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                    label: Text(
                      'نسخ بيانات الطالب وتعبئتها تلقائياً',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFC89336),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 12),

        // Father & Mother
        Row(
          children: [
            Expanded(
              child: _buildFormField(
                controller: _fatherNameController,
                label: 'الأب *',
                hint: 'اسم الأب',
                isRequired: true,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildFormField(
                controller: _motherNameController,
                label: 'الأم *',
                hint: 'اسم الأم',
                isRequired: true,
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Father Job & Mother Job
        Row(
          children: [
            Expanded(
              child: _buildFormField(
                controller: _fatherJobController,
                label: 'عمل الأب',
                hint: 'مهنة الأب',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildFormField(
                controller: _motherJobController,
                label: 'عمل الأم',
                hint: 'مهنة الأم',
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Social Status Dropdown
        _buildLabel('الحالة الاجتماعية'),
        const SizedBox(height: 6),
        Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300, width: 1),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedSocialStatus,
              hint: Text(
                'اختر...',
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  color: AppColors.inputHint,
                ),
              ),
              isExpanded: true,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppColors.primaryTeal,
              ),
              items: _socialStatusOptions.map((status) {
                return DropdownMenuItem(
                  value: status,
                  child: Text(
                    status,
                    style: GoogleFonts.cairo(
                      fontSize: 13,
                      color: AppColors.textDark,
                    ),
                  ),
                );
              }).toList(),
              onChanged: (val) {
                setState(() => _selectedSocialStatus = val);
              },
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Address
        _buildFormField(
          controller: _addressController,
          label: 'العنوان *',
          hint: 'الحي والشارع',
          isRequired: true,
        ),
      ],
    );
  }

  // Card 2: بيانات التواصل
  Widget _buildContactDataCard() {
    return _formCard(
      title: 'بيانات التواصل',
      icon: Icons.phone,
      iconColor: AppColors.primaryTeal,
      children: [
        _buildFormField(
          controller: _mobileController,
          label: 'الموبايل *',
          hint: '09xxxxxxxx',
          isPhone: true,
          isRequired: true,
        ),
        const SizedBox(height: 12),
        _buildFormField(
          controller: _parentMobileController,
          label: 'موبايل الأهل',
          hint: '09xxxxxxxx',
          isPhone: true,
        ),
      ],
    );
  }

  // Card 3: بيانات الحفظ والدورة
  Widget _buildMemorizationDataCard() {
    return _formCard(
      title: 'بيانات الدورة والحفظ',
      icon: Icons.menu_book,
      iconColor: const Color(0xFFC89336),
      children: [
        // Course Selection (الدورة المسجل بها)
        _buildLabel('الدورة المسجل بها *'),
        const SizedBox(height: 6),
        Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300, width: 1),
          ),
          child: _isLoadingCourses
              ? const Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : Builder(
                  builder: (context) {
                    final uniqueCourses = <String, Course>{};
                    for (final course in _coursesList) {
                      final key = (course.id ?? course.name).toString();
                      if (key.isNotEmpty) uniqueCourses[key] = course;
                    }

                    final validCourseId =
                        uniqueCourses.containsKey(_selectedCourseId)
                        ? _selectedCourseId
                        : (uniqueCourses.isNotEmpty
                              ? uniqueCourses.keys.first
                              : null);

                    return DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: validCourseId,
                        hint: Text(
                          'اختر الدورة...',
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            color: AppColors.inputHint,
                          ),
                        ),
                        isExpanded: true,
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: AppColors.primaryTeal,
                        ),
                        items: uniqueCourses.entries.map((entry) {
                          final course = entry.value;
                          final feeStr = course.fee % 1 == 0
                              ? course.fee.toInt().toString()
                              : course.fee.toString();
                          return DropdownMenuItem<String>(
                            value: entry.key,
                            child: Row(
                              children: [
                                Icon(
                                  course.isSummer
                                      ? Icons.wb_sunny_rounded
                                      : Icons.ac_unit_rounded,
                                  size: 16,
                                  color: course.isSummer
                                      ? const Color(0xFFC89336)
                                      : const Color(0xFF00796B),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${course.name} (رسم: $feeStr)',
                                    style: GoogleFonts.cairo(
                                      fontSize: 13,
                                      color: AppColors.textDark,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (course.isActive)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE8F5E9),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'نشطة',
                                      style: GoogleFonts.cairo(
                                        fontSize: 9.5,
                                        color: Colors.green.shade800,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (String? val) {
                          if (val != null && uniqueCourses.containsKey(val)) {
                            setState(() {
                              _selectedCourseId = val;
                              _selectedCourse = uniqueCourses[val];
                              if (_selectedCourse != null &&
                                  _selectedCourse!.fee > 0) {
                                _requiredFeeController.text =
                                    _selectedCourse!.fee % 1 == 0
                                    ? _selectedCourse!.fee.toInt().toString()
                                    : _selectedCourse!.fee.toString();
                                _autoDetectPaymentStatus();
                              }
                            });
                          }
                        },
                      ),
                    );
                  },
                ),
        ),

        const SizedBox(height: 12),

        // Teacher Selection
        _buildLabel('الآنسة / المعلمة'),
        const SizedBox(height: 6),
        Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300, width: 1),
          ),
          child: _isLoadingTeachers
              ? const Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : Builder(
                  builder: (context) {
                    final uniqueTeachers = <String, Teacher>{};
                    for (final t in _teachersList) {
                      final key = (t.id ?? t.name).toString();
                      if (key.isNotEmpty) uniqueTeachers[key] = t;
                    }

                    final validTeacherId =
                        uniqueTeachers.containsKey(_selectedTeacherId)
                        ? _selectedTeacherId
                        : (uniqueTeachers.isNotEmpty
                              ? uniqueTeachers.keys.first
                              : null);

                    return DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: validTeacherId,
                        hint: Text(
                          'اختر...',
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            color: AppColors.inputHint,
                          ),
                        ),
                        isExpanded: true,
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: AppColors.primaryTeal,
                        ),
                        items: uniqueTeachers.entries.map((entry) {
                          return DropdownMenuItem<String>(
                            value: entry.key,
                            child: Text(
                              entry.value.name,
                              style: GoogleFonts.cairo(
                                fontSize: 13,
                                color: AppColors.textDark,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (String? val) {
                          if (val != null && uniqueTeachers.containsKey(val)) {
                            setState(() {
                              _selectedTeacherId = val;
                              _selectedTeacher = uniqueTeachers[val];
                            });
                          }
                        },
                      ),
                    );
                  },
                ),
        ),

        const SizedBox(height: 12),

        _buildFormField(
          controller: _gradeController,
          label: 'ما حفظه',
          hint: 'مثال: جزء عم وتبارك',
        ),
      ],
    );
  }

  // Card 4: ملاحظات
  Widget _buildNotesCard() {
    return _formCard(
      title: 'ملاحظات',
      icon: Icons.edit_note_rounded,
      iconColor: const Color(0xFF00897B),
      children: [
        TextFormField(
          controller: _notesController,
          maxLines: 3,
          style: GoogleFonts.cairo(fontSize: 13, color: AppColors.textDark),
          decoration: InputDecoration(
            hintText: 'أي ملاحظات إضافية...',
            hintStyle: GoogleFonts.cairo(
              fontSize: 13,
              color: AppColors.inputHint,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.all(12),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.primaryTeal,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _formCard({
    required String title,
    required IconData icon,
    required Color iconColor,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200, width: 1),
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
          Row(
            children: [
              Icon(icon, size: 20, color: iconColor),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryTeal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Text(
      label,
      style: GoogleFonts.cairo(
        fontSize: 13,
        fontWeight: FontWeight.bold,
        color: AppColors.primaryTeal,
      ),
    );
  }

  // Card 4: البيانات المالية والرسوم
  Widget _buildPaymentDataCard() {
    final req = ArabicNumbers.parseDouble(_requiredFeeController.text) ?? 0.0;
    final paid = ArabicNumbers.parseDouble(_paidAmountController.text) ?? 0.0;
    final remaining = (req - paid) > 0 ? (req - paid) : 0.0;

    return _formCard(
      title: 'البيانات المالية والرسوم',
      icon: Icons.payments_rounded,
      iconColor: const Color(0xFF00796B),
      children: [
        // Required Fee & Paid Amount
        Row(
          children: [
            Expanded(
              child: _buildFormField(
                controller: _requiredFeeController,
                label: 'المبلغ المطلوب (الرسم)',
                hint: '0',
                isNumber: true,
                onChanged: (_) => _autoDetectPaymentStatus(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildFormField(
                controller: _paidAmountController,
                label: 'المبلغ المدفوع',
                hint: '0',
                isNumber: true,
                onChanged: (_) => _autoDetectPaymentStatus(),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Status & Remaining Row
        Row(
          children: [
            // Status Dropdown
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLabel('حالة الدفع'),
                  const SizedBox(height: 6),
                  Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300, width: 1),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedPaymentStatus,
                        isExpanded: true,
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: AppColors.primaryTeal,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'unpaid',
                            child: Text('غير مسدد'),
                          ),
                          DropdownMenuItem(
                            value: 'partial',
                            child: Text('مسدد جزئياً'),
                          ),
                          DropdownMenuItem(
                            value: 'paid',
                            child: Text('مسدد بالكامل'),
                          ),
                          DropdownMenuItem(
                            value: 'exempt',
                            child: Text('معفى / منحة'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _selectedPaymentStatus = val);
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),

            // Remaining Amount Pill
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLabel('المبلغ المتبقي'),
                  const SizedBox(height: 6),
                  Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: remaining > 0
                          ? const Color(0xFFFFF3E0)
                          : const Color(0xFFD7F5F0),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: remaining > 0
                            ? Colors.orange.shade300
                            : const Color(0xFF00796B).withValues(alpha: 0.3),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      remaining > 0
                          ? '${remaining % 1 == 0 ? remaining.toInt() : remaining} متبقي'
                          : 'لا يوجد متبقي',
                      style: GoogleFonts.cairo(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: remaining > 0
                            ? Colors.orange.shade900
                            : const Color(0xFF00796B),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Payment Notes / Receipt Number
        _buildFormField(
          controller: _paymentNotesController,
          label: 'ملاحظات الدفع / رقم الوصل',
          hint: 'مثال: رقم الإيصال، نقداً، دفعة أولى...',
        ),
      ],
    );
  }

  Widget _buildFormField({
    required TextEditingController controller,
    required String label,
    required String hint,
    bool isRequired = false,
    bool isPhone = false,
    bool isNumber = false,
    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: isPhone
              ? TextInputType.phone
              : (isNumber
                    ? const TextInputType.numberWithOptions(decimal: true)
                    : TextInputType.text),
          onChanged: onChanged,
          style: GoogleFonts.cairo(fontSize: 13, color: AppColors.textDark),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.cairo(
              fontSize: 13,
              color: AppColors.inputHint,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 10,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColors.primaryTeal,
                width: 1.5,
              ),
            ),
          ),
          validator: isRequired
              ? (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'هذا الحقل مطلوب';
                  }
                  return null;
                }
              : null,
        ),
      ],
    );
  }
}
