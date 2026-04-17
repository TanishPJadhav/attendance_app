class AttendanceRecord {
  int? id;
  int? semesterId; // ✅ NEW
  int slotId;
  String subject;
  String status;
  String date;
  String time;

  AttendanceRecord({
    this.id,
    this.semesterId,
    required this.slotId,
    required this.subject,
    required this.status,
    required this.date,
    required this.time,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'semesterId': semesterId,
        'slotId': slotId,
        'subject': subject,
        'status': status,
        'date': date,
        'time': time,
      };

  factory AttendanceRecord.fromMap(Map<String, dynamic> map) =>
      AttendanceRecord(
        id: map['id'],
        semesterId: map['semesterId'],
        slotId: map['slotId'],
        subject: map['subject'],
        status: map['status'],
        date: map['date'],
        time: map['time'],
      );
}