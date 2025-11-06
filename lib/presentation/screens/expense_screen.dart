import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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

class _ExpensesScreenState extends State<ExpensesScreen> {
  final String groupId = "family123";
  final List<String> sections = [
    "Structure",
    "Electrical",
    "Plumbing",
    "Interior",
    "General",
  ];

  @override
  void initState() {
    super.initState();
    context.read<ExpenseBloc>().add(StartExpenseStream(groupId));
    // Load user profile once when screen starts
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      context.read<UserBloc>().add(LoadUserProfile(user.uid));
    }
  }

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();

    return Scaffold(
      appBar: AppBar(title: const Text("Expenses")),
      drawer: BlocBuilder<UserBloc, UserState>(
        builder: (context, state) {
          if (state is UserLoading) {
            return const Center(child: CircularProgressIndicator());
          } else if (state is UserLoaded) {
            return Drawer(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  UserAccountsDrawerHeader(
                    accountName: Text(state.name),
                    accountEmail: Text(state.email),
                    currentAccountPicture: CircleAvatar(
                      backgroundImage: state.photoUrl != null
                          ? NetworkImage(state.photoUrl!)
                          : const AssetImage('assets/images/avatar.png')
                              as ImageProvider,
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.settings),
                    title: const Text('Settings'),
                    onTap: () {},
                  ),
                  ListTile(
                    leading: const Icon(Icons.logout),
                    title: const Text('Logout'),
                    onTap: () {
                      context.read<ExpenseBloc>().add(StopExpenseStream());
                      // Then trigger sign out - navigation handled by StreamBuilder in main.dart
                      context.read<AuthBloc>().add(SignOutEvent());
                    },
                  ),
                ],
              ),
            );
          } else if (state is UserError) {
            return Drawer(
              child: Center(child: Text("Error: ${state.message}")),
            );
          }
          return const Drawer(child: Center(child: Text("No user data")));
        },
      ),
      body: BlocBuilder<ExpenseBloc, ExpenseState>(
        builder: (context, state) {
          if (state is ExpenseLoading) {
            return const Center(child: CircularProgressIndicator());
          } else if (state is ExpenseLoaded) {
            final expenses = state.expenses;

            if (expenses.isEmpty) {
              return const Center(child: Text('No expenses yet'));
            }

            return ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: expenses.length,
              itemBuilder: (context, index) {
                final expense = expenses[index];
                final id = expense['id'];
                final section = expense['section'] ?? '';
                final remarks = expense['remarks'] ?? '';
                final amount = expense['amount'];
                final date = (expense['date'] as Timestamp).toDate();

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  child: ExpansionTile(
                    title: Text(
                      remarks.isEmpty ? "(No remarks)" : remarks,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    subtitle: Text("₹$amount",
                        style: const TextStyle(
                            fontSize: 14, color: Colors.black87)),
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Section: $section",
                                style: const TextStyle(
                                    fontSize: 14, color: Colors.black54)),
                            Text(
                              "Date: ${date.day}/${date.month}/${date.year}",
                              style: const TextStyle(
                                  fontSize: 14, color: Colors.black54),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  icon: const Icon(Icons.edit, size: 18),
                                  label: const Text("Edit"),
                                  onPressed: () {
                                    _showAddExpenseSheet(
                                      context,
                                      firestoreService,
                                      existingExpense: expense,
                                    );
                                  },
                                ),
                                TextButton.icon(
                                  icon: const Icon(Icons.delete_outline,
                                      color: Colors.red, size: 18),
                                  label: const Text(
                                    "Delete",
                                    style: TextStyle(color: Colors.red),
                                  ),
                                  onPressed: () async {
                                    context
                                        .read<ExpenseBloc>()
                                        .add(DeleteExpense(groupId, id));
                                  },
                                ),
                              ],
                            )
                          ],
                        ),
                      )
                    ],
                  ),
                );
              },
            );
          } else if (state is ExpenseError) {
            return Center(child: Text('Error: ${state.message}'));
          }
          return const SizedBox();
        },
      ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () => _showAddExpenseSheet(context, firestoreService),
      ),
    );
  }

  // 🟢 Add / Edit Expense Bottom Sheet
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

    final bool isEditing = existingExpense != null;
    final String expenseId = existingExpense?['id'] ?? '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          minChildSize: 0.5,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return Container(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 12,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 10,
                    offset: Offset(0, -2),
                  ),
                ],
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
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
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
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () async {
                              if (selectedSection == null ||
                                  amountController.text.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content:
                                        Text('Please fill all required fields'),
                                  ),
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
                                "date": Timestamp.now(),
                              };

                              if (isEditing) {
                                context.read<ExpenseBloc>().add(
                                    UpdateExpense(groupId, expenseId, data));
                              } else {
                                context
                                    .read<ExpenseBloc>()
                                    .add(AddExpense(groupId, data));
                                await firestoreService.addExpense(
                                    groupId, data);
                              }

                              if (context.mounted) Navigator.pop(context);
                            },
                            icon: Icon(
                                isEditing ? Icons.update : Icons.save_rounded),
                            label: Text(
                              isEditing ? "Update Expense" : "Save Expense",
                              style: const TextStyle(fontSize: 16),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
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
