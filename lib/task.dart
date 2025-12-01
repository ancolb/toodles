/// Model for a task object.
class Task {
  final String? id;
  final String title;
  final DateTime? dueDate;
  final bool completed;

  Task({this.id, required this.title, this.dueDate, this.completed = false});

  //Helper method to allow easy adjustments to tasks (such as completion)
  Task copyWith({
    String? id,
    String? title,
    DateTime? dueDate,
    bool? completed,
  }) => Task(
    id: id ?? this.id,
    title: title ?? this.title,
    dueDate: dueDate ?? this.dueDate,
    completed: completed ?? this.completed,
  );

  //Helper method to convert a task into a JSON structure suitable for Firebase storage
  Map<String, dynamic> toJson() => {
    'title': title,
    'dueDate': dueDate?.toIso8601String(),
    'completed': completed,
  };

  //Helper static method to allow conversion of tasks retrieved from firebase
  static Task fromFirebase(String id, Map<dynamic, dynamic> json) => Task(
    id: id,
    title: json['title'] as String,
    dueDate: json['dueDate'] != null
        ? DateTime.parse(json['dueDate'] as String)
        : null,
    completed: (json['completed'] as bool?) ?? false,
  );
}
