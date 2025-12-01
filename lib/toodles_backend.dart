import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'task.dart';

///  The ToodlesBackend demonstrates the Facade structural pattern.
///  It provides a common interface for data operations, hiding the specifics
///  of the database connection from the rest of the app. The app currently
///  only uses a firebase connection but could be expanded to use
///  other types of data stores as well or instead.
abstract class ToodlesBackend {
  Future<List<Task>> loadTasks();
  Future<Task> createTask(Task task);
  Future<void> updateTask(Task task);
  Future<void> deleteTask(String id);
}

/// Concrete implementation of ToodlesBackend that utilizes
/// Firebase for data storage and modification.
class FirebaseToodlesBackend implements ToodlesBackend {
  late final DatabaseReference _tasksRef;

  FirebaseToodlesBackend() {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    _tasksRef = FirebaseDatabase.instance.ref('users/$uid/tasks');
  }

  /// Retrieves all task data from the firebase datastore
  @override
  Future<List<Task>> loadTasks() async {
    final snapshot = await _tasksRef.get();
    if (!snapshot.exists) return [];

    final value = snapshot.value;
    if (value is! Map) return [];

    final data = Map<dynamic, dynamic>.from(value);

    return data.entries.map((e) {
      final id = e.key as String;
      final json = Map<dynamic, dynamic>.from(e.value as Map);
      return Task.fromFirebase(id, json);
    }).toList();
  }

  //Adds a new task to the firebase datastore
  @override
  Future<Task> createTask(Task task) async {
    final ref = _tasksRef.push();
    await ref.set(task.toJson());
    final id = ref.key!;
    return task.copyWith(id: id);
  }

  //Updates an existing task with new properties
  @override
  Future<void> updateTask(Task task) async {
    //Ensure an existing task was passed
    if (task.id == null) return;
    await _tasksRef.child(task.id!).set(task.toJson());
  }

  //Removes a task with a given ID from the datastore
  @override
  Future<void> deleteTask(String id) async {
    await _tasksRef.child(id).remove();
  }
}
