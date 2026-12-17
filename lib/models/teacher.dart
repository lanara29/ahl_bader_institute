class Teacher {
  final dynamic id;
  final String name;
  final String circleName;
  final String ageRange;
  final String phone;
  final String joinDate;
  final String notes;

  Teacher({
    this.id,
    required this.name,
    this.circleName = '',
    required this.ageRange,
    required this.phone,
    required this.joinDate,
    this.notes = '',
  });

  String get displayCircleTitle =>
      circleName.trim().isNotEmpty ? circleName.trim() : 'حلقة الآنسة $name';

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'name': name,
      'circle_name': circleName,
      'age_range': ageRange,
      'subject': ageRange,
      'phone': phone,
      'join_date': joinDate,
      'notes': notes,
    };
    if (id != null) {
      map['id'] = id;
    }
    return map;
  }

  factory Teacher.fromMap(Map<String, dynamic> map, [String? docId]) {
    return Teacher(
      id: docId ?? map['id'],
      name: map['name'] as String? ?? '',
      circleName: map['circle_name'] as String? ?? '',
      ageRange: (map['age_range'] ?? map['subject']) as String? ?? '',
      phone: map['phone'] as String? ?? '',
      joinDate: (map['join_date'] as String?)?.isNotEmpty == true
          ? (map['join_date'] as String)
          : '${DateTime.now().day.toString().padLeft(2, '0')}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().year}',
      notes: map['notes'] as String? ?? '',
    );
  }

  Teacher copyWith({
    dynamic id,
    String? name,
    String? circleName,
    String? ageRange,
    String? phone,
    String? joinDate,
    String? notes,
  }) {
    return Teacher(
      id: id ?? this.id,
      name: name ?? this.name,
      circleName: circleName ?? this.circleName,
      ageRange: ageRange ?? this.ageRange,
      phone: phone ?? this.phone,
      joinDate: joinDate ?? this.joinDate,
      notes: notes ?? this.notes,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Teacher &&
          runtimeType == other.runtimeType &&
          ((id != null && other.id != null && id.toString() == other.id.toString()) ||
              (id == null && other.id == null && name == other.name));

  @override
  int get hashCode => id?.toString().hashCode ?? name.hashCode;
}
