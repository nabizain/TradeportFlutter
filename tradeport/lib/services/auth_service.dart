import 'package:shared_preferences/shared_preferences.dart';
import 'package:tradeport/services/fle_logger.dart';
import 'package:tradeport/services/db_helper.dart';

Future<Map<String, dynamic>?> login(String email, String password) async {
  try {
    final db = await DBHelper.database;

    await FileLogger.write("LOGIN ATTEMPT -> $email");

    /*final result = await db.query(
      'User',
      where: 'Email = ? AND Password = ?',
      whereArgs: [email, password],
    );*/

    final result = await db.query(
      'User',
      where: 'Email = ?',
      whereArgs: [email],
    );

    if (result.isNotEmpty) {
      final user = result.first;

      if (user['Password'] == password) {
        final user = result.first;

        final int userId = user['UserID'] as int;
        final String userEmail = user['Email'] as String;
        final int userRoleID = user['UserRoleID'] as int;

        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);
        await prefs.setInt('userId', userId);
        await prefs.setInt('userRoleId', userRoleID); // FIXED KEY
        await prefs.setString('email', userEmail);

        await FileLogger.write("LOGIN SUCCESS -> $userEmail (ID: $userId)");

        return {
          "UserID": userId,
          "Email": userEmail,
          "UserRoleID": userRoleID,
        };
      } else {
        await FileLogger.write("LOGIN FAILED -> Invalid credentials");
        return null;
      }
    }
  } catch (e) {
    await FileLogger.write("EXCEPTION -> $e");
    return null;
  }
}