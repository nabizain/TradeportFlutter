import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tradeport/services/db_helper.dart';

class CancelScreen extends StatefulWidget {
  const CancelScreen({super.key});

  @override
  State<CancelScreen> createState() => _CancelScreenState();
}

class _CancelScreenState extends State<CancelScreen> {
  List<Map<String, dynamic>> allTasks = [];
  List<Map<String, dynamic>> displayedTasks = [];

  int? userId;
  bool isLoading = true;

  // 🔍 Search
  String searchText = '';

  // 📄 Pagination
  int currentPage = 0;
  final int pageSize = 6;

  @override
  void initState() {
    super.initState();
    loadTasks();
    _loadSession();
  }

  Future<int?> _loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final int? id = prefs.getInt('userId');

    setState(() {
      userId = id; // update state for UI
    });

    return id;
  }
  Future<void> loadTasks() async {
    final int? sessionUserId = await _loadSession();

    if (sessionUserId != null) {
      final data = await DBHelper.getDraftsByUser(sessionUserId);

      final Map<int, List<Map<String, dynamic>>> grouped = {};

      for (var row in data) {
        final groupId = row['draft_group_id'];
        if (groupId == null) continue;

        grouped.putIfAbsent(groupId, () => []);
        grouped[groupId]!.add(row);
      }

      final List<Map<String, dynamic>> singleDraftList = [];

      grouped.forEach((groupId, stops) {
        singleDraftList.add({
          ...stops.first, // base data
          "stopsCount": stops.length,
          "allStops": stops,
        });
      });

      setState(() {
        allTasks = singleDraftList;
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

  void showCancelReasonPopup(Map<String, dynamic> task) {
    final TextEditingController reasonController = TextEditingController();
    String errorText = '';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text("Cancel Task"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: reasonController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: "Enter reason",
                      border: const OutlineInputBorder(),
                      errorText: errorText.isEmpty ? null : errorText,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Close"),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final reason = reasonController.text.trim();

                    if (reason.isEmpty) {
                      setStateDialog(() {
                        errorText = "Reason is required";
                      });
                      return;
                    }

                    try {
                      print("TASK: $task");

                      await DBHelper.insertReason(
                        taskId: task['draft_id'],
                        status: 'cancelled',
                        reason: reason,
                      );

                      await DBHelper.deleteDraft(task['draft_id']);

                      Navigator.pop(context);

                      await loadTasks(); // refresh list

                      ScaffoldMessenger.of(this.context).showSnackBar(
                        const SnackBar(content: Text("Task cancelled")),
                      );
                    } catch (e) {
                      print("ERROR: $e");

                      Navigator.pop(context);

                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(content: Text("Error: $e")),
                      );
                    }
                  },
                  child: const Text("Submit"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        automaticallyImplyLeading: true,
        elevation: 0,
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
                childAspectRatio: 0.8,
              ),
              itemCount: displayedTasks.length,
              itemBuilder: (context, index) {
                final task = displayedTasks[index];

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
                            onPressed: () => showCancelReasonPopup(task),
                            child: const Text("Cancel"),
                          ),
                        ),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                            ),
                            onPressed: () async {
                              try {
                                await DBHelper.submitDraft(task['draft_group_id']);

                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text("Draft submitted successfully")),
                                );

                                loadTasks(); // refresh
                              } catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text("Error: $e")),
                                );
                              }
                            },
                            child: const Text("Submit"),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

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