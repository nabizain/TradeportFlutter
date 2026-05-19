import 'package:flutter/material.dart';
import 'package:tradeport/services/db_helper.dart';

class TaskDetailsScreen extends StatefulWidget {
  final int taskId;

  const TaskDetailsScreen({super.key, required this.taskId});

  @override
  State<TaskDetailsScreen> createState() => _TaskDetailsScreenState();
}

class _TaskDetailsScreenState extends State<TaskDetailsScreen> {
  Map<String, dynamic>? task;
  List<Map<String, dynamic>> stops = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final db = await DBHelper.database;

    final taskResult = await db.query(
      'Task',
      where: 'TaskID = ?',
      whereArgs: [widget.taskId],
    );

    final stopsResult = await db.query(
      'TaskStops',
      where: 'task_id = ?',
      whereArgs: [widget.taskId],
    );

    setState(() {
      task = taskResult.isNotEmpty ? taskResult.first : null;
      stops = stopsResult;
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
          : task == null
          ? const Center(child: Text("Task not found"))
          : Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🔷 TASK INFO CARD
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            task!['Title'] ?? '',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: getStatusColor(
                                task!['status']),
                            borderRadius:
                            BorderRadius.circular(20),
                          ),
                          child: Text(
                            task!['status'],
                            style: const TextStyle(
                                color: Colors.white),
                          ),
                        )
                      ],
                    ),

                    const SizedBox(height: 10),

                    Text(
                        "🚚 Drivers: ${task!['DriversRequired']}"),
                    Text(
                        "📅 Created: ${task!['created_at']}"),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 15),

            const Text(
              "Stops",
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            // 📍 STOPS LIST
            Expanded(
              child: stops.isEmpty
                  ? const Center(child: Text("No stops"))
                  : ListView.builder(
                itemCount: stops.length,
                itemBuilder: (context, index) {
                  final stop = stops[index];

                  return Card(
                    shape: RoundedRectangleBorder(
                      borderRadius:
                      BorderRadius.circular(10),
                    ),
                    child: ListTile(
                      leading: const Icon(
                          Icons.location_on,
                          color: Colors.blue),
                      title: Text(
                          stop['location'] ?? '-'),
                      subtitle: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                              "Start: ${stop['start_time']}"),
                          Text(
                              "End: ${stop['end_time']}"),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}