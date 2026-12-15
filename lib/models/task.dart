import 'package:uuid/uuid.dart';

const uuid = Uuid();

class TaskModel {
  /// งานที่ทำเสร็จแล้วจะถูกลบอัตโนมัติเมื่อครบช่วงเวลานี้
  static const autoDeleteAfter = Duration(days: 7);

  final String id;
  final String title;
  final DateTime deadline;
  final bool isCompleted;
  final String? courseName;

  /// เวลาที่กด "ทำเสร็จแล้ว" (null ถ้ายังไม่เสร็จ)
  final DateTime? completedAt;

  TaskModel({
    String? id,
    required this.title,
    required this.deadline,
    this.isCompleted = false,
    this.courseName,
    this.completedAt,
  }) : id = id ?? uuid.v4();

  /// วันที่งานนี้จะถูกลบอัตโนมัติ (เฉพาะงานที่เสร็จแล้ว)
  DateTime? get autoDeleteAt => completedAt?.add(autoDeleteAfter);

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'deadline': deadline.toIso8601String(),
    'isCompleted': isCompleted ? 1 : 0,
    'courseName': courseName,
    'completedAt': completedAt?.toIso8601String(),
  };

  factory TaskModel.fromMap(Map<String, dynamic> map) => TaskModel(
    id: map['id'] as String,
    title: map['title'] as String,
    deadline: DateTime.parse(map['deadline'] as String),
    isCompleted: (map['isCompleted'] as int) == 1,
    courseName: map['courseName'] as String?,
    completedAt: map['completedAt'] == null ? null : DateTime.tryParse(map['completedAt'] as String),
  );

  TaskModel copyWith({
    String? title,
    DateTime? deadline,
    bool? isCompleted,
    String? courseName,
  }) {
    final completed = isCompleted ?? this.isCompleted;
    return TaskModel(
      id: id,
      title: title ?? this.title,
      deadline: deadline ?? this.deadline,
      isCompleted: completed,
      courseName: courseName ?? this.courseName,
      // เพิ่งกดเสร็จ -> บันทึกเวลาตอนนี้, ยกเลิกเสร็จ -> ล้างค่า
      completedAt: completed ? (completedAt ?? DateTime.now()) : null,
    );
  }
}
