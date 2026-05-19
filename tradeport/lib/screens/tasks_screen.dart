import 'package:flutter/material.dart';
import 'package:tradeport/services/db_helper.dart';
import 'task_details_screen.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  List<Map<String, dynamic>> tasks = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadTasks();
  }

  Future<void> loadTasks() async {
    final db = await DBHelper.database;

    final result = await db.query(
      'Task',
      orderBy: 'TaskID DESC',
    );

    setState(() {
      tasks = result;
      isLoading = false;
    });
  }

  Color getStatusColor(String status) {
    switch (status) {
      case 'queued':
        return Colors.orange;
      case 'in_progress':
        return Colors.blue;
      case 'completed':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        automaticallyImplyLeading: true, // keeps drawer/menu button
        elevation: 0, // optional: flatter look
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : tasks.isEmpty
          ? const Center(child: Text("No tasks found"))
          : ListView.builder(
        padding: const EdgeInsets.all(10),
        itemCount: tasks.length,
        itemBuilder: (context, index) {
          final task = tasks[index];

          return Card(
            child: ListTile(
              title: Text(task['Title'] ?? ''),
              subtitle: Text(
                  "Drivers: ${task['DriversRequired']}"),
              trailing: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: getStatusColor(task['status']),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  task['status'],
                  style: const TextStyle(color: Colors.white),
                ),
              ),

              //    OPEN DETAILS SCREEN
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TaskDetailsScreen(
                      taskId: task['TaskID'],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}