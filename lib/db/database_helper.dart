import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/teacher.dart';
import '../models/student.dart';
import '../models/course.dart';
import '../models/teacher_attendance.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // --- In-Memory Cache & In-Flight Request Deduplication ---
  List<Teacher>? _cachedTeachers;
  List<Student>? _cachedStudents;
  List<Course>? _cachedCourses;

  Future<List<Teacher>>? _teachersInFlight;
  Future<List<Student>>? _studentsInFlight;
  Future<List<Course>>? _coursesInFlight;

  void invalidateTeachersCache() => _cachedTeachers = null;
  void invalidateStudentsCache() => _cachedStudents = null;
  void invalidateCoursesCache() => _cachedCourses = null;

  void clearCache() {
    _cachedTeachers = null;
    _cachedStudents = null;
    _cachedCourses = null;
  }

  CollectionReference<Map<String, dynamic>> get _teachersCol =>
      _firestore.collection('teachers');

  CollectionReference<Map<String, dynamic>> get _studentsCol =>
      _firestore.collection('students');

  CollectionReference<Map<String, dynamic>> get _coursesCol =>
      _firestore.collection('courses');

  CollectionReference<Map<String, dynamic>> get _attendanceCol =>
      _firestore.collection('teacher_attendance');

  // --- Teacher Operations (Firebase Firestore - 100% Dynamic) ---

  Future<dynamic> insertTeacher(Teacher teacher) async {
    final map = teacher.toMap();
    map.remove('id');
    map['created_at'] = FieldValue.serverTimestamp();

    if (teacher.id != null && teacher.id.toString().isNotEmpty) {
      await _teachersCol.doc(teacher.id.toString()).set(map);
      invalidateTeachersCache();
      return teacher.id;
    } else {
      final docRef = await _teachersCol.add(map);
      invalidateTeachersCache();
      return docRef.id;
    }
  }

  Future<List<Teacher>> getTeachers({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedTeachers != null) {
      return List<Teacher>.from(_cachedTeachers!);
    }
    if (!forceRefresh && _teachersInFlight != null) {
      return _teachersInFlight!;
    }

    _teachersInFlight = _teachersCol.get().then((snapshot) {
      final list = snapshot.docs.map((doc) {
        return Teacher.fromMap(doc.data(), doc.id);
      }).toList();
      _cachedTeachers = list;
      return List<Teacher>.from(list);
    }).whenComplete(() => _teachersInFlight = null);

    return _teachersInFlight!;
  }

  Stream<List<Teacher>> streamTeachers() {
    return _teachersCol.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return Teacher.fromMap(doc.data(), doc.id);
      }).toList();
    });
  }

  Future<void> updateTeacher(Teacher teacher) async {
    if (teacher.id == null) return;
    final map = teacher.toMap();
    map.remove('id');
    map['updated_at'] = FieldValue.serverTimestamp();
    await _teachersCol.doc(teacher.id.toString()).update(map);
    invalidateTeachersCache();
  }

  Future<void> deleteTeacher(dynamic id) async {
    if (id == null) return;
    final batch = _firestore.batch();
    batch.delete(_teachersCol.doc(id.toString()));

    // تصفير الآنسة للطلاب التابعين لها تلقائياً حتى لا تبقى المعرفات معلقة
    final studentsById = await _studentsCol.where('teacher_id', isEqualTo: id).get();
    for (final doc in studentsById.docs) {
      batch.update(doc.reference, {
        'teacher_id': '',
        'teacher_name': '',
        'updated_at': FieldValue.serverTimestamp(),
      });
    }
    final studentsByStr = await _studentsCol.where('teacher_id', isEqualTo: id.toString()).get();
    for (final doc in studentsByStr.docs) {
      batch.update(doc.reference, {
        'teacher_id': '',
        'teacher_name': '',
        'updated_at': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    invalidateTeachersCache();
    invalidateStudentsCache();
  }

  // --- Student Operations (Firebase Firestore - 100% Dynamic) ---

  Future<dynamic> insertStudent(Student student) async {
    final map = student.toMap();
    map.remove('id');
    map['created_at'] = FieldValue.serverTimestamp();

    if (student.id != null && student.id.toString().isNotEmpty) {
      await _studentsCol.doc(student.id.toString()).set(map);
      invalidateStudentsCache();
      return student.id;
    } else {
      final docRef = await _studentsCol.add(map);
      invalidateStudentsCache();
      return docRef.id;
    }
  }

  Future<List<Student>> getAllStudents({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedStudents != null) {
      return List<Student>.from(_cachedStudents!);
    }
    if (!forceRefresh && _studentsInFlight != null) {
      return _studentsInFlight!;
    }

    _studentsInFlight = _studentsCol.get().then((snapshot) {
      final list = snapshot.docs.map((doc) {
        return Student.fromMap(doc.data(), doc.id);
      }).toList();
      _cachedStudents = list;
      return List<Student>.from(list);
    }).whenComplete(() => _studentsInFlight = null);

    return _studentsInFlight!;
  }

  Stream<List<Student>> streamStudents() {
    return _studentsCol.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return Student.fromMap(doc.data(), doc.id);
      }).toList();
    });
  }

  Future<List<Student>> getStudentsByTeacher(dynamic teacherId) async {
    final allStudents = await getAllStudents();
    return allStudents.where((s) {
      return s.teacherId.toString() == teacherId.toString();
    }).toList();
  }

  Future<void> updateStudent(Student student) async {
    if (student.id == null) return;
    final map = student.toMap();
    map.remove('id');
    map['updated_at'] = FieldValue.serverTimestamp();
    await _studentsCol.doc(student.id.toString()).update(map);
    invalidateStudentsCache();
  }

  Future<void> deleteStudent(dynamic id) async {
    if (id == null) return;
    await _studentsCol.doc(id.toString()).delete();
    invalidateStudentsCache();
  }

  Future<int> getStudentCountForTeacher(dynamic teacherId) async {
    final students = await getStudentsByTeacher(teacherId);
    return students.length;
  }

  Future<void> updateStudentTeacher({
    required dynamic studentId,
    required dynamic teacherId,
    required String teacherName,
  }) async {
    if (studentId == null) return;
    await _studentsCol.doc(studentId.toString()).update({
      'teacher_id': teacherId,
      'teacher_name': teacherName,
      'updated_at': FieldValue.serverTimestamp(),
    });
    invalidateStudentsCache();
  }

  // --- Course Operations (Firebase Firestore - 100% Dynamic) ---

  Future<dynamic> insertCourse(Course course) async {
    final map = course.toMap();
    map.remove('id');
    map['created_at'] = FieldValue.serverTimestamp();

    // If this course is marked active, make sure other courses are marked inactive
    if (course.isActive) {
      await _deactivateAllCourses();
    }

    if (course.id != null && course.id.toString().isNotEmpty) {
      await _coursesCol.doc(course.id.toString()).set(map);
      invalidateCoursesCache();
      return course.id;
    } else {
      final docRef = await _coursesCol.add(map);
      invalidateCoursesCache();
      return docRef.id;
    }
  }

  Future<List<Course>> getCourses({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedCourses != null) {
      return List<Course>.from(_cachedCourses!);
    }
    if (!forceRefresh && _coursesInFlight != null) {
      return _coursesInFlight!;
    }

    _coursesInFlight = _coursesCol.orderBy('year', descending: true).get().then((snapshot) {
      final list = snapshot.docs.map((doc) {
        return Course.fromMap(doc.data(), doc.id);
      }).toList();
      _cachedCourses = list;
      return List<Course>.from(list);
    }).whenComplete(() => _coursesInFlight = null);

    return _coursesInFlight!;
  }

  Stream<List<Course>> streamCourses() {
    return _coursesCol.orderBy('year', descending: true).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return Course.fromMap(doc.data(), doc.id);
      }).toList();
    });
  }

  Future<Course?> getActiveCourse({bool forceRefresh = false}) async {
    final all = await getCourses(forceRefresh: forceRefresh);
    if (all.isEmpty) return null;
    for (final c in all) {
      if (c.isActive) return c;
    }
    return all.first;
  }

  Future<void> setActiveCourse(dynamic courseId) async {
    if (courseId == null) return;
    final batch = _firestore.batch();
    final allSnapshot = await _coursesCol.get();

    for (final doc in allSnapshot.docs) {
      final isTarget = doc.id == courseId.toString();
      batch.update(doc.reference, {
        'is_active': isTarget,
        'updated_at': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    invalidateCoursesCache();
  }

  Future<void> _deactivateAllCourses() async {
    final activeSnapshot = await _coursesCol.where('is_active', isEqualTo: true).get();
    final batch = _firestore.batch();
    for (final doc in activeSnapshot.docs) {
      batch.update(doc.reference, {'is_active': false});
    }
    await batch.commit();
    invalidateCoursesCache();
  }

  Future<void> updateCourse(Course course) async {
    if (course.id == null) return;
    if (course.isActive) {
      await _deactivateAllCourses();
    }
    final map = course.toMap();
    map.remove('id');
    map['updated_at'] = FieldValue.serverTimestamp();
    await _coursesCol.doc(course.id.toString()).update(map);
    invalidateCoursesCache();
  }

  Future<void> deleteCourse(dynamic id) async {
    if (id == null) return;
    final batch = _firestore.batch();
    batch.delete(_coursesCol.doc(id.toString()));

    // تصفير معرف الدورة للطلاب المسجلين بها تلقائياً
    final studentsById = await _studentsCol.where('course_id', isEqualTo: id).get();
    for (final doc in studentsById.docs) {
      batch.update(doc.reference, {
        'course_id': '',
        'course_name': '',
        'updated_at': FieldValue.serverTimestamp(),
      });
    }
    final studentsByStr = await _studentsCol.where('course_id', isEqualTo: id.toString()).get();
    for (final doc in studentsByStr.docs) {
      batch.update(doc.reference, {
        'course_id': '',
        'course_name': '',
        'updated_at': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    invalidateCoursesCache();
    invalidateStudentsCache();
  }

  Future<List<Student>> getStudentsByCourse(dynamic courseId) async {
    final all = await getAllStudents();
    final target = courseId?.toString();
    return all.where((s) => s.matchesCourseIdOrName(target)).toList();
  }

  Future<int> getStudentCountForCourse(dynamic courseId) async {
    final list = await getStudentsByCourse(courseId);
    return list.length;
  }

  // --- Teacher Attendance Operations (Firebase Firestore) ---

  /// معرّف الوثيقة الثابت لكل يوم ودورة: YYYY-MM-DD_courseId
  String getAttendanceDocId(String date, dynamic courseId) => '${date}_$courseId';

  Future<void> saveTeacherAttendance(TeacherAttendance attendance) async {
    final docId = attendance.id.isNotEmpty
        ? attendance.id
        : getAttendanceDocId(attendance.date, attendance.courseId);

    final map = attendance.toMap();
    map['updated_at'] = FieldValue.serverTimestamp();

    await _attendanceCol.doc(docId).set(map, SetOptions(merge: true));
  }

  Future<TeacherAttendance?> getTeacherAttendance(String date, dynamic courseId) async {
    final docId = getAttendanceDocId(date, courseId);
    final doc = await _attendanceCol.doc(docId).get();
    if (!doc.exists || doc.data() == null) return null;
    return TeacherAttendance.fromMap(doc.data()!, doc.id);
  }

  Stream<TeacherAttendance?> streamTeacherAttendance(String date, dynamic courseId) {
    final docId = getAttendanceDocId(date, courseId);
    return _attendanceCol.doc(docId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return TeacherAttendance.fromMap(doc.data()!, doc.id);
    });
  }

  Future<List<TeacherAttendance>> getAttendanceForCourse(dynamic courseId) async {
    final snapshot = await _attendanceCol
        .where('course_id', isEqualTo: courseId)
        .get();

    final list = snapshot.docs
        .map((doc) => TeacherAttendance.fromMap(doc.data(), doc.id))
        .toList();
    list.sort((a, b) => b.date.compareTo(a.date)); // الأحدث أولاً
    return list;
  }

  Future<List<TeacherAttendance>> getAttendanceForMonth({
    required dynamic courseId,
    required int year,
    required int month,
  }) async {
    final monthStr = month.toString().padLeft(2, '0');
    final startPrefix = '$year-$monthStr-01';
    final endPrefix = '$year-$monthStr-31';

    // الاستعلام بحسب course_id فقط ثم التصفية محلياً لتفادي الحاجة لإنشاء Composite Index في Firestore
    final snapshot = await _attendanceCol
        .where('course_id', isEqualTo: courseId)
        .get();

    final list = snapshot.docs
        .map((doc) => TeacherAttendance.fromMap(doc.data(), doc.id))
        .where((a) =>
            a.date.compareTo(startPrefix) >= 0 &&
            a.date.compareTo(endPrefix) <= 0)
        .toList();
    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  Future<void> deleteTeacherAttendance(String id) async {
    await _attendanceCol.doc(id).delete();
  }
}
