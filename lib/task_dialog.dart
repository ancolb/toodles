import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Class for adding and editing task data
/// This class mainly constructs the UI elements of the dialog,
/// relying on the calling class (MainPage) to pass a callback
/// function to perform data manipulation
class TaskDialog extends StatefulWidget {
  final String? id;
  final String? initialTitle;
  final DateTime? initialDate;
  final void Function(String title, DateTime? date) onSubmit;

  const TaskDialog({
    super.key,
    this.id,
    this.initialTitle,
    this.initialDate,
    required this.onSubmit,
  });

  @override
  State<TaskDialog> createState() => _TaskDialogState();

  /// Static helper method to show the dialog
  static Future show(
    BuildContext context, {
    String? id,
    String? initialTitle,
    DateTime? initialDate,
    required void Function(String title, DateTime? date) onSubmit,
  }) {
    return showDialog(
      context: context,
      builder: (BuildContext context) => TaskDialog(
        id: id,
        initialTitle: initialTitle,
        initialDate: initialDate,
        onSubmit: onSubmit,
      ),
    );
  }
}

class _TaskDialogState extends State<TaskDialog> {
  late TextEditingController titleController;
  late TextEditingController dateController;
  DateTime? date;

  /// Shows the datepicker and stores the date selected
  Future<void> _pickDate() async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: widget.initialDate ?? DateTime.now(),
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      date = picked;
      dateController.text = DateFormat("yyyy-MM-dd").format(picked);
    }
  }

  @override
  void initState() {
    super.initState();
    //Create the controllers only on widget init
    titleController = TextEditingController(text: widget.initialTitle ?? '');

    String initialDateString = '';
    if (widget.initialDate != null) {
      date = widget.initialDate;
      initialDateString = DateFormat('yyyy-MM-dd').format(widget.initialDate!);
    }

    dateController = TextEditingController(text: initialDateString);
  }

  @override
  void dispose() {
    titleController.dispose();
    dateController.dispose();
    super.dispose();
  }

  //Define the style for input fields to ensure consistent styling
  InputDecoration fieldDecoration = InputDecoration(
    border: OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(10)),
    ),
    filled: true,
    fillColor: Colors.white,
  );

  @override
  Widget build(BuildContext context) {
    return Dialog(
      constraints: BoxConstraints(maxWidth: 400, minHeight: 0),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            //If no id was passed to the dialog we're creating new task
            //If id was passed we're editing a task
            Center(
              child: Text(
                (widget.id == null) ? "New Task" : "Edit Task",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
            SizedBox(height: 10),
            Text(
              "Task Title:",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            TextField(decoration: fieldDecoration, controller: titleController),
            SizedBox(height: 10),
            Text(
              "Due Date:",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            TextField(
              canRequestFocus: false,
              controller: dateController,
              decoration: fieldDecoration,
              textAlign: TextAlign.center,
              onTap: () {
                //When this field is tapped show the datepicker
                setState(() {
                  _pickDate();
                });
              },
            ),
            //Clear button to allow users to set dueDate to null
            TextButton(
              onPressed: () {
                date = null;
                dateController.text = '';
              },
              child: Text("Clear Date"),
            ),
            SizedBox(height: 20),
            Center(
              child: ElevatedButton(
                onPressed: () {
                  widget.onSubmit(titleController.text, date);
                  Navigator.pop(context);
                },
                child: Text(
                  "Submit",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
