import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tradeport/services/db_helper.dart';
import 'package:tradeport/services/fle_logger.dart';

import '../services/autocomplete_service.dart';

class RequesterScreen extends StatefulWidget {
  const RequesterScreen({super.key});

  @override
  State<RequesterScreen> createState() => _RequesterScreenState();
}

class _RequesterScreenState extends State<RequesterScreen> {

  List<dynamic> predictions = [];
  double? selectedLat;
  double? selectedLng;
  String? name;
  bool isLoadingPlaces = false;

  Future<void> searchPlaces(String input) async {
    if (input.isEmpty) {
      setState(() => predictions = []);
      return;
    }

    setState(() => isLoadingPlaces = true);

    final results = await PlacesService.autocomplete(input);

    setState(() {
      predictions = results;
      isLoadingPlaces = false;
    });
  }

  int? newTaskId;
  int? userId;
  List<StopModel> stopsList = [];
  final draftGroupId = DateTime.now().millisecondsSinceEpoch;

  void showReviewDialog() {
    int stops = stopsList.length;

    String deadlineText =
    deadline == null ? "Not set" : deadline!.format(context);

    String tightestDeadline = deadlineText;

    int driversRequired = int.tryParse(driversController.text) ?? 0;

    /*final draftData = {
      "stop_type": selectedStopType,
      "location": locationController.text,
      "contact_name": contactNameController.text,
      "contact_number": contactNumberController.text,
      "instructions": instructionsController.text,
      "duration": int.tryParse(durationController.text),
      "start_time": formatTimeOfDay(startTime),
      "end_time": formatTimeOfDay(endTime),
      "deadline": formatTimeOfDay(deadline),
      "CreatedBy": userId,

      // Task fields
      "Title": titleController.text,
      "TaskType": selectedTaskType,
      "Description": descriptionController.text,
      "DriversRequired": int.tryParse(driversController.text),
    };*/


    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Review & Submit"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Stops: $stops"),
            /*Text("Deadline: $deadlineText"),
            Text("Tightest Deadline: $tightestDeadline"),*/
            Text("Drivers Required: $driversRequired"),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(context);

              final draftGroupId = DateTime.now().millisecondsSinceEpoch;

              if (stopsList.isNotEmpty) {
                for (var stop in stopsList) {
                  final draftData = {
                    "stop_type": stop.stopType,
                    "location": stop.location,
                    "contact_name": stop.contactName,
                    "contact_number": stop.contactNumber,
                    "instructions": stop.instructions,
                    "duration": stop.duration,
                    "start_time": stop.startTime,
                    "end_time": stop.endTime,
                    "deadline": stop.deadline,
                    "CreatedBy": userId,
                    "lat": stop.lat,
                    "lng": stop.lng,
                    "draft_group_id": draftGroupId,

                    // Task fields (same for all)
                    "Title": titleController.text,
                    "TaskType": selectedTaskType,
                    "Description": descriptionController.text,
                    "DriversRequired": int.tryParse(driversController.text),
                  };

                  await DBHelper.insertDraftFromMap(draftData);
                }
              } else {
                final draftData = {
                  "stop_type": selectedStopType,
                  "location": locationController.text,
                  "contact_name": contactNameController.text,
                  "contact_number": contactNumberController.text,
                  "instructions": instructionsController.text,
                  "duration": int.tryParse(durationController.text),
                  "start_time": formatTimeOfDay(startTime),
                  "end_time": formatTimeOfDay(endTime),
                  "deadline": formatTimeOfDay(deadline),
                  "CreatedBy": userId,
                  "draft_group_id": draftGroupId,
                  "lat": selectedLat,
                  "lng": selectedLng,

                  "Title": titleController.text,
                  "TaskType": selectedTaskType,
                  "Description": descriptionController.text,
                  "DriversRequired": int.tryParse(driversController.text),
                };

                await DBHelper.insertDraftFromMap(draftData);
              }

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Saved as Draft ✅")),
              );
            },
            child: const Text("Save Draft"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              submitRequest();
            },
            child: const Text("OK / Submit"),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _loadSession(); // call async method
  }

  // Async method to load session
// Async method to load session and return userId
  Future<int?> _loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final int? id = prefs.getInt('userId');

    setState(() {
      userId = id; // update state for UI
    });

    await FileLogger.write("SESSION USER ID -> $userId");

    return id;
  }

  // ================= STEP 1 =================
  final TextEditingController titleController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController driversController = TextEditingController();

  String? selectedTaskType;

  final List<String> taskTypes = [
    "Delivery",
    "Pickup",
    "Transport",
    "Moving",
    "Logistics",
  ];

  // ================= STEP 2 =================
  final TextEditingController locationController = TextEditingController();
  final TextEditingController contactNameController = TextEditingController();
  final TextEditingController contactNumberController = TextEditingController();
  final TextEditingController instructionsController = TextEditingController();
  final TextEditingController durationController = TextEditingController();

  String? selectedStopType;
  final List<String> stopTypes = ["Pickup", "Dropoff"];

  TimeOfDay? startTime;
  TimeOfDay? endTime;
  TimeOfDay? deadline;



  // ================= GENERAL =================
  int currentStep = 0;
  bool isLoading = false;

  final String baseUrl = "https://tradeport.onrender.com";

  // ================= DATE PICKER =================
  /*Future<void> pickDate(Function(DateTime) onSelected) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2023),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      onSelected(picked);
    }
  }*/

  Future<void> pickTime(Function(TimeOfDay) onPicked) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (picked != null) {
      onPicked(picked);
    }
  }

  String formatTimeOfDay(TimeOfDay? time) {
    if (time == null) return '';
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return "$hour:$minute"; // 14:30 format
  }

  int toMinutes(TimeOfDay time) {
    return time.hour * 60 + time.minute;
  }

  // ================= SUBMIT =================
  Future<void> submitRequest() async {
    final int? sessionUserId = await _loadSession();
    final String title = titleController.text.trim();
    final String description = descriptionController.text.trim();
    final int driversRequired = int.tryParse(driversController.text) ?? 0;

    /*if (title.isEmpty ||
        description.isEmpty ||
        selectedTaskType == null ||
        driversRequired <= 0 ||
        selectedStopType == null ||
        locationController.text.isEmpty) {

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Fill all required fields")),
      );
      return;
    }*/



    setState(() => isLoading = true);
    final data = {
      // STEP 1
      "Title": title,
      "TaskType": selectedTaskType,
      "Description": description,
      "DriversRequired": driversRequired,
      "CreatedBy": sessionUserId,
      "Status": "Pending"
    };

      /*final response = await http.post(
        Uri.parse("$baseUrl/InsertTaskRequest"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(data),
      );*/

    newTaskId = await DBHelper.insertTask(data);

    final data2 ={
      // STEP 2
      "stop_type": selectedStopType,
      "location": locationController.text,
      "contact_name": contactNameController.text,
      "contact_number": contactNumberController.text,
      "instructions": instructionsController.text,
      "duration": int.tryParse(durationController.text),
      "start_time": formatTimeOfDay(startTime),
      "end_time": formatTimeOfDay(endTime),
      "deadline": formatTimeOfDay(deadline),
      "task_type_id": newTaskId,
      "CreatedBy": sessionUserId
    };

    if (stopsList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Add at least one stop")),
      );
      return;
    }

    for (var stop in stopsList) {
      // 1️⃣ INSERT STOP FIRST
      final stopId = await DBHelper.insertStop(
        stop.toMap(newTaskId!, sessionUserId),
      );

      // 2️⃣ THEN INSERT LOCATION LINKED TO stop_id
      final locationData = {
        'name': name, // or stop.location if needed
        'address': locationController.text,
        'lat': stop.lat,
        'lng': stop.lng,
        'stop_id': stopId,
      };

      await DBHelper.insertLocation(locationData);
    }


    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Submitted successfully ✅")),
    );

    resetForm();


    setState(() => isLoading = false);
  }

  void selectPlace(String placeId) async {
    final details = await PlacesService.getPlaceDetails(placeId);

    print("PLACE DETAILS -> $details");
    final location = details['location'];

    setState(() {
      selectedLat = location['latitude'];
      selectedLng = location['longitude'];
      locationController.text = details['formattedAddress'];
      name = details['displayName']?['text'];
      predictions = []; // hide dropdown
    });

    /*final data = {
      'name': details['name'],
      'address': details['formattedAddress'],
      'lat': selectedLat,
      'lng': selectedLng,
      'TaskTypeID': newTaskId,
    };

    await DBHelper.insertLocation(data);*/

    /*ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Location saved")),
    );*/

    setState(() {
      predictions = [];
    });
  }

  void resetForm() {
    titleController.clear();
    descriptionController.clear();
    driversController.clear();
    locationController.clear();
    contactNameController.clear();
    contactNumberController.clear();
    instructionsController.clear();
    durationController.clear();

    setState(() {
      selectedTaskType = null;
      selectedStopType = null;
      startTime = null;
      endTime = null;
      deadline = null;
      currentStep = 0;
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
      body: Stepper(
        currentStep: currentStep,
        onStepContinue: () {
          if (currentStep < 1) {
            setState(() => currentStep++);
          } else {
            showReviewDialog();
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
                child: Text(currentStep == 1 ? "Submit" : "Next"),
              ),
              const SizedBox(width: 10),
              if (currentStep == 1)
                ElevatedButton(
                  onPressed: () {
                    final stop = StopModel(
                      stopType: selectedStopType,
                      location: locationController.text,
                      lat: selectedLat,
                      lng: selectedLng,
                      contactName: contactNameController.text,
                      contactNumber: contactNumberController.text,
                      instructions: instructionsController.text,
                      duration: int.tryParse(durationController.text),
                      startTime: formatTimeOfDay(startTime),
                      endTime: formatTimeOfDay(endTime),
                      deadline: formatTimeOfDay(deadline),
                    );

                    setState(() {
                      stopsList.add(stop);
                    });


                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text("Stop added ✅ ($selectedLat, $selectedLng)"),
                      ),
                    );
                    // Clear fields
                    locationController.clear();
                    contactNameController.clear();
                    contactNumberController.clear();
                    instructionsController.clear();
                    durationController.clear();
                    startTime = null;
                    endTime = null;
                    deadline = null;
                    selectedLat = null;
                    selectedLng = null;
                    name = null;


                  },
                  child: const Text("Add Stop"),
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

          // ================= STEP 1 =================
          Step(
            title: const Text("Basic Info"),
            isActive: currentStep >= 0,
            content: Column(
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: "Title"),
                ),
                const SizedBox(height: 10),

                DropdownButtonFormField<String>(
                  value: selectedTaskType,
                  items: taskTypes.map((e) => DropdownMenuItem(
                    value: e,
                    child: Text(e),
                  )).toList(),
                  onChanged: (val) => setState(() => selectedTaskType = val),
                  decoration: const InputDecoration(labelText: "Task Type"),
                ),

                const SizedBox(height: 10),

                TextField(
                  controller: descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: "Description"),
                ),

                const SizedBox(height: 10),

                TextField(
                  controller: driversController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: "Drivers Required"),
                ),
              ],
            ),
          ),

          // ================= STEP 2 =================
          Step(
            title: const Text("Task Details"),
            isActive: currentStep >= 1,
            content: Column(
              children: [

                DropdownButtonFormField<String>(
                  value: selectedStopType,
                  items: stopTypes.map((e) => DropdownMenuItem(
                    value: e,
                    child: Text(e),
                  )).toList(),
                  onChanged: (val) => setState(() => selectedStopType = val),
                  decoration: const InputDecoration(labelText: "Stop Type"),
                ),

                const SizedBox(height: 10),

               /* TextField(
                  controller: locationController,
                  decoration: const InputDecoration(labelText: "Location"),
                ),*/

                Column(
                  children: [
                    TextField(
                      controller: locationController,
                      decoration: const InputDecoration(
                        labelText: "Location",
                        suffixIcon: Icon(Icons.search),
                      ),
                      onChanged: searchPlaces,
                    ),

                    if (isLoadingPlaces)
                      const Padding(
                        padding: EdgeInsets.all(8),
                        child: CircularProgressIndicator(),
                      ),

                    if (predictions.isNotEmpty)
                      Container(
                        constraints: const BoxConstraints(maxHeight: 200),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          color: Colors.white,
                        ),
                        child: ListView.builder(
                          itemCount: predictions.length,
                          itemBuilder: (context, index) {
                            final item = predictions[index];

                            return ListTile(
                              leading: const Icon(Icons.location_on),
                              title: Text(item['placePrediction']['text']['text']),
                              onTap: () {
                                final placeId = item['placePrediction']['placeId'];
                                selectPlace(placeId);
                              },
                            );
                          },
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 10),

                TextField(
                  controller: contactNameController,
                  decoration: const InputDecoration(labelText: "Contact Name"),
                ),

                const SizedBox(height: 10),

                TextField(
                  controller: contactNumberController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: "Contact Number"),
                ),

                const SizedBox(height: 10),

                TextField(
                  controller: instructionsController,
                  decoration: const InputDecoration(labelText: "Instructions"),
                ),

                const SizedBox(height: 10),

                TextField(
                  controller: durationController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: "Duration (minutes)"),
                ),

                const SizedBox(height: 10),

                ElevatedButton(
                  onPressed: () => pickTime((t) => setState(() => startTime = t)),
                  child: Text(startTime == null
                      ? "Select Start Time"
                      : startTime!.format(context)),
                ),

                ElevatedButton(
                onPressed: () => pickTime((t) {
                  if (startTime != null && toMinutes(t) < toMinutes(startTime!))
                  {
                    ScaffoldMessenger.of(context).showSnackBar( const SnackBar(content: Text("End time must be after start time")), );
                    return;
                  }
                  setState(() => endTime = t); }),
                  child: Text(endTime == null
                      ? "Select End Time"
                      : endTime!.format(context)),
                ),

                ElevatedButton(
                  onPressed: () => pickTime((t) {
                    if (startTime != null && toMinutes(t) < toMinutes(startTime!)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Deadline must be after Start time")),
                      );
                      return;
                    }

                    if (endTime != null && toMinutes(t) < toMinutes(endTime!)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Deadline must be after End time")),
                      );
                      return;
                    }

                    setState(() => deadline = t);
                  }),
                  child: Text(deadline == null
                      ? "Select Deadline"
                      : deadline!.format(context)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class StopModel {
  String? stopType;
  String location;
  double? lat;
  double? lng;
  String contactName;
  String contactNumber;
  String instructions;
  int? duration;
  String? startTime;
  String? endTime;
  String? deadline;

  StopModel({
    this.stopType,
    required this.location,
    required this.contactName,
    required this.contactNumber,
    required this.instructions,
    this.lat,
    this.lng,
    this.duration,
    this.startTime,
    this.endTime,
    this.deadline,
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
      "CreatedOn": DateTime.now().toIso8601String(),
    };
  }
}