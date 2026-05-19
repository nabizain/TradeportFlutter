import 'package:flutter/material.dart';
import '../services/db_helper.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<Map<String, dynamic>> pendingTasks = [];
  int totalUsers = 0;
  int approved = 0;
  int rejected = 0;
  int pending = 0;

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadDashboard();
  }

  Future<void> loadDashboard() async {
    final users = await DBHelper.getTotalUsers();
    final approvedCount =
    await DBHelper.getTaskCountByStatus("approved");
    final rejectedCount =
    await DBHelper.getTaskCountByStatus("rejected");
    final pendingCount =
    await DBHelper.getTaskCountByStatus("Pending");
    final tasks = await DBHelper.getPendingTasksWithStops();

    setState(() {
      totalUsers = users;
      approved = approvedCount;
      rejected = rejectedCount;
      pending = pendingCount;
      pendingTasks = tasks;
      isLoading = false;
    });
  }

  Widget buildPendingTaskCard(Map<String, dynamic> task) {
    return
      Card(
        margin: const EdgeInsets.only(bottom: 12),
        color: Colors.red.withOpacity(0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              Row(
                children: const [
                  Icon(Icons.access_time, color: Colors.red),
                  SizedBox(width: 6),
                  Text(
                    "Open",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        const Icon(Icons.title, size: 18, color: Colors.black54),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            task['Title'] ?? '',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Row(
                      children: [
                        const Icon(Icons.people, size: 18, color: Colors.black54),
                        const SizedBox(width: 6),
                        Text("${task['DriversRequired'] ?? 0}"),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              Row(
                children: [
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.description, size: 18, color: Colors.black54),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            task['Description'] ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Expanded(child: SizedBox()),
                ],
              ),

              const SizedBox(height: 12),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.location_on, color: Colors.red, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      "Stops: ${task['stopCount'] ?? 0}",
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
  }

  Widget buildCard(String title, int count, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, size: 40, color: Colors.white),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14)),
              Text(
                count.toString(),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold),
              ),
            ],
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Dashboard"),
        automaticallyImplyLeading: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            children: [
              GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  buildCard("Users", totalUsers, Colors.red.shade200, Icons.people),
                  buildCard("Approved", approved, Colors.red.shade200, Icons.check),
                  buildCard("Rejected", rejected, Colors.red.shade200, Icons.close),
                  buildCard("Pending", pending, Colors.red.shade200, Icons.hourglass_bottom),
                ],
              ),

              const SizedBox(height: 20),

              ...pendingTasks.map((task) => buildPendingTaskCard(task)).toList(),
            ],
          ),
        ),
      ),
    );
  }
}