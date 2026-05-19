import 'package:flutter/material.dart';
import 'package:tradeport/services/db_helper.dart';

import '../services/formatDate.dart';

class RejectedTasksScreen extends StatefulWidget {
  const RejectedTasksScreen({super.key});

  @override
  State<RejectedTasksScreen> createState() => _RejectedTasksScreenState();
}

class _RejectedTasksScreenState extends State<RejectedTasksScreen> {
  List<Map<String, dynamic>> rejectedTasks = [];

  @override
  void initState() {
    super.initState();
    fetchRejectedTasks();
  }

  Future<void> fetchRejectedTasks() async {
    final db = await DBHelper.database;

    final result = await db.rawQuery('''
      SELECT 
        t.TaskTypeID,
        t.Title,
        t.Description,
        t.CreatedOn,
        r.Reason,
        r.CreatedAt
      FROM TaskType t
      LEFT JOIN Reason r ON t.TaskTypeID = r.TaskTypeID
      WHERE t.Status = 'rejected'
      ORDER BY t.TaskTypeID DESC
    ''');

    setState(() {
      rejectedTasks = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        automaticallyImplyLeading: true, // keeps drawer/menu button
        elevation: 0, // optional: flatter look
      ),
      body: rejectedTasks.isEmpty
          ? const Center(child: Text("No rejected tasks found"))
          : ListView.builder(
        itemCount: rejectedTasks.length,
        itemBuilder: (context, index) {
          final task = rejectedTasks[index];

          return Card(
            margin: const EdgeInsets.all(10),
            elevation: 3,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    task['Title'] ?? '',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 6),

                  // Description
                  Text(task['Description'] ?? ''),

                  const SizedBox(height: 10),

                  // Reason
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.cancel, color: Colors.red),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          task['Reason'] ?? 'No reason provided',
                          style: const TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Date
                  Text(
                    "Declined: ${formatDate(task['CreatedAt']) ?? ''}",
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}