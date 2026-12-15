import 'package:uuid/uuid.dart';

const uuid = Uuid();

class Course {
  final String id;
  final String name;
  final String code;
  final String teacher;
  final int credits;

  Course({
    String? id,
    required this.name,
    required this.code,
    required this.teacher,
    required this.credits,
  }) : id = id ?? uuid.v4();

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'code': code,
    'teacher': teacher,
    'credits': credits,
  };

  factory Course.fromMap(Map<String, dynamic> map) => Course(
    id: map['id'] as String,
    name: map['name'] as String,
    code: map['code'] as String,
    teacher: map['teacher'] as String,
    credits: map['credits'] as int,
  );
}