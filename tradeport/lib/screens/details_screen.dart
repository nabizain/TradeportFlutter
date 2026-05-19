import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tradeport/services/db_helper.dart';
import 'package:tradeport/services/fle_logger.dart';

import '../widgets/StopMapView.dart';

class TaskDetailScreen extends StatefulWidget {
  final int taskId;

  const TaskDetailScreen({super.key, required this.taskId});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  Map<String, dynamic>? task;
  List<Map<String, dynamic>> stops = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final t = await DBHelper.getTaskById(widget.taskId);

    List<Map<String, dynamic>> s = [];

    if (t != null) {
      s = await DBHelper.getStopsByTaskId(widget.taskId);
    } else {
      s = await DBHelper.getDraftStopsByGroupId(widget.taskId);
    }

    setState(() {
      task = t;
      stops = s;
      isLoading = false;
    });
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
          : SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // 🔹 TASK INFO
            Text(
              task?['Title'] ?? '',
              style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            Text("📄 ${task?['Description'] ?? ''}"),
            Text("🚗 Drivers Required: ${task?['DriversRequired'] ?? 0}"),

            if ((task?['DriverConstraints'] ?? '').toString().isNotEmpty)
              Text("⚠️ Constraints: ${task?['DriverConstraints']}"),

            /*const SizedBox(height: 20),

            // 🗺️ MAP PREVIEW (placeholder)
            Container(
              height: 180,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Center(
                child: Text("Map Preview (Pins here)"),
              ),
            ),*/

            const SizedBox(height: 20),

            const Text(
              "Stops",
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            ...stops.asMap().entries.map((entry) {
              int index = entry.key;
              final stop = entry.value;

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      /*FutureBuilder<Map<String, double>?>(
                        future: DBHelper.getLatLngFlexible(
                          stopId: stop['stop_id'],     // for submitted
                          draftId: stop['draft_id'],   // for drafts
                        ),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const SizedBox(
                              height: 150,
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }

                          final latLng = snapshot.data;

                          return StopMapView(
                            lat: latLng?['lat'],
                            lng: latLng?['lng'],
                          );
                        },
                      ),*/

                      StopMapView(
                        lat: stop['lat'],
                        lng: stop['lng'],
                      ),

                      const SizedBox(height: 10),

                      Text(
                        "Stop ${index + 1} - ${stop['stop_type'] ?? ''}",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),

                      Text("📍 ${stop['location'] ?? ''}"),
                      Text("👤 ${stop['contact_name'] ?? ''}"),
                      Text("📞 ${stop['contact_number'] ?? ''}"),
                      Text("🕒 ${stop['start_time'] ?? ''} - ${stop['end_time'] ?? ''}"),
                      Text("⏳ Deadline: ${stop['deadline'] ?? ''}"),
                      Text("📝 ${stop['instructions'] ?? ''}"),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}