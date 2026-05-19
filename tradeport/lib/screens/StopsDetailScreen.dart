import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tradeport/services/db_helper.dart';

class StopsDetailScreen extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> stops;

  const StopsDetailScreen({
    super.key,
    required this.title,
    required this.stops,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        automaticallyImplyLeading: true, // keeps drawer/menu button
        elevation: 0, // optional: flatter look
      ),
      body: ListView.builder(
        itemCount: stops.length,
        itemBuilder: (context, index) {
          final stop = stops[index];

          return Card(
            margin: const EdgeInsets.all(10),
            child: ListTile(
              title: Text(stop['stop_type'] ?? ''),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("📍 ${stop['location']}"),
                  Text("👤 ${stop['contact_name']}"),
                  Text("📞 ${stop['contact_number']}"),
                  Text("🕒 ${stop['start_time']} - ${stop['end_time']}"),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}