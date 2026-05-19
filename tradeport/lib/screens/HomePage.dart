import 'package:flutter/material.dart';
import 'package:tradeport/screens/Requests.dart';
import 'package:tradeport/screens/Stops.dart';
import 'package:tradeport/screens/cancel_screen.dart';
import 'package:tradeport/screens/reject_screen.dart';
import 'package:tradeport/screens/tasks_screen.dart';
import 'CreateUserScreen.dart';
import 'requester_screen.dart';
import 'approval_queue.dart'; // ✅ ADD THIS
import 'package:shared_preferences/shared_preferences.dart';
import 'dashboard_screen.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  int? userRoleID;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserRole();
  }

  Future<void> _loadUserRole() async {
    final prefs = await SharedPreferences.getInstance();

    final role = prefs.getInt('userRoleId');

    setState(() {
      userRoleID = role;

      // 👇 AUTO OPEN DASHBOARD FOR ADMIN/APPROVER
      if (role == 2 || role == 3) {
        _selectedIndex = 0;
      } else {
        _selectedIndex = 1;
      }

      isLoading = false;
    });
  }

  Widget _menuCard({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    bool selected = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? Colors.red.shade50 : Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 4,
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.red),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style:
                      const TextStyle(fontWeight: FontWeight.bold)),
                  Text(
                    subtitle,
                    style: const TextStyle(
                        fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  List<int> get allowedIndexes {
    if (userRoleID == 1) {
      return [1, 2, 3, 5, 6];
    } else if (userRoleID == 2 || userRoleID == 3) {
      return [0, 1, 2, 3, 4, 5];
    }
    return [1];
  }

  final List<String> _titles = [
    "Dashboard",
    "New Request",
    "Tasks",
    "Stops",
    "Approval Rules",
    "Reject Rules",
    "Cancel Rules"
  ];

  final List<IconData> _icons = [
    Icons.dashboard,
    Icons.assignment,
    Icons.add_chart,
    Icons.stop_circle,
    Icons.check_circle,
    Icons.cancel,
    Icons.remove_circle,
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Widget _buildBody() {
    switch (_selectedIndex) {
      case 0:
        return const DashboardScreen(); // 👈 ADD
      case 1:
        return const RequesterScreen();
      case 2:
        return const RequestsScreen();
      case 3:
        return const StopsScreen();
      case 4:
        return const TasksScreen();
      case 5:
        return const RejectedTasksScreen();
      case 6:
        return const CancelScreen();
      default:
        return _buildCenterText("Unknown");
    }
  }

  Widget _buildCenterText(String text) {
    return Center(
      child: Text(
        text,
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildNavItem(String label, IconData icon, int index) {
    bool isSelected = _selectedIndex == index;

    return Expanded(
      child: GestureDetector(
        onTap: () => _onItemTapped(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? Colors.red.shade200 : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            boxShadow: isSelected
                ? [
              BoxShadow(
                color: Colors.red.withOpacity(0.3),
                blurRadius: 6,
                offset: const Offset(0, 2),
              )
            ]
                : [],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 20,
                color: isSelected ? Colors.black : Colors.white,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Times New Roman',
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? Colors.black : Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      color: Colors.red,
      child: Row(
        children: allowedIndexes.map((realIndex) {
          return _buildNavItem(
            _titles[realIndex],
            _icons[realIndex],
            realIndex,
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      child: Column(
        children: [
          // 🔴 HEADER (Gradient + Logo + Title)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 50, 16, 20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFB71C1C), Color(0xFFE53935)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Image.asset(
                    'assets/logo.png',
                    height: 40,
                  ),
                ),
                const SizedBox(width: 12),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    "",
                    style: TextStyle(
                        fontWeight: FontWeight.bold, color: Colors.grey),
                  ),
                ),

                // Dashboard
                if (userRoleID == 3 || userRoleID == 2)
                _menuCard(
                  icon: Icons.dashboard,
                  title: "Dashboard",
                  subtitle: "Overview",
                  selected: _selectedIndex == 0,
                  onTap: () {
                    Navigator.pop(context);
                    setState(() => _selectedIndex = 0);
                  },
                ),

// New Request
                _menuCard(
                  icon: Icons.assignment,
                  title: "New Request",
                  subtitle: "Request Procurement",
                  selected: _selectedIndex == 1,
                  onTap: () {
                    Navigator.pop(context);
                    setState(() => _selectedIndex = 1);
                  },
                ),

// Tasks
                _menuCard(
                  icon: Icons.local_shipping,
                  title: "Tasks",
                  subtitle: "Active Tasks",
                  selected: _selectedIndex == 2,
                  onTap: () {
                    Navigator.pop(context);
                    setState(() => _selectedIndex = 2);
                  },
                ),

// Stops
                _menuCard(
                  icon: Icons.receipt_long,
                  title: "Stops",
                  subtitle: "Current Stops",
                  selected: _selectedIndex == 3,
                  onTap: () {
                    Navigator.pop(context);
                    setState(() => _selectedIndex = 3);
                  },
                ),

// Approvals
                if (userRoleID == 3 || userRoleID == 2)
                  _menuCard(
                    icon: Icons.inventory,
                    title: "Approvals",
                    subtitle: "Approved Task Requests",
                    selected: _selectedIndex == 4,
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => _selectedIndex = 4);
                    },
                  ),

// Reject Rules
                _menuCard(
                  icon: Icons.assignment_return,
                  title: "Reject Rules",
                  subtitle: "Rejected Task Requests",
                  selected: _selectedIndex == 5,
                  onTap: () {
                    Navigator.pop(context);
                    setState(() => _selectedIndex = 5);
                  },
                ),

// Cancel Rules
                _menuCard(
                  icon: Icons.cancel,
                  title: "Cancel Rules",
                  subtitle: "Cancel Requests",
                  selected: _selectedIndex == 6,
                  onTap: () {
                    Navigator.pop(context);
                    setState(() => _selectedIndex = 6);
                  },
                ),
                const SizedBox(height: 10),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    "Tools",
                    style: TextStyle(
                        fontWeight: FontWeight.bold, color: Colors.grey),
                  ),
                ),


                if (userRoleID == 3 || userRoleID == 2)
                  _menuCard(
                    icon: Icons.approval,
                    title: "Approval Queue",
                    subtitle: "Manage Approvals",
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                          const ApprovalQueueScreen(),
                        ),
                      );
                    },
                  ),

                if (userRoleID == 3 || userRoleID == 2)
                  _menuCard(
                    icon: Icons.person_add,
                    title: "Create User",
                    subtitle: "Add New Users",
                    onTap: () {
                      Navigator.pop(context);

                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CreateUserScreen(),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),

          const Padding(
            padding: EdgeInsets.all(10),
            child: Text(
              "Version 1.0.0",
              style: TextStyle(color: Colors.grey),
            ),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _titles[_selectedIndex],
          style: const TextStyle(
            fontFamily: 'Times New Roman',
            fontSize: 12,
            color: Colors.black,
          ),
        ),
        backgroundColor: Colors.red,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Container(
            color: Colors.red,
            child: Row(
              children: allowedIndexes.map((realIndex) {
                return _buildNavItem(
                  _titles[realIndex],
                  _icons[realIndex],
                  realIndex,
                );
              }).toList(),
            ),
          ),
        ),
      ),
      drawer: _buildDrawer(),
      body: _buildBody(),
      //bottomNavigationBar: _buildBottomBar(),
    );
  }
}