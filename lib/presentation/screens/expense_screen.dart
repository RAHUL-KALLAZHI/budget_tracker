import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/services/firestore_service.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/auth/auth_event.dart';
import '../../logic/expense/expense_bloc.dart';
import '../../logic/expense/expense_event.dart';
import '../../logic/expense/expense_state.dart';
import '../../logic/user/user_bloc.dart';
import '../../logic/user/user_event.dart';
import '../../logic/user/user_state.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen>
    with SingleTickerProviderStateMixin {
  final String groupId = "family123";
  final List<String> sections = [
    "Structure",
    "Electrical",
    "Plumbing",
    "Interior",
    "General",
  ];

  late AnimationController _controller;
  late Animation<double> _countAnimation;
  double totalExpense = 0.0;

  @override
  void initState() {
    super.initState();
    context.read<ExpenseBloc>().add(StartExpenseStream(groupId));
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      context.read<UserBloc>().add(LoadUserProfile(user.uid));
    }

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _countAnimation = Tween<double>(begin: 0, end: 0)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  void _animateCount(double newValue) {
    _countAnimation = Tween<double>(begin: totalExpense, end: newValue).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _controller.forward(from: 0);
    totalExpense = newValue;
  }

  @override
  void dispose() {
    _controller.dispose(); // 🧹 Properly clean up the animation controller
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();
    final size = MediaQuery.sizeOf(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF6F6FF),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          "Expenses",
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: Colors.white,
            fontSize: 22,
          ),
        ),
        centerTitle: true,
      ),

      // 🌈 Gradient background
      body: Stack(
        children: [
          // Background gradient
          Container(
            height: size.height * 0.115,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF7A5CF3), Color(0xFF8A7BFF)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(40),
              ),
            ),
          ),

          // Main content
          Padding(
            padding: const EdgeInsets.only(top: kToolbarHeight + 40),
            child: BlocBuilder<ExpenseBloc, ExpenseState>(
              builder: (context, state) {
                if (state is ExpenseLoading) {
                  return const Center(child: CircularProgressIndicator());
                } else if (state is ExpenseError) {
                  return Center(child: Text("Error: ${state.message}"));
                } else if (state is ExpenseLoaded) {
                  final expenses = state.expenses;

                  if (expenses.isEmpty) {
                    _animateCount(0.0);
                    return const Center(
                      child: Text(
                        "No expenses yet",
                        style: TextStyle(color: Colors.grey, fontSize: 16),
                      ),
                    );
                  }

                  // 🧮 Calculate total expense and animate
                  final total = expenses.fold<double>(
                    0.0,
                    (sum, e) => sum + (e["amount"] is num ? e["amount"] : 0.0),
                  );
                  _animateCount(total);

                  return AnimatedBuilder(
                    animation: _countAnimation,
                    builder: (context, _) {
                      return ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 80),
                        itemCount: expenses.length + 1, // +1 for summary card
                        itemBuilder: (context, index) {
                          if (index == 0) {
                            // 🟣 Total Summary Card (Animated)
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12, top: 4),
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF7A5CF3),
                                    Color(0xFF8A7BFF)
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.deepPurple.withOpacity(0.2),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  )
                                ],
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Total Expenses",
                                        style: GoogleFonts.poppins(
                                          color: Colors.white.withOpacity(0.9),
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        "₹${_countAnimation.value.toStringAsFixed(2)}",
                                        style: GoogleFonts.poppins(
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    height: 45,
                                    width: 45,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.pie_chart_rounded,
                                      color: Colors.white,
                                      size: 26,
                                    ),
                                  )
                                ],
                              ),
                            );
                          }

                          // 💳 Expense Cards start from index - 1
                          final expense = expenses[index - 1];
                          final id = expense['id'];
                          final section = expense['section'] ?? '';
                          final remarks = expense['remarks'] ?? '';
                          final amount = expense['amount'];
                          final date = (expense['date'] as Timestamp).toDate();

                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            elevation: 4,
                            shadowColor: Colors.deepPurple.withOpacity(0.2),
                            child: ExpansionTile(
                              tilePadding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20)),
                              title: Text(
                                remarks.isEmpty ? "(No remarks)" : remarks,
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 15,
                                  color: Colors.black87,
                                ),
                              ),
                              subtitle: Text(
                                "₹$amount",
                                style: GoogleFonts.poppins(
                                  color: Colors.deepPurple,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 20, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF7F5FF),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Section: $section",
                                        style: GoogleFonts.poppins(
                                            fontSize: 14,
                                            color: Colors.black54),
                                      ),
                                      Text(
                                        "Date: ${date.day}/${date.month}/${date.year}",
                                        style: GoogleFonts.poppins(
                                            fontSize: 14,
                                            color: Colors.black54),
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          TextButton.icon(
                                            icon: const Icon(Icons.edit,
                                                color: Colors.deepPurple,
                                                size: 18),
                                            label: const Text(
                                              "Edit",
                                              style: TextStyle(
                                                  color: Colors.deepPurple),
                                            ),
                                            onPressed: () {
                                              _showAddExpenseSheet(
                                                context,
                                                firestoreService,
                                                existingExpense: expense,
                                              );
                                            },
                                          ),
                                          TextButton.icon(
                                            icon: const Icon(
                                              Icons.delete_outline,
                                              color: Colors.red,
                                              size: 18,
                                            ),
                                            label: const Text(
                                              "Delete",
                                              style:
                                                  TextStyle(color: Colors.red),
                                            ),
                                            onPressed: () {
                                              context.read<ExpenseBloc>().add(
                                                  DeleteExpense(groupId, id));
                                            },
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  );
                }
                return const SizedBox();
              },
            ),
          ),
        ],
      ),

      drawer: BlocBuilder<UserBloc, UserState>(
        builder: (context, state) {
          if (state is UserLoading) {
            return const Drawer(
              child: Center(child: CircularProgressIndicator()),
            );
          } else if (state is UserLoaded) {
            return Drawer(
              backgroundColor: const Color(0xFFF7F5FF),
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  UserAccountsDrawerHeader(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF7A5CF3), Color(0xFF8A7BFF)],
                      ),
                    ),
                    accountName: Text(state.name,
                        style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600, fontSize: 16)),
                    accountEmail: Text(state.email,
                        style: GoogleFonts.poppins(fontSize: 13)),
                    currentAccountPicture: CircleAvatar(
                      backgroundImage: state.photoUrl != null
                          ? NetworkImage(state.photoUrl!)
                          : const AssetImage('assets/images/avatar.png')
                              as ImageProvider,
                    ),
                  ),
                  ListTile(
                    leading:
                        const Icon(Icons.settings, color: Colors.deepPurple),
                    title: const Text("Settings"),
                    onTap: () {},
                  ),
                  ListTile(
                    leading: const Icon(Icons.logout, color: Colors.red),
                    title: const Text("Logout",
                        style: TextStyle(color: Colors.red)),
                    onTap: () {
                      context.read<ExpenseBloc>().add(StopExpenseStream());
                      context.read<AuthBloc>().add(SignOutEvent());
                    },
                  ),
                ],
              ),
            );
          }
          return const Drawer(child: Center(child: Text("No user data")));
        },
      ),

      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF7A5CF3),
        onPressed: () => _showAddExpenseSheet(context, firestoreService),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  void _showAddExpenseSheet(
    BuildContext context,
    FirestoreService firestoreService, {
    Map<String, dynamic>? existingExpense,
  }) {
    final amountController = TextEditingController(
        text: existingExpense != null
            ? existingExpense['amount'].toString()
            : '');
    final remarksController =
        TextEditingController(text: existingExpense?['remarks'] ?? '');
    String? selectedSection = existingExpense?['section'];

    // 🗓️ Date setup (prefill existing date if editing)
    DateTime selectedDate = existingExpense?['date'] is Timestamp
        ? (existingExpense!['date'] as Timestamp).toDate()
        : DateTime.now();

    final bool isEditing = existingExpense != null;
    final String expenseId = existingExpense?['id'] ?? '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (context, scrollController) {
            return Container(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: StatefulBuilder(
                builder: (context, setState) {
                  return SingleChildScrollView(
                    controller: scrollController,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            height: 4,
                            width: 40,
                            margin: const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(
                              color: Colors.grey[400],
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        Center(
                          child: Text(
                            isEditing ? "Edit Expense" : "Add Expense",
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // 🧩 Section Dropdown
                        DropdownButtonFormField<String>(
                          value: selectedSection,
                          decoration: const InputDecoration(
                            labelText: "Select Section",
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.category_outlined),
                          ),
                          items: sections
                              .map((s) =>
                                  DropdownMenuItem(value: s, child: Text(s)))
                              .toList(),
                          onChanged: (value) => setState(() {
                            selectedSection = value;
                          }),
                        ),
                        const SizedBox(height: 16),

                        // 💰 Amount Field
                        TextField(
                          controller: amountController,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: "Amount",
                            prefixIcon: Icon(Icons.currency_rupee),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // 🗓️ Date Picker Field
                        GestureDetector(
                          onTap: () async {
                            final pickedDate = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (pickedDate != null) {
                              setState(() {
                                selectedDate = pickedDate;
                              });
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                vertical: 14, horizontal: 12),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade400),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today_outlined,
                                    color: Colors.deepPurple),
                                const SizedBox(width: 12),
                                Text(
                                  "${selectedDate.day}/${selectedDate.month}/${selectedDate.year}",
                                  style: GoogleFonts.poppins(
                                    fontSize: 15,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // 📝 Remarks Field
                        TextField(
                          controller: remarksController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: "Remarks",
                            alignLabelWithHint: true,
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.notes_outlined),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // 💾 Save / Update Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF7A5CF3),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () {
                              if (selectedSection == null ||
                                  amountController.text.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          "Please fill all required fields")),
                                );
                                return;
                              }

                              final data = {
                                "section": selectedSection,
                                "amount": double.tryParse(
                                        amountController.text.trim()) ??
                                    0.0,
                                "remarks": remarksController.text.trim(),
                                "addedBy": "demoUser",
                                "date": Timestamp.fromDate(
                                    selectedDate), // 🗓️ save picked date
                              };

                              if (isEditing) {
                                context.read<ExpenseBloc>().add(
                                    UpdateExpense(groupId, expenseId, data));
                              } else {
                                context.read<ExpenseBloc>().add(
                                    AddExpense(groupId, data, selectedDate));
                              }

                              Navigator.pop(context);
                            },
                            icon: Icon(
                                isEditing ? Icons.update : Icons.save_rounded),
                            label: Text(
                              isEditing ? "Update Expense" : "Save Expense",
                              style: const TextStyle(fontSize: 16),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}
