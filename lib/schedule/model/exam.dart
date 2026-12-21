import 'schedule_day_rules.dart' show scheduleDateKey;

class ExamTable {
  List<Exam> exams;

  ExamTable(this.exams);

  ExamTable.fromJson(Map<String, dynamic> map)
      : exams = []..addAll((map['exams'] as List).map((e) => Exam.fromJson(e)));

  Map<String, dynamic> toJson() => {
        'exams': exams.map((e) => e.toJson()).toList(),
      };
}

class Exam {
  String id;
  String name;
  String type;
  String date;
  String arrange;
  String location;
  String seat;
  String state;
  String ext;

  Exam(this.id, this.name, this.type, this.date, this.arrange, this.location,
      this.seat, this.state, this.ext);

  DateTime? get scheduledDate {
    final parsed = DateTime.tryParse(date);
    if (parsed == null || parsed.year < 1900 || parsed.year > 2100) return null;
    // tryParse 会把 2 月 30 日等无效日期自动进位。
    return date == scheduleDateKey(parsed) ? parsed : null;
  }

  String get place {
    final parts = [
      if (location.isNotEmpty) location,
      if (seat.isNotEmpty && seat != '地点未安排')
        seat.startsWith('座位') ? seat : '座位$seat',
    ];
    return parts.isEmpty ? '地点未安排' : parts.join('-');
  }

  Exam.fromJson(Map<String, dynamic> map)
      : id = map['id'],
        name = map['name'],
        type = map['type'],
        date = map['date'] is String ? map['date'] : '',
        arrange = map['arrange'] is String ? map['arrange'] : '',
        location = map['location'],
        seat = map['seat'],
        state = map['state'],
        ext = map['ext'];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'date': date,
        'arrange': arrange,
        'location': location,
        'seat': seat,
        'state': state,
        'ext': ext,
      };
}
