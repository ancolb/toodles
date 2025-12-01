import 'task.dart';

/*
  Note: for the implementation of the memento pattern I chose to manage the state updates entirely in memory.
  No state changes are persisted to the database, although this could be implemented in the future.
  This implementation is mainly to demonstrate the correct operations of the memento pattern.
*/

/// The memento component of the memento pattern
/// Keeps a snapshot of the state of the app
/// (task list and holidays) at a given time
class TaskListMemento {
  final String label;
  final DateTime timestamp;
  final List<Task> tasks;
  final Map<String, String> holidays;

  TaskListMemento({
    required this.label,
    required this.timestamp,
    required this.tasks,
    required this.holidays,
  });
}

/// The caretaker component of the memento pattern
/// This class maintains a list of all mementos (snapshots)
/// that have been taken, and allows the originator to retrieve
/// snapshots to set the state of the app to how it was when
/// the snapshot was taken.
class TaskListCaretaker {
  final List<TaskListMemento> _history = [];

  TaskListMemento? get lastSnapshot =>
      _history.isNotEmpty ? _history.last : null;

  void saveSnapshot({
    required List<Task> tasks,
    required Map<String, String> holidays,
    required String label,
  }) {
    _history.add(
      TaskListMemento(
        label: label,
        timestamp: DateTime.now(),
        tasks: List<Task>.from(tasks),
        holidays: Map<String, String>.from(holidays),
      ),
    );
  }
}
