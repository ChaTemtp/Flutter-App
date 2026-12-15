import 'package:uuid/uuid.dart';

const uuid = Uuid();

class ScheduleModel {
  final String id;
  final String courseName;
  final String room;
  final String startTime;
  final String endTime;
  final int dayOfWeek; // 0 = Mon, 6 = Sun

  ScheduleModel({
    String? id,
    required this.courseName,
    required this.room,
    required this.startTime,
    required this.endTime,
    required this.dayOfWeek,
  }) : id = id ?? uuid.v4();

  Map<String, dynamic> toMap() => {
    'id': id,
    'courseName': courseName,
    'room': room,
    'startTime': startTime,
    'endTime': endTime,
    'dayOfWeek': dayOfWeek,
  };

  factory ScheduleModel.fromMap(Map<String, dynamic> map) => ScheduleModel(
    id: map['id'] as String,
    courseName: map['courseName'] as String,
    room: map['room'] as String,
    startTime: map['startTime'] as String,
    endTime: map['endTime'] as String,
    dayOfWeek: map['dayOfWeek'] as int,
  );
}
