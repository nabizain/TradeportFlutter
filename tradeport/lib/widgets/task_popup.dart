import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tradeport/services/db_helper.dart';
import 'package:tradeport/services/fle_logger.dart';

class TaskPopup extends StatefulWidget {
  final Map<String, dynamic>? task; // 🔥 null = create, not null = edit

  const TaskPopup({super.key, this.task});

  @override
  State<TaskPopup> createState() => _TaskPopupState();
}

class _TaskPopupState extends State<TaskPopup> {
  int? userId;
  List<StopModel> stopsList = [];
  // ================= CONTROLLERS =================
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final driversController = TextEditingController();

  final locationController = TextEditingController();
  final contactNameController = TextEditingController();
  final contactNumberController = TextEditingController();
  final instructionsController = TextEditingController();
  final durationController = TextEditingController();

  String? selectedTaskType;
  String? selectedStopType;

  TimeOfDay? startTime;
  TimeOfDay? endTime;
  TimeOfDay? deadline;

  int currentStep = 0;
  bool isLoading = false;

  final taskTypes = ["Delivery", "Pickup", "Transport", "Moving", "Logistics"];
  final stopTypes = ["Pickup", "Dropoff"];

  // ================= INIT =================
  @override
  void initState() {
    super.initState();
    _loadSession();
    _prefillData();
  }

  Future<void> _loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    userId = prefs.getInt('userId');
    await FileLogger.write("SESSION USER ID -> $userId");
  }

  TimeOfDay? parseTime(String? time) {
    if (time == null || time.isEmpty) return null;

    final parts = time.split(":");
    if (parts.length != 2) return null;

    return TimeOfDay(
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    );
  }

  Future<void> _prefillData() async {
    if (widget.task == null) return;

    final t = widget.task!;


    titleController.text = t['Title'] ?? '';
    descriptionController.text = t['Description'] ?? 'Bulk Load';
    driversController.text = (t['DriversRequired'] ?? '').toString();
    selectedTaskType = t['TaskType'];

    selectedTaskType = taskTypes.firstWhere(
          (e) => e.toLowerCase() == (t['TaskType'] ?? '').toLowerCase(),
      orElse: () => taskTypes[0], // fallback
    );

    final stops = await DBHelper.getStopsByTaskId(t['TaskTypeID']);

    stopsList = stops.map((s) => StopModel(
      stopType: s['stop_type'],
      location: s['location'] ?? '',
      contactName: s['contact_name'] ?? '',
      contactNumber: s['contact_number'] ?? '',
      instructions: s['instructions'] ?? '',
      duration: s['duration'],
      startTime: s['start_time'],
      endTime: s['end_time'],
      deadline: s['deadline'],
      stopId: s['stop_id'],
    )).toList();

    setState(() {});
  }

  // ================= TIME =================
  Future<void> pickTime(Function(TimeOfDay) onPicked) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) onPicked(picked);
  }

  String formatTime(TimeOfDay? t) {
    if (t == null) return '';
    return "${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}";
  }

  int toMinutes(TimeOfDay t) => t.hour * 60 + t.minute;



  // ================= SAVE =================
  Future<void> saveTask() async {
    final title = titleController.text.trim();
    final drivers = int.tryParse(driversController.text) ?? 0;

    if (title.isEmpty || selectedTaskType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Fill required fields")),
      );
      return;
    }

    setState(() => isLoading = true);

    final db = await DBHelper.database;

    final data = {
      "Title": title,
      "TaskType": selectedTaskType,
      "Description": descriptionController.text,
      "DriversRequired": drivers,
      "Status": "pending",
    };

    int taskId;

    if (widget.task == null) {
      taskId = await DBHelper.insertTask(data);
    } else {
      taskId = widget.task!['TaskTypeID'];

      await db.update(
        "TaskType",
        data,
        where: "TaskTypeID = ?",
        whereArgs: [taskId],
      );


     /* await db.delete(
        "StopBuilder",
        where: "task_type_id = ?",
        whereArgs: [taskId],
      );*/
    }

    for (var stop in stopsList) {
      if (stop.stopId != null) {
        await db.update(
          "StopBuilder",
          stop.toMap(taskId, userId),
          where: "stop_id = ?",
          whereArgs: [stop.stopId],
        );
      } else {
        await DBHelper.insertStop(
          stop.toMap(taskId, userId),
        );
      }
    }

    setState(() => isLoading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Saved successfully ✅")),
    );

    Navigator.pop(context, true);
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.85,
        child: Column(
          children: [
            // 🔹 HEADER
            Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.task == null ? "Create Task" : "Edit Task",
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  )
                ],
              ),
            ),

            const Divider(),

            // 🔥 FORM
            Expanded(
              child: Stepper(
                currentStep: currentStep,
                onStepContinue: () {
                  if (currentStep < 1) {
                    setState(() => currentStep++);
                  } else {
                    saveTask();
                  }
                },
                onStepCancel: () {
                  if (currentStep > 0) {
                    setState(() => currentStep--);
                  }
                },
                controlsBuilder: (context, details) {
                  return Row(
                    children: [
                      ElevatedButton(
                        onPressed: isLoading ? null : details.onStepContinue,
                        child: Text(currentStep == 1 ? "Save" : "Next"),
                      ),
                      const SizedBox(width: 10),
                      if (currentStep > 0)
                        TextButton(
                          onPressed: details.onStepCancel,
                          child: const Text("Back"),
                        ),
                    ],
                  );
                },
                steps: [
                  Step(
                    title: const Text("Basic Info"),
                    content: Column(
                      children: [
                        TextField(
                          controller: titleController,
                          decoration:
                          const InputDecoration(labelText: "Title"),
                        ),
                        DropdownButtonFormField(
                          value: selectedTaskType,
                          items: taskTypes
                              .map((e) =>
                              DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (v) =>
                              setState(() => selectedTaskType = v),
                          decoration:
                          const InputDecoration(labelText: "Task Type"),
                        ),
                        TextField(
                          controller: descriptionController,
                          decoration: const InputDecoration(
                              labelText: "Description"),
                        ),
                        TextField(
                          controller: driversController,
                          decoration: const InputDecoration(
                              labelText: "Drivers Required"),
                        ),
                      ],
                    ),
                  ),
                  Step(
                    title: const Text("Details"),
                    content:
                    Column(
                      children: [

                        ...stopsList.asMap().entries.map((entry) {
                          int index = entry.key;
                          StopModel stop = entry.value;

                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 8),
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                children: [

                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text("Stop ${index + 1}",
                                          style: const TextStyle(fontWeight: FontWeight.bold)),
                                      IconButton(
                                        icon: const Icon(Icons.delete, color: Colors.red),
                                        onPressed: () {
                                          setState(() {
                                            stopsList.removeAt(index);
                                          });
                                        },
                                      )
                                    ],
                                  ),
                                  DropdownButtonFormField<String>(
                                    value: stop.stopType,
                                    items: stopTypes.map((e) =>
                                        DropdownMenuItem(value: e, child: Text(e))).toList(),
                                    onChanged: (val) => setState(() => stop.stopType = val),
                                    decoration: const InputDecoration(labelText: "Stop Type"),
                                  ),

                                  TextFormField(
                                    initialValue: stop.location,
                                    decoration: const InputDecoration(labelText: "Location"),
                                    onChanged: (val) => stop.location = val,
                                  ),

                                  TextFormField(
                                    initialValue: stop.contactName,
                                    decoration: const InputDecoration(labelText: "Contact Name"),
                                    onChanged: (val) => stop.contactName = val,
                                  ),

                                  TextFormField(
                                    initialValue: stop.contactNumber,
                                    decoration: const InputDecoration(labelText: "Contact Number"),
                                    onChanged: (val) => stop.contactNumber = val,
                                  ),

                                  TextFormField(
                                    initialValue: stop.instructions,
                                    decoration: const InputDecoration(labelText: "Instructions"),
                                    onChanged: (val) => stop.instructions = val,
                                  ),

                                  TextFormField(
                                    initialValue: (stop.duration ?? '').toString(),
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(labelText: "Duration"),
                                    onChanged: (val) =>
                                    stop.duration = int.tryParse(val),
                                  ),

                                  Row(
                                    children: [
                                      ElevatedButton(
                                        onPressed: () => pickTime((t) {
                                          setState(() {
                                            stop.startTime = formatTime(t);
                                          });
                                        }),
                                        child: Text(stop.startTime ?? "Start"),
                                      ),
                                      ElevatedButton(
                                        onPressed: () => pickTime((t) {
                                          setState(() {
                                            stop.endTime = formatTime(t);
                                          });
                                        }),
                                        child: Text(stop.endTime ?? "End"),
                                      ),
                                      ElevatedButton(
                                        onPressed: () => pickTime((t) {
                                          setState(() {
                                            stop.deadline = formatTime(t);
                                          });
                                        }),
                                        child: Text(stop.deadline ?? "Deadline"),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),

                        const SizedBox(height: 10),
                      ],
                    )
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StopModel {
  int? stopId;
  String? stopType;
  String location;
  String contactName;
  String contactNumber;
  String instructions;
  int? duration;
  String? startTime;
  String? endTime;
  String? deadline;
  double? lat;
  double? lng;

  StopModel({
    this.stopId,
    this.stopType,
    required this.location,
    required this.contactName,
    required this.contactNumber,
    required this.instructions,
    this.duration,
    this.startTime,
    this.endTime,
    this.deadline,
    this.lat,
    this.lng,
  });

  Map<String, dynamic> toMap(int taskId, int? userId) {
    return {
      "stop_type": stopType,
      "location": location,
      "contact_name": contactName,
      "contact_number": contactNumber,
      "instructions": instructions,
      "duration": duration,
      "start_time": startTime,
      "end_time": endTime,
      "deadline": deadline,
      "task_type_id": taskId,
      "CreatedBy": userId,
      "lat": lat,
      "lng": lng,
    };
  }
}