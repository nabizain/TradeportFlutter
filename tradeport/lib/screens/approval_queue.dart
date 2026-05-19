import 'package:flutter/material.dart';
import 'package:tradeport/services/db_helper.dart';
import 'package:tradeport/widgets/_infoBox.dart';

import '../widgets/task_popup.dart';
import 'details_screen.dart';

class ApprovalQueueScreen extends StatefulWidget {
  const ApprovalQueueScreen({super.key});

  @override
  State<ApprovalQueueScreen> createState() => _ApprovalQueueScreenState();
}

class _ApprovalQueueScreenState extends State<ApprovalQueueScreen> {
  List<Map<String, dynamic>> queue = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadQueue();
  }

  void _openTaskDetail(BuildContext context, int taskId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TaskDetailScreen(taskId: taskId),
      ),
    );
  }

  Future<void> loadQueue() async {
    final data = await DBHelper.getApprovalQueue();

    setState(() {
      queue = data;
      isLoading = false;
    });
  }

  Color getStatusColor(String status) {
    switch (status) {
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  Future<void> showRejectDialog(int taskId) async {
    final controller = TextEditingController();

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Enter Rejection Reason"),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: "Enter reason...",
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              final reason = controller.text.trim();

              if (reason.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Reason is required")),
                );
                return;
              }

              // ✅ Update status
              await DBHelper.updateTaskStatus(taskId, 'rejected');

              // ✅ Save reason ONLY for rejected
              await DBHelper.insertReason(
                taskId: taskId,
                status: 'rejected',
                reason: reason,

              );

              Navigator.pop(context);

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Task rejected")),
              );

              loadQueue();
            },
            child: const Text("Submit"),
          ),
        ],
      ),
    );
  }
  Future<void> loadApprovalQueue() async {
    final db = await DBHelper.database;

    String orderBy = "";

    switch (selectedFilter) {
      case 'latest':
        orderBy = "t.TaskTypeID DESC";
        break;

      case 'due':
        orderBy = "deadline ASC";
        break;

      case 'next_hour':
        orderBy = "start_time ASC";
        break;

      case 'type':
        orderBy = "t.Title ASC";
        break;
    }

    final result = await db.rawQuery('''
    SELECT 
      t.TaskTypeID,
      t.Title,
      t.DriversRequired,
      t.status,
      MIN(s.start_time) as start_time,
      MAX(s.end_time) as end_time,
      MAX(s.deadline) as deadline,
      COUNT(s.stop_id) as stops_count,
      MAX(s.contact_name) as contact_name
    FROM TaskType t
    LEFT JOIN StopBuilder s 
      ON t.TaskTypeID = s.task_type_id
    GROUP BY t.TaskTypeID
    ORDER BY $orderBy
  ''');

    setState(() {
      queue = result;
      isLoading = false;
    });
  }
  String selectedFilter = 'latest'; // default

  Widget buildFilters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          filterButton("Latest", "latest"),
          filterButton("Due Soon", "due"),
          filterButton("Next 1 Hour", "next_hour"),
        ],
      ),
    );
  }

  Widget filterButton(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor:
          selectedFilter == value ? Colors.red : Colors.grey,

        ),
        onPressed: () {
          setState(() {
            selectedFilter = value;
          });
          loadApprovalQueue();// reload data
        },
        child: Text(title),
      ),
    );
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
          : Column(
        children: [
          // 🔹 FILTERS AT TOP
          buildFilters(),

          // 🔹 LIST BELOW
          Expanded(
            child: queue.isEmpty
                ? const Center(child: Text("No data"))
                : ListView.builder(
              padding: const EdgeInsets.all(10),
              itemCount: queue.length,
              itemBuilder: (context, index) {
                final item = queue[index];
                final status = (item['Status'] ?? 'pending').toString().toLowerCase();

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      /// 🔹 TOP ROW (Title + Status)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              item['Title'] ?? '',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: getStatusColor(status).withOpacity(0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              status.toUpperCase(),
                              style: TextStyle(
                                color: getStatusColor(status),
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          )
                        ],
                      ),

                      const SizedBox(height: 8),

                      /// 🔹 CONTACT
                      Text(
                        item['contact_name'] ?? '-',
                        style: const TextStyle(color: Colors.grey),
                      ),

                      const SizedBox(height: 12),

                      /// 🔹 INFO BOXES (like WhatsApp style)
                      Row(
                        children: [
                          InfoBox("Stops", "${item['stops_count']}", Icons.location_on),
                          const SizedBox(width: 8),
                          InfoBox("Drivers", "${item['DriversRequired']}", Icons.local_shipping),
                          const SizedBox(width: 8),
                          InfoBox("Start", "${item['start_time'] ?? '-'}", Icons.access_time),
                        ],
                      ),

                      const SizedBox(height: 10),

                      Row(
                        children: [
                          InfoBox("End", "${item['end_time'] ?? '-'}", Icons.schedule),
                          const SizedBox(width: 8),
                          InfoBox("Deadline", "${item['deadline'] ?? '-'}", Icons.hourglass_bottom),
                        ],
                      ),

                      const SizedBox(height: 14),

                    /*Align(
                      alignment: Alignment.centerRight,
                      child: PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert),
                        onSelected: (value) async {
                          switch (value) {

                            case 'approve':
                              await DBHelper.approveTaskFlow(item['TaskTypeID']);
                              await loadQueue();
                              break;

                            case 'reject':
                              showRejectDialog(item['TaskTypeID']);
                              break;

                            case 'edit':
                              final result = await showDialog(
                                context: context,
                                builder: (_) => TaskPopup(task: item),
                              );
                              if (result == true) loadApprovalQueue();
                              break;

                            case 'clarify':
                              await DBHelper.markAsClarify(item['TaskTypeID']);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("Marked for clarification")),
                              );
                              await loadQueue();
                              break;

                            case 'view':
                              _openTaskDetail(context, item['TaskTypeID']);
                              break;
                          }
                        },
                        itemBuilder: (context) => [

                          const PopupMenuItem(
                            value: 'approve',
                            child: Row(
                              children: [
                                Icon(Icons.check),
                                SizedBox(width: 10),
                                Text("Approve"),
                              ],
                            ),
                          ),

                          const PopupMenuItem(
                            value: 'reject',
                            child: Row(
                              children: [
                                Icon(Icons.close),
                                SizedBox(width: 10),
                                Text("Reject"),
                              ],
                            ),
                          ),

                          const PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit),
                                SizedBox(width: 10),
                                Text("Edit"),
                              ],
                            ),
                          ),

                          const PopupMenuItem(
                            value: 'clarify',
                            child: Row(
                              children: [
                                Icon(Icons.help_outline),
                                SizedBox(width: 10),
                                Text("Clarify"),
                              ],
                            ),
                          ),

                          const PopupMenuItem(
                            value: 'view',
                            child: Row(
                              children: [
                                Icon(Icons.visibility),
                                SizedBox(width: 10),
                                Text("View Details"),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),*/
                      Align(
                        alignment: Alignment.centerRight,
                        child: status == 'rejected'
                            ? const SizedBox() // 👈 hides the menu
                            : PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert),
                          onSelected: (value) async {
                            switch (value) {
                              case 'approve':
                                await DBHelper.approveTaskFlow(item['TaskTypeID']);
                                await loadQueue();
                                break;

                              case 'reject':
                                showRejectDialog(item['TaskTypeID']);
                                break;

                              case 'edit':
                                final result = await showDialog(
                                  context: context,
                                  builder: (_) => TaskPopup(task: item),
                                );
                                if (result == true) loadApprovalQueue();
                                break;

                              case 'clarify':
                                await DBHelper.markAsClarify(item['TaskTypeID']);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text("Marked for clarification")),
                                );
                                await loadQueue();
                                break;

                              case 'view':
                                _openTaskDetail(context, item['TaskTypeID']);
                                break;
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'approve',
                              child: Row(
                                children: [
                                  Icon(Icons.check),
                                  SizedBox(width: 10),
                                  Text("Approve"),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'reject',
                              child: Row(
                                children: [
                                  Icon(Icons.close),
                                  SizedBox(width: 10),
                                  Text("Reject"),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit),
                                  SizedBox(width: 10),
                                  Text("Edit"),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'clarify',
                              child: Row(
                                children: [
                                  Icon(Icons.help_outline),
                                  SizedBox(width: 10),
                                  Text("Clarify"),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'view',
                              child: Row(
                                children: [
                                  Icon(Icons.visibility),
                                  SizedBox(width: 10),
                                  Text("View Details"),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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