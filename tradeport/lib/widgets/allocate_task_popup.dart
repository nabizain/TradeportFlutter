import 'package:flutter/material.dart';
import 'package:dropdown_search/dropdown_search.dart';

import '../services/db_helper.dart';

class AllocateTaskPopup extends StatefulWidget {
  final int taskId;

  const AllocateTaskPopup({
    super.key,
    required this.taskId,
  });

  @override
  State<AllocateTaskPopup> createState() =>
      _AllocateTaskPopupState();
}

class _AllocateTaskPopupState
    extends State<AllocateTaskPopup> {

  List<Map<String, dynamic>> users = [];
  List<Map<String, dynamic>> stops = [];

  Map<String, dynamic>? selectedUser;

  List<int> selectedStops = [];

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final usersData = await DBHelper.getUsers();

    final stopsData =
    await DBHelper.getStopsByTask(widget.taskId);

    setState(() {
      users = usersData;
      stops = stopsData;
      isLoading = false;
    });
  }

  Future<void> allocate() async {

    if (selectedUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Select user")),
      );
      return;
    }

    if (selectedStops.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Select stops")),
      );
      return;
    }

    await DBHelper.allocateStopsToUser(
      userId: selectedUser!['UserID'],
      taskId: widget.taskId,
      stopIds: selectedStops,
    );

    if (mounted) {

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Task allocated"),
        ),
      );

      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: Colors.red,
      appBar: AppBar(
        title: const Text("Allocate Task",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),),
      ),

      body: isLoading
          ? const Center(
        child: CircularProgressIndicator(),
      )

          : Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [

            // SEARCHABLE USER DROPDOWN
            DropdownSearch<Map<String, dynamic>>(

              items: users,

              itemAsString: (item) =>
              item['Email'] ?? '',

              selectedItem: selectedUser,

              popupProps: const PopupProps.menu(
                showSearchBox: true,
              ),

              dropdownDecoratorProps:
              const DropDownDecoratorProps(
                dropdownSearchDecoration:
                InputDecoration(
                  labelText: "Select User",
                  border: OutlineInputBorder(),
                ),
              ),

              onChanged: (value) {
                setState(() {
                  selectedUser = value;
                });
              },
            ),

            const SizedBox(height: 20),

            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Select Stops",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 10),

            Expanded(
              child: ListView.builder(
                itemCount: stops.length,
                itemBuilder: (context, index) {

                  final stop = stops[index];

                  return CheckboxListTile(

                    value: selectedStops
                        .contains(stop['stop_id']),

                    title: Text(
                      stop['location'] ?? '',
                    ),

                    subtitle: Text(
                      stop['stop_type'] ?? '',
                    ),

                    onChanged: (value) {

                      setState(() {

                        if (value == true) {
                          selectedStops
                              .add(stop['stop_id']);
                        }
                        else {
                          selectedStops
                              .remove(stop['stop_id']);
                        }

                      });
                    },
                  );
                },
              ),
            ),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                onPressed: allocate,
                child: const Text("Allocate"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}