import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'firebase_options.dart';
import 'task.dart';
import 'task_dialog.dart';
import 'toodles_backend.dart';
import 'holiday_service.dart';
import 'task_list_memento.dart';

/// This is the main entry point for the Toodles application.
/// It combines the front end with the back end by:
///  - displaying and updating the task list
///  - coordinating calls to the ToodlesBackend facade
///  - using the HolidayService adapter to check Nager.date for holidays
///  - integrating with Firebase Realtime Database and Auth
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

/// Widget representing the app itself
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Toodles',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      builder: (context, child) => Center(
        child:
            //Format maxwidth to give web demo a size similar to a phone
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 480),
              child: child,
            ),
      ),
      home: const MainPage(title: 'Toodles'),
    );
  }
}

/// Main page to be displayed in the app, responsible
/// for displaying the task list and handling user actions.
/// Current app only uses this one page, however
/// this could be expanded in the future.
class MainPage extends StatefulWidget {
  const MainPage({super.key, required this.title});

  final String title;

  @override
  State<MainPage> createState() => _MainPageState();
}

/// State for the MainPage widget.
/// Acts as the originator in the memento pattern,
/// saving and loading the TaskListMemento objects,
/// and coordinates calls to the ToodlesBackend facade
/// and HolidayService adapter.
class _MainPageState extends State<MainPage> {
  late ToodlesBackend _backend;
  List<Task> _tasks = [];
  bool _loading = true;
  final HolidayService _hs = NagerDateHolidayAdapter();
  Map<String, String> _holidays = {};
  final TaskListCaretaker _caretaker = TaskListCaretaker();

  @override
  void initState() {
    super.initState();
    _setup();
  }

  /// Initial setup when loading the app
  /// Ensures user is signed in before
  /// creating the backend facade, and
  /// loads tasks from the backend
  Future<void> _setup() async {
    setState(() {
      _loading = true;
    });

    await _ensureSignedIn();

    _backend = FirebaseToodlesBackend();
    await _loadTasks();
  }

  /// Ensures the user is authenticated before accessing the backend
  /// Current implementation uses Firebase anonymous authentication
  /// which will create a new user as required, however the function
  /// could be expanded in the future to allow for personalized user sessions
  Future<void> _ensureSignedIn() async {
    final auth = FirebaseAuth.instance;
    if (auth.currentUser == null) {
      await auth.signInAnonymously();
    }
  }

  /// Calls the HolidayService adapter for a task with a given due date.
  /// If the date is a holiday it gets added to the holiday map to
  /// allow for displaying the holiday beneath the task
  Future<void> _checkToAddTaskHoliday(String id, DateTime date) async {
    String? holiday = await _hs.getHolidayName(date: date);

    if (!mounted) return;

    setState(() {
      if (holiday != null) {
        //Holiday was found for that date, add to map
        _holidays[id] = holiday;
      } else {
        //No holiday was found, remove the entry for the task in the map
        _holidays.remove(id);
      }
    });
  }

  /// Retrieve all task data from the backend facade
  Future<void> _loadTasks() async {
    List<Task> data = await _backend.loadTasks();

    //Check each given due date for any holidays using the HolidayService adapter
    for (Task t in data) {
      if (t.id == null || t.dueDate == null) continue;
      _checkToAddTaskHoliday(t.id!, t.dueDate!);
    }

    setState(() {
      _tasks = data;
      _loading = false;
    });
  }

  /// Create a new task, using the backend facade to persist the data
  /// and appending the new task to _task list in memory
  Future<void> _createTask(title, date) async {
    Task saved = await _backend.createTask(Task(title: title, dueDate: date));
    if (saved.id != null && date != null) {
      //If a due date was given check for holiday
      _checkToAddTaskHoliday(saved.id!, date);
    }
    setState(() {
      _tasks.add(saved);
    });
  }

  /// Updates an existing task with the backend facade and the in-memory list
  Future<void> _updateTask(String id, String title, DateTime? date) async {
    //Ensure the task exists in the current list
    int index = _tasks.indexWhere((t) => t.id == id);
    if (index == -1) return;

    //Create a new task with the new information, while maintaining the completed status
    Task updated = Task(
      id: id,
      title: title,
      dueDate: date,
      completed: _tasks[index].completed,
    );

    //Persist the update to the backend facade
    await _backend.updateTask(updated);

    //If a due date was given check for holiday
    if (date != null) {
      _checkToAddTaskHoliday(id, date);
    } else {
      _holidays.remove(id);
    }

    //Refresh the state with the updated task data
    setState(() {
      _tasks[index] = updated;
    });
  }

  /// Remove the task from the backend facade and in-memory list
  Future<void> _deleteTask(String id) async {
    await _backend.deleteTask(id);
    setState(() {
      _tasks.removeWhere((task) => task.id == id);
      _holidays.remove(id);
    });
  }

  /// Reverses the completed status of a task in the backend facade and in-memory list.
  Future<void> _toggleComplete(String id) async {
    int index = _tasks.indexWhere((t) => t.id == id);
    if (index == -1) return;

    Task updated = _tasks[index].copyWith(completed: !_tasks[index].completed);

    await _backend.updateTask(updated);

    setState(() {
      _tasks[index] = updated;
    });
  }

  /// Acts as the originator in the memento pattern by capturing current
  /// task and holiday data as a new TaskListMemento, using TaskListCaretaker
  /// to store and maintain this data.
  void _saveSnapshot() {
    final label = DateTime.now().toIso8601String();
    _caretaker.saveSnapshot(tasks: _tasks, holidays: _holidays, label: label);

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Snapshot saved!")));
  }

  /// Restores the task and holiday information from the most recent
  /// TaskListMemento provided by the TaskListCaretaker, acting as the
  /// originator in the memento pattern by replacing the current state
  /// of the app with the snapshot's data.
  void _restoreLastSnapshot() {
    final TaskListMemento? memento = _caretaker.lastSnapshot;

    //Ensure a memento was retrieved before attempting to update the state
    if (memento == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("No saved snapshots")));
    } else {
      setState(() {
        _tasks = List<Task>.from(memento.tasks);
        _holidays = Map<String, String>.from(memento.holidays);
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Restored ${memento.label}")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
        actions: [
          //Memento state management buttons added to the app bar
          IconButton(
            onPressed: _saveSnapshot,
            tooltip: "Save Snapshot",
            icon: Icon(Icons.save),
          ),
          IconButton(
            onPressed: _restoreLastSnapshot,
            tooltip: "Load Snapshot",
            icon: Icon(Icons.restore),
          ),
        ],
      ),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: <Widget>[
          SizedBox(height: 10),
          const Text(
            'Tasks:',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
          ),
          Expanded(
            child: _loading
                //Show loading symbol while data is being retrieved
                ? Center(child: CircularProgressIndicator())
                //If data is loaded build list
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: _tasks.length,
                    itemBuilder: (context, index) {
                      //Retrieve the current task being displayed from the list
                      Task t = _tasks[index];

                      return Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: 2,
                          horizontal: 15,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                //Checkbox
                                IconButton(
                                  onPressed: () => _toggleComplete(t.id!),
                                  icon: (t.completed)
                                      ? Icon(Icons.check_box)
                                      : Icon(Icons.check_box_outline_blank),
                                ),
                                SizedBox(width: 10),
                                Text(t.title, style: TextStyle(fontSize: 16)),
                                Spacer(),
                                //Update button
                                IconButton(
                                  onPressed: () {
                                    if (t.id == null) return;
                                    TaskDialog.show(
                                      context,
                                      id: t.id,
                                      initialTitle: t.title,
                                      initialDate: t.dueDate,
                                      onSubmit: (title, date) =>
                                          _updateTask(t.id!, title, date),
                                    );
                                  },
                                  icon: Icon(Icons.edit),
                                ),
                                //Delete button
                                IconButton(
                                  onPressed: () => _deleteTask(t.id!),
                                  icon: Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                ),
                              ],
                            ),
                            //If due date is not null display it underneath the task
                            (t.dueDate != null)
                                ? Row(
                                    children: [
                                      SizedBox(width: 50),
                                      Text(
                                        "Due On: ${DateFormat('yyyy-MM-dd').format(t.dueDate!)}",
                                        style: TextStyle(
                                          color:
                                              (t.dueDate!.isBefore(
                                                DateTime.now(),
                                              ))
                                              ? Colors.red
                                              : Colors.black,
                                        ),
                                      ),
                                      SizedBox(width: 10),
                                      //Display holiday name if it's been found
                                      (_holidays[t.id] != null)
                                          ? Text(
                                              "(${_holidays[t.id]!})",
                                              style: TextStyle(
                                                fontStyle: FontStyle.italic,
                                              ),
                                            )
                                          : SizedBox(),
                                    ],
                                  )
                                : SizedBox(),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          TaskDialog.show(
            context,
            onSubmit: (title, date) {
              _createTask(title, date);
            },
          );
        },
        tooltip: 'New Task',
        child: const Icon(Icons.add),
      ),
    );
  }
}
