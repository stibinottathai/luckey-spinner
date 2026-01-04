class Participant {
  final int? id;
  final String name;

  Participant({this.id, required this.name});

  Map<String, dynamic> toMap() {
    return {'id': id, 'name': name};
  }

  factory Participant.fromMap(Map<String, dynamic> map) {
    return Participant(id: map['id'] as int?, name: map['name'] as String);
  }

  Participant copyWith({int? id, String? name}) {
    return Participant(id: id ?? this.id, name: name ?? this.name);
  }
}
