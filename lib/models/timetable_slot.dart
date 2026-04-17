class TimetableSlot {
  int? id;
  int? semesterId; // ✅ NEW
  String subject;
  String day;
  String startTime;
  String endTime;
  bool isTemp;

  TimetableSlot({
    this.id,
    this.semesterId,
    required this.subject,
    required this.day,
    required this.startTime,
    required this.endTime,
    this.isTemp = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'semesterId': semesterId,
        'subject': subject,
        'day': day,
        'startTime': startTime,
        'endTime': endTime,
        'isTemp': isTemp ? 1 : 0,
      };

  factory TimetableSlot.fromMap(Map<String, dynamic> map) =>
      TimetableSlot(
        id: map['id'],
        semesterId: map['semesterId'],
        subject: map['subject'],
        day: map['day'],
        startTime: map['startTime'],
        endTime: map['endTime'],
        isTemp: (map['isTemp'] ?? 0) == 1,
      );
}