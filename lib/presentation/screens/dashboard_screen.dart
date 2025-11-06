import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'expense_screen.dart';
import 'loan_screen.dart';
import 'report_screen.dart';

class DashboardScreen extends StatefulWidget {
  final User user;
  const DashboardScreen({super.key, required this.user});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _index = 0;

  final screens = [
    const ExpensesScreen(),
    const LoansScreen(),
    const ReportScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: screens[_index],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.list), label: "Expenses"),
          BottomNavigationBarItem(
              icon: Icon(Icons.account_balance), label: "Loans"),
          BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart), label: "Reports"),
        ],
      ),
    );
  }
}
