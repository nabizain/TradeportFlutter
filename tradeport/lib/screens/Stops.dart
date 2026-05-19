import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tradeport/screens/StopsDetailScreen.dart';
import 'package:tradeport/services/db_helper.dart';

import '../services/formatDate.dart';
import 'details_screen.dart';

class StopsScreen extends StatefulWidget {
  const StopsScreen({Key? key}) : super(key: key);

  @override
  State<StopsScreen> createState() => _StopsScreenState();
}

class _StopsScreenState extends State<StopsScreen> {
  Map<int, List<Map<String, dynamic>>> groupedDrafts  = {};
  Map<int, String> draftTitles = {};
  Map<int, String> draftDates = {};
  int? userId;
  bool isLoading = true;
  String searchText = '';

  @override
  void initState() {
    super.initState();
    loadStops();
  }

  // ================= LOAD =================
  Future<void> loadStops() async {
    final prefs = await SharedPreferences.getInstance();
    userId = prefs.getInt('userId');

    if (userId != null) {
      final data = await DBHelper.getStopsByUser(userId!);

      final Map<int, List<Map<String, dynamic>>> tempGrouped = {};
      final Map<int, String> tempTitles = {};

      for (var row in data) {
        final groupId = row['task_type_id'];

        if (groupId == null) continue;

        tempGrouped.putIfAbsent(groupId, () => []);
        tempGrouped[groupId]!.add(row);


        if (!tempTitles.containsKey(groupId)) {
          tempTitles[groupId] = row['Title'] ?? "Task";
        }


        if (!draftDates.containsKey(groupId)) {
          draftDates[groupId] = row['CreatedOn'] ?? '';
        }
      }

      setState(() {
        groupedDrafts = tempGrouped;
        draftTitles = tempTitles;
        this.draftDates = draftDates;
        isLoading = false;
      });
    }
  }

  // ================= DELETE =================
  Future<void> deleteStop(int id) async {
    await DBHelper.deleteStop(id);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Stop deleted")),
    );
    loadStops();
  }

  Map<int, List<Map<String, dynamic>>> get filteredGroupedDrafts {
    if (searchText.isEmpty) return groupedDrafts;

    final Map<int, List<Map<String, dynamic>>> filtered = {};

    groupedDrafts.forEach((groupId, stops) {
      final title = (draftTitles[groupId] ?? '').toLowerCase();

      if (title.contains(searchText.toLowerCase())) {
        filtered[groupId] = stops;
      }
    });

    return filtered;
  }

  // ================= FILTER =================
  /*List<Map<String, dynamic>> get filteredStops {
    return stops.where((stop) {
      final location = (stop['location'] ?? '').toLowerCase();
      final type = (stop['stop_type'] ?? '').toLowerCase();
      return location.contains(searchText.toLowerCase()) ||
          type.contains(searchText.toLowerCase());
    }).toList();
  }

  // ================= REORDER =================
  void onReorder(int oldIndex, int newIndex) {
    final filtered = filteredStops;

    setState(() {
      if (newIndex > oldIndex) newIndex--;
      final item = filtered.removeAt(oldIndex);
      filtered.insert(newIndex, item);

      // 🔥 Rebuild original list based on filtered order
      stops.removeWhere((s) => filtered.any((f) => f['stop_id'] == s['stop_id']));
      stops.addAll(filtered);
    });
  }*/

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    final filteredData = filteredGroupedDrafts;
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
          Padding(
            padding: const EdgeInsets.all(10),
            child: TextField(
              decoration: const InputDecoration(
                hintText: "Search by title",
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  searchText = value;
                });
              },
            ),
          ),
          Expanded(
            child: groupedDrafts.isEmpty
                ? const Center(child: Text("No stops found"))
                : ListView.builder(
              itemCount: filteredData.keys.length,
              itemBuilder: (context, index) {
                final groupId = filteredData.keys.elementAt(index);
                final stopsList = filteredData[groupId]!;

                return Card(
                  margin: const EdgeInsets.all(10),
                  child: ListTile(
                    title: Text(
                      draftTitles[groupId] ?? "Task",
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("${stopsList.length} stops"),
                        const SizedBox(height: 4),
                        Text(
                          "Created: ${formatDate(draftDates[groupId])}",
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TaskDetailScreen(
                            taskId: groupId,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
