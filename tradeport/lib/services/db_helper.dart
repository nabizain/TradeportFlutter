import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:tradeport/services/fle_logger.dart';

class DBHelper {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await initDB();
    return _db!;
  }

  static Future<Database> initDB() async {
    Directory documentsDirectory = await getApplicationDocumentsDirectory();
    String path = join(documentsDirectory.path, "Tradeportdb.db");


    //await deleteDatabase(path);


    return await openDatabase(
      path,
      version: 2,
      onCreate: (db, version) async {
        // Create table only if it does not exist
        await db.execute('''
          CREATE TABLE IF NOT EXISTS User(
            UserID INTEGER PRIMARY KEY AUTOINCREMENT,
            Email TEXT UNIQUE,
            Password TEXT,
            UserRoleID INTEGER DEFAULT 1
          )
        ''');

        await db.execute('''
      CREATE TABLE IF NOT EXISTS TaskType(
        TaskTypeID INTEGER PRIMARY KEY AUTOINCREMENT,
        Title TEXT,
        TaskType TEXT,
        Description TEXT,
        DriversRequired INTEGER,
        CreatedBy INTEGER,
        Status TEXT DEFAULT 'pending',
        CreatedOn TEXT,
        approved_at TEXT,
        DeletedOn TEXT
      )
    ''');

        await db.execute('''
      CREATE TABLE IF NOT EXISTS StopBuilder(
        stop_id INTEGER PRIMARY KEY AUTOINCREMENT,
        stop_type TEXT,
        location TEXT,
        contact_name TEXT,
        contact_number TEXT,
        instructions TEXT,
        duration INTEGER,
        start_time TEXT,
        end_time TEXT,
        deadline TEXT,
        task_type_id INTEGER,
        CreatedBy INTEGER,
        CreatedOn TEXT,
        AllocatedUserID INTEGER,
        AllocatedOn TEXT
      )
    ''');

        await db.execute('''
CREATE TABLE IF NOT EXISTS Draft(
  draft_id INTEGER PRIMARY KEY AUTOINCREMENT, 
  stop_type TEXT,
  location TEXT,
  contact_name TEXT,
  contact_number TEXT,
  instructions TEXT,
  duration INTEGER,
  start_time TEXT,
  end_time TEXT,
  deadline TEXT,
  task_type_id INTEGER,
  CreatedBy INTEGER,
  CreatedOn TEXT,
  Title TEXT,
  TaskType TEXT,
  Description TEXT,
  DriversRequired INTEGER,
  Status TEXT DEFAULT 'draft',
  approved_at TEXT,
  DeletedOn TEXT,
  draft_group_id INTEGER,
  lat DOUBLE,
  lng DOUBLE
)
    ''');

        await db.execute('''
CREATE TABLE IF NOT EXISTS Reason (
  ReasonID INTEGER PRIMARY KEY AUTOINCREMENT,
  TaskTypeID INTEGER,
  Status TEXT,
  Reason TEXT,
  CreatedAt TEXT DEFAULT CURRENT_TIMESTAMP
)
''');

        await db.execute('''
CREATE TABLE IF NOT EXISTS Task (
  TaskID INTEGER PRIMARY KEY AUTOINCREMENT,
  TaskTypeID INTEGER,
  Title TEXT,
  DriversRequired INTEGER,
  status TEXT,
  created_at TEXT
);
''');


        await db.execute('''
          CREATE TABLE IF NOT EXISTS Locations(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT,
            address TEXT,
            lat REAL,
            lng REAL,
            stop_id INTEGER
          )
        ''');


        await db.execute('''
CREATE TABLE IF NOT EXISTS TaskStops (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  task_id INTEGER,
  location TEXT,
  start_time TEXT,
  end_time TEXT
);
''');

        await db.execute('''
CREATE TABLE AuditLog (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  action TEXT,
  TaskTypeID INTEGER,
  timestamp TEXT
);
''');

        await db.execute('''
      CREATE TABLE IF NOT EXISTS UserRole(
        UserRoleID INTEGER PRIMARY KEY AUTOINCREMENT,
        Description TEXT
      )
    ''');

        // Insert demo user if not exists
        final existing = await db.query(
          "User",
          where: "Email = ?",
          whereArgs: ["admin@test.com"],
        );

        if (existing.isEmpty) {
          await db.insert("User", {
            "Email": "admin@test.com",
            "Password": "123456",
            "UserRoleID": 3
          });
        }

        final existing2 = await db.query(
          "User",
          where: "Email = ?",
          whereArgs: ["zain@gmail.com"],
        );

        if (existing2.isEmpty) {
          await db.insert("User", {
            "Email": "zain@gmail.com",
            "Password": "123456",
            "UserRoleID": 1
          });
        }

        final existing3 = await db.query(
          "User",
          where: "Email = ?",
          whereArgs: ["approver@test.com"],
        );

        if (existing3.isEmpty) {
          await db.insert("User", {
            "Email": "approver@test.com",
            "Password": "123456",
            "UserRoleID": 2
          });
        }
      },
      /*onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
        ALTER TABLE TaskType ADD COLUMN Status TEXT DEFAULT 'Pending'
      ''');
        }
      },*/
    );

    // Open the writable database
    /*return await openDatabase(path, version: 1,
        onCreate: (db, version) async {
          // Optional: create new tables if needed
        });*/
  }

  /*static Future<List<Map<String, dynamic>>> getStopsByTaskId(int taskId) async {
    final db = await database;

    final result = await db.query(
      'StopBuilder',
      where: 'task_type_id = ?',
      whereArgs: [taskId],
      orderBy: 'stop_id ASC',
    );

    print("Fetched Stops for Task $taskId -> $result");

    return result;
  }*/

  static Future<List<Map<String, dynamic>>> getStopsByTaskId(int taskId) async {
    final db = await database;

    final result = await db.rawQuery('''
    SELECT 
      s.*,
      l.lat,
      l.lng,
      l.address
    FROM StopBuilder s
    LEFT JOIN Locations l ON s.stop_id = l.stop_id
    WHERE s.task_type_id = ?
    ORDER BY s.stop_id ASC
  ''', [taskId]);

    print("Fetched Stops with Locations for Task $taskId -> $result");

    return result;
  }

  static Future<void> insertLocation(Map<String, dynamic> data) async {
    final database = await DBHelper.database;
    await database.insert('Locations', data);
  }

  static Future<List<Map<String, dynamic>>> getLocations() async {
    final database = await DBHelper.database;
    return await database.query('Locations');
  }

  static Future<int> insertTask(Map<String, dynamic> data) async {
    try {
      final db = await DBHelper.database;

      final result = await db.insert('TaskType', data);

      await FileLogger.write("DB INSERT SUCCESS -> TaskType ID: $result");

      return result;
    } catch (e, stackTrace) {
      await FileLogger.write("DB INSERT ERROR -> ${e.toString()}");
      await FileLogger.write("STACK TRACE -> $stackTrace");

      return -1; // return failure
    }
  }

  static Future<int> insertStop(Map<String, dynamic> data) async {
    try {
      final db = await DBHelper.database;

      // 🔍 Log incoming data
      await FileLogger.write("INSERT STOP DATA -> ${data.toString()}");

      final result = await db.insert('StopBuilder', data);

      await FileLogger.write("INSERT STOP SUCCESS -> ID: $result");

      return result;
    } catch (e, stackTrace) {
      await FileLogger.write("INSERT STOP ERROR -> ${e.toString()}");
      await FileLogger.write("STACK TRACE -> $stackTrace");

      return -1;
    }
  }

  static Future<List<Map<String, dynamic>>> getTasksByUser(int userId) async {
    final db = await DBHelper.database;

    return await db.query(
      'TaskType',
      where: 'CreatedBy = ?',
      whereArgs: [userId],
      orderBy: 'TaskTypeID DESC',
    );
  }

  static Future<List<Map<String, dynamic>>> getDraftsByUser(int userId) async {
    final db = await DBHelper.database;

    return await db.query(
      'Draft',
      where: 'CreatedBy = ?',
      whereArgs: [userId],
    );
  }



  static Future<int> deleteTask(int taskId) async {
    final db = await DBHelper.database;

    return await db.delete(
      'TaskType',
      where: 'TaskTypeID = ?',
      whereArgs: [taskId],
    );
  }

  static Future<List<Map<String, dynamic>>> getTasksWithStops(int userId) async {
    final db = await database;

    return await db.rawQuery('''
    SELECT 
      t.TaskTypeID,
      t.Title,
      s.stop_id,
      s.stop_type,
      s.location,
      s.contact_name,
      s.contact_number,
      s.start_time,
      s.end_time
    FROM TaskType t
    LEFT JOIN StopBuilder s 
      ON t.TaskTypeID = s.task_type_id
    WHERE t.CreatedBy = ?
    ORDER BY t.TaskTypeID DESC
  ''', [userId]);
  }

  static Future<int> deleteDraft(int draftId) async {
    final db = await DBHelper.database;

    return await db.delete(
      'Draft',
      where: 'draft_id = ?',
      whereArgs: [draftId],
    );
  }

  static Future<int> deleteStop(int taskId) async {
    final db = await DBHelper.database;

    return await db.delete(
      'StopBuilder',
      where: 'task_type_id = ?',
      whereArgs: [taskId],
    );
  }

  /*static Future<List<Map<String, dynamic>>> getStopsByUser(int userId) async {
    final db = await DBHelper.database;

    return await db.query(
      'StopBuilder',
      where: 'CreatedBy = ?',
      whereArgs: [userId],
      orderBy: 'stop_id DESC',
    );
  }*/

  static Future<List<Map<String, dynamic>>> getStopsByUser(int userId) async {
    final db = await DBHelper.database;

    final result = await db.rawQuery('''
    SELECT 
      s.*, 
      t.Title 
    FROM StopBuilder s
    LEFT JOIN TaskType t 
      ON s.task_type_id = t.TaskTypeID
    WHERE s.CreatedBy = ?
    ORDER BY s.stop_id DESC
  ''', [userId]);
    await FileLogger.write("Created On -> ID: $result");
    return result;
  }


  static Future<List<Map<String, dynamic>>> getApprovalQueue() async {
    try {
      final db = await DBHelper.database;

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
      ORDER BY t.TaskTypeID DESC
    ''');

      await FileLogger.write("APPROVAL QUEUE FETCH SUCCESS");

      return result;
    } catch (e, s) {
      await FileLogger.write("APPROVAL QUEUE ERROR -> $e");
      await FileLogger.write("STACK -> $s");
      return [];
    }
  }

  static Future<void> updateTaskStatus(int taskId, String status) async {
    final db = await DBHelper.database;

    await FileLogger.write("UPDATE -> TaskID: $taskId | NewStatus: $status");

    int rows = await db.update(
      'TaskType',
      {'status': status},
      where: 'TaskTypeID = ?',
      whereArgs: [taskId],
    );

    await FileLogger.write("ROWS UPDATED: $rows");

    final check = await db.query(
      'TaskType',
      where: 'TaskTypeID = ?',
      whereArgs: [taskId],
    );

    await FileLogger.write("AFTER UPDATE: $check");
  }

  static Future<void> insertReason({
    required int taskId,
    required String status,
    required String reason,
  }) async {
    try
    {
      final db = await DBHelper.database;

      await db.insert('Reason', {
        'TaskTypeID': taskId,
        'Status': status,
        'Reason': reason,
      });
    }
    catch (e, s) {
      await FileLogger.write("INSERT REASON QUEUE ERROR -> $e");
      await FileLogger.write("STACK -> $s");
    }


  }

  static Future<Map<String, dynamic>?> getStopByTaskId(int taskId) async {
    final db = await database;

    final result = await db.query(
      'StopBuilder',
      where: 'task_type_id = ?',
      whereArgs: [taskId],
      limit: 1,
    );

    if (result.isNotEmpty) {
      return result.first;
    }

    return null;
  }

  static Future<void> approveTaskFlow(int taskTypeId) async {
    final db = await DBHelper.database;

    await db.transaction((txn) async {
      final task = await txn.query(
        'TaskType',
        where: '''
    TaskTypeID = ?
    AND (
      LOWER(Status) = ?
      OR LOWER(Status) = ?
    )
  ''',
        whereArgs: [
          taskTypeId,
          'pending',
          'allocated',
        ],
      );

      if (task.isEmpty) {
        throw Exception("Task not found");
      }

      final taskData = task.first;

      final currentStatus =
      (taskData['Status'] ?? '').toString().trim().toLowerCase();

      print("CURRENT STATUS: $currentStatus");

      if (currentStatus == 'approved') {
        throw Exception("Already approved");
      }

      if (currentStatus == 'rejected') {
        throw Exception("Already rejected");
      }

      final taskId = await txn.insert('Task', {
        'TaskTypeID': taskTypeId,
        'Title': taskData['Title'],
        'DriversRequired': taskData['DriversRequired'],
        'status': 'queued',
        'created_at': DateTime.now().toIso8601String(),
      });

      final stops = await txn.query(
        'StopBuilder',
        where: 'task_type_id = ?',
        whereArgs: [taskTypeId],
      );

      for (var stop in stops) {
        await txn.insert('TaskStops', {
          'task_id': taskId,
          'location': stop['location'],
          'start_time': stop['start_time'],
          'end_time': stop['end_time'],
        });
      }

      final updated = await txn.update(
        'TaskType',
        {
          'Status': 'approved',
          'approved_at': DateTime.now().toIso8601String(),
        },
        where: 'TaskTypeID = ?',
        whereArgs: [taskTypeId],
      );

      print("ROWS UPDATED: $updated");

      await txn.insert('AuditLog', {
        'action': 'APPROVED',
        'TaskTypeID': taskTypeId,
        'timestamp': DateTime.now().toIso8601String(),
      });
    });
  }

  static Future<void> insertDraftFromMap(Map<String, dynamic> data) async {
    final db = await DBHelper.database;

    await db.insert('Draft', {
      ...data,
      'Status': 'draft',
      'CreatedOn': DateTime.now().toIso8601String(),
    });
  }

  /*static Future<void> submitDraft(int draftId) async {
    final db = await DBHelper.database;

    await db.transaction((txn) async {
      // 1. Get Draft
      final draft = await txn.query(
        'Draft',
        where: 'draft_id = ?',
        whereArgs: [draftId],
      );

      if (draft.isEmpty) {
        throw Exception("Draft not found");
      }

      final d = draft.first;

      // 2. Insert into TaskType
      final newTaskId = await txn.insert('TaskType', {
        'Title': d['Title'],
        'TaskType': d['TaskType'],
        'Description': d['Description'],
        'DriversRequired': d['DriversRequired'],
        'CreatedBy': d['CreatedBy'],
        'CreatedOn': DateTime.now().toIso8601String(),
        'Status': 'pending',
      });

      // 3. Insert into StopBuilder
      await txn.insert('StopBuilder', {
        'stop_type': d['stop_type'],
        'location': d['location'],
        'contact_name': d['contact_name'],
        'contact_number': d['contact_number'],
        'instructions': d['instructions'],
        'duration': d['duration'],
        'start_time': d['start_time'],
        'end_time': d['end_time'],
        'deadline': d['deadline'],
        'task_type_id': newTaskId,
        'CreatedBy': d['CreatedBy'],
        'CreatedOn': DateTime.now().toIso8601String(),
      });

      // 4. Delete Draft
      await txn.delete(
        'Draft',
        where: 'draft_id = ?',
        whereArgs: [draftId],
      );
    });
  }*/
  static Future<List<Map<String, dynamic>>> getDraftStopsByGroupId(int groupId) async {
    final db = await database;

    return await db.query(
      'Draft',
      where: 'draft_group_id = ?',
      whereArgs: [groupId],
    );
  }

  static Future<void> submitDraft(int draftGroupId) async {
    final db = await DBHelper.database;

    await db.transaction((txn) async {
      final drafts = await txn.query(
        'Draft',
        where: 'draft_group_id = ?',
        whereArgs: [draftGroupId],
      );

      if (drafts.isEmpty) {
        throw Exception("Draft not found");
      }

      final d = drafts.first;

      final groupId = d['draft_group_id'];

      final allDraftStops = await txn.query(
        'Draft',
        where: 'draft_group_id = ?',
        whereArgs: [groupId],
      );

      final newTaskId = await txn.insert('TaskType', {
        'Title': d['Title'],
        'TaskType': d['TaskType'],
        'Description': d['Description'],
        'DriversRequired': d['DriversRequired'],
        'CreatedBy': d['CreatedBy'],
        'CreatedOn': DateTime.now().toIso8601String(),
        'Status': 'pending',
      });

      for (var stop in allDraftStops) {
        final stopId = await txn.insert('StopBuilder', {
          'stop_type': stop['stop_type'],
          'location': stop['location'],
          'contact_name': stop['contact_name'],
          'contact_number': stop['contact_number'],
          'instructions': stop['instructions'],
          'duration': stop['duration'],
          'start_time': stop['start_time'],
          'end_time': stop['end_time'],
          'deadline': stop['deadline'],
          'task_type_id': newTaskId,
          'CreatedBy': stop['CreatedBy'],
          'CreatedOn': DateTime.now().toIso8601String(),
        });

        await txn.insert('Locations', {
          'name': stop['location'],
          'address': stop['location'],
          'lat': stop['lat'],
          'lng': stop['lng'],
          'stop_id': stopId,
        });
      }


      await txn.delete(
        'Draft',
        where: 'draft_group_id = ?',
        whereArgs: [groupId],
      );
    });
  }

  static Future<void> markAsClarify(int taskId) async {
    final db = await DBHelper.database;

    final count = await db.update(
      'TaskType',
      {
        'Status': 'clarify',
      },
      where: 'TaskTypeID = ?',
      whereArgs: [taskId],
    );

    print("CLARIFY UPDATED ROWS: $count");
  }

  static Future<Map<String, dynamic>?> getTaskById(int taskId) async {
    final db = await database;

    final result = await db.query(
      "TaskType",
      where: "TaskTypeID = ?",
      whereArgs: [taskId],
    );

    return result.isNotEmpty ? result.first : null;
  }

  static Future<Map<String, double>?> getLatLngFlexible({
    int? stopId,
    int? draftId,
  }) async {
    final db = await DBHelper.database;

    if (stopId != null) {
      final loc = await db.query(
        'Locations',
        columns: ['lat', 'lng'],
        where: 'stop_id = ?',
        whereArgs: [stopId],
        limit: 1,
      );

      if (loc.isNotEmpty) {
        return {
          'lat': loc.first['lat'] as double,
          'lng': loc.first['lng'] as double,
        };
      }
    }

    // 2️⃣ Fallback → Draft table
    if (draftId != null) {
      final draft = await db.query(
        'Draft',
        columns: ['lat', 'lng'],
        where: 'draft_id = ?',
        whereArgs: [draftId],
        limit: 1,
      );

      if (draft.isNotEmpty) {
        return {
          'lat': draft.first['lat'] as double,
          'lng': draft.first['lng'] as double,
        };
      }
    }

    return null;
  }

  static Future<Map<String, double>?> getLatLngByStopId(int stopId) async {
    final db = await DBHelper.database;

    final result = await db.query(
      'Locations',
      columns: ['lat', 'lng'],
      where: 'stop_id = ?',
      whereArgs: [stopId],
      limit: 1,
    );

    if (result.isNotEmpty) {
      final row = result.first;
      return {
        'lat': row['lat'] as double,
        'lng': row['lng'] as double,
      };
    } else {
      return null; // Stop ID not found
    }
  }

  static Future<List<Map<String, dynamic>>> getDrafts(int userId) async {
    final db = await database;

    return await db.query(
      'Draft',
      where: 'CreatedBy = ?',
      whereArgs: [userId],
      orderBy: 'draft_group_id DESC',
    );
  }

  static Future<int> getTotalUsers() async {
    final db = await database;
    final result = await db.rawQuery("SELECT COUNT(*) as count FROM User");
    return Sqflite.firstIntValue(result) ?? 0;
  }

  static Future<int> getTaskCountByStatus(String status) async {
    final db = await database;
    final result = await db.rawQuery(
        "SELECT COUNT(*) as count FROM TaskType WHERE Status = ?",
        [status]);
    return Sqflite.firstIntValue(result) ?? 0;
  }

  static Future<List<Map<String, dynamic>>> getPendingTasksWithStops() async {
    final db = await database;

    return await db.rawQuery('''
    SELECT 
      t.TaskTypeID,
      t.Title,
      t.Description,
      t.DriversRequired,
      COUNT(s.stop_id) as stopCount
    FROM TaskType t
    LEFT JOIN StopBuilder s 
      ON t.TaskTypeID = s.task_type_id
    WHERE t.Status = 'Pending'
    GROUP BY t.TaskTypeID
    ORDER BY t.TaskTypeID DESC
  ''');
  }

  static Future<List<Map<String, dynamic>>> getUsers() async {
    final db = await database;

    return await db.query('User');
  }

  static Future<List<Map<String, dynamic>>> getStopsByTask(
      int taskId,
      ) async {
    final db = await database;

    return await db.query(
      'StopBuilder',
      where: 'task_type_id = ?',
      whereArgs: [taskId],
    );
  }

  static Future<void> allocateStopsToUser({
    required int userId,
    required int taskId,
    required List<int> stopIds,
  }) async {

    final db = await database;

    await FileLogger.write(
      "ALLOCATING -> taskId: $taskId userId: $userId",
    );

    // UPDATE TASK
    final taskResult = await db.update(
      'TaskType',
      {
        'CreatedBy': userId,
        'Status': 'allocated',
      },
      where: 'TaskTypeID = ?',
      whereArgs: [taskId],
    );

    await FileLogger.write(
      "TASK UPDATED ROWS -> $taskResult",
    );

    // DEBUG CHECK
    final stopsBefore = await db.rawQuery(
      '''
    SELECT stop_id, task_type_id, CreatedBy
    FROM StopBuilder
    WHERE task_type_id = ?
    ''',
      [taskId],
    );

    await FileLogger.write(
      "STOPS BEFORE UPDATE -> $stopsBefore",
    );

    // UPDATE ALL STOPS
    final stopResult = await db.update(
      'StopBuilder',
      {
        'CreatedBy': userId,
        'AllocatedUserID': userId,
        'AllocatedOn': DateTime.now().toIso8601String(),
      },
      where: 'task_type_id = ?',
      whereArgs: [taskId],
    );

    await FileLogger.write(
      "STOPS UPDATED ROWS -> $stopResult",
    );

    final stopsAfter = await db.rawQuery(
      '''
    SELECT stop_id, task_type_id, CreatedBy
    FROM StopBuilder
    WHERE task_type_id = ?
    ''',
      [taskId],
    );

    await FileLogger.write(
      "STOPS AFTER UPDATE -> $stopsAfter",
    );
  }


}