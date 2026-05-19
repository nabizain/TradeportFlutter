import 'package:flutter/material.dart';
import 'package:tradeport/services/db_helper.dart';
import 'package:tradeport/services/fle_logger.dart';
import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await FileLogger.write("APP STARTED - FORCE CREATE");
  } catch (e) {
    print("Logger failed: $e");
  }
  DBHelper.database;
  runApp( MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Auth App',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: LoginScreen(),
    );
  }
}