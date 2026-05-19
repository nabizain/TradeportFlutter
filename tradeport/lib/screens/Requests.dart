import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tradeport/services/db_helper.dart';
import 'package:tradeport/widgets/task_clarify_popup.dart';

import '../widgets/allocate_task_popup.dart';
import '../widgets/task_popup.dart';

class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  List<Map<String, dynamic>> allTasks = [];
  List<Map<String, dynamic>> displayedTasks = [];

  int? userId;
  bool isLoading = true;

  // 🔍 Search
  String searchText = '';

  // 📄 Pagination
  int currentPage = 0;
  final int pageSize = 6;

  int? userRoleId;

  @override
  void initState() {
    super.initState();
    loadTasks();
    _loadSession();
  }

  Future<int?> _loadSession() async {
    final prefs = await SharedPreferences.getInstance();

    final int? id = prefs.getInt('userId');
    final int? roleId = prefs.getInt('userRoleId');

    setState(() {
      userId = id;
      userRoleId = roleId;
    });

    return id;
  }

  // ================= LOAD TASKS =================
  Future<void> loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    userId = prefs.getInt('userId');
    final int? sessionUserId = await _loadSession();
    if (userId != null) {
      final data = await DBHelper.getTasksByUser(sessionUserId!);

      setState(() {
        allTasks = data;
        applyFilters();
        isLoading = false;
      });
    }
  }

  // ================= SEARCH + PAGINATION =================
  void applyFilters() {
    List<Map<String, dynamic>> filtered = allTasks.where((task) {
      final title = task['Title'].toString().toLowerCase();
      final type = task['TaskType'].toString().toLowerCase();

      return title.contains(searchText.toLowerCase()) ||
          type.contains(searchText.toLowerCase());
    }).toList();

    // pagination slice
    final start = 0;
    final end = (currentPage + 1) * pageSize;

    displayedTasks = filtered.take(end).toList();
  }

  // ================= LOAD MORE =================
  void loadMore() {
    setState(() {
      currentPage++;
      applyFilters();
    });
  }

  // ================= DELETE =================
  Future<void> deleteTask(int taskId) async {
    await DBHelper.deleteTask(taskId);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Task deleted")),
    );

    loadTasks(); // refresh
  }

  Future<void> deleteStop(int taskId) async {
    await DBHelper.deleteStop(taskId);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Stop deleted")),
    );

    loadTasks(); // refresh
  }

  // ================= UI =================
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
          : Column(
        children: [

          // 🔍 SEARCH BAR
          Padding(
            padding: const EdgeInsets.all(10),
            child: TextField(
              decoration: const InputDecoration(
                hintText: "Search by title or type",
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  searchText = value;
                  currentPage = 0;
                  applyFilters();
                });
              },
            ),
          ),
          Expanded(
            child: displayedTasks.isEmpty
                ? const Center(child: Text("No tasks found"))
                : GridView.builder(
              padding: const EdgeInsets.all(10),
              gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.65,
              ),
              itemCount: displayedTasks.length,
              itemBuilder: (context, index) {
                final task = displayedTasks[index];
                final status =
                (task['Status'] ?? 'pending').toString().toLowerCase();
                return Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task['Title'] ?? '',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold),
                        ),

                        const SizedBox(height: 5),

                        Text(task['TaskType'] ?? ''),

                        const SizedBox(height: 5),

                        Text(
                          task['Description'] ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),

                        const Spacer(),

                        Text(
                          "Status: ${task['Status'] ?? 'pending'}",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: (task['Status'] ?? 'pending') == 'pending'
                                ? Colors.orange
                                : Colors.green,
                          ),
                        ),

                        const SizedBox(height: 5),

                        Text(
                            "Drivers: ${task['DriversRequired']}"),

                        const SizedBox(height: 8),

                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                            ),
                            onPressed: () async {
                              // Optional: confirm before deleting
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: const Text("Confirm Cancel"),
                                  content: const Text("Are you sure you want to cancel this task and its stop?"),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("No")),
                                    TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Yes")),
                                  ],
                                ),
                              );

                              if (confirm != true) return;

                              // First delete stop, then task
                              await deleteStop(task['TaskTypeID']);
                              await deleteTask(task['TaskTypeID']);

                              // Refresh tasks
                              await loadTasks();
                            },
                            child: const Text("Cancel"),
                          ),
                        ),

                        if (status == 'clarify')
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                              ),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => TaskClarifyPopup(
                                      taskId: task['TaskTypeID'],
                                      task: task,
                                    ),
                                  ),
                                ).then((_) => loadTasks());
                              },
                              child: const Text("Edit"),
                            ),
                          ),

                        if (userRoleId == 2 || userRoleId == 3)
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                              ),
                              onPressed: () async {

                                final result = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => AllocateTaskPopup(
                                      taskId: task['TaskTypeID'],
                                    ),
                                  ),
                                );

                                if (result == true) {
                                  loadTasks();
                                }
                              },
                              child: const Text("Allocate"),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // 📄 LOAD MORE BUTTON
          if (displayedTasks.length < allTasks.length)
            Padding(
              padding: const EdgeInsets.all(10),
              child: ElevatedButton(
                onPressed: loadMore,
                child: const Text("Load More"),
              ),
            ),
        ],
      ),
    );
  }
}