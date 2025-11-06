import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../logic/loan/loan_bloc.dart';
import '../../logic/loan/loan_event.dart';
import '../../logic/loan/loan_state.dart';

class LoansScreen extends StatefulWidget {
  const LoansScreen({super.key});

  @override
  State<LoansScreen> createState() => _LoansScreenState();
}

class _LoansScreenState extends State<LoansScreen> {
  final String groupId = "family123";

  String formatDate(dynamic date) {
    if (date == null) return "";
    // Firestore returns Timestamp objects — handle conversion safely
    final dt = date is DateTime ? date : date.toDate();
    return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
  }

  @override
  void initState() {
    final bloc = context.read<LoanBloc>();
    bloc.add(StartInstallmentStream(groupId));
    bloc.add(StartRepaymentStream(groupId));
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Loans")),
      body: BlocBuilder<LoanBloc, LoanState>(
        builder: (context, state) {
          if (state is LoanLoading) {
            return const Center(child: CircularProgressIndicator());
          } else if (state is LoanError) {
            return Center(child: Text("Error: ${state.message}"));
          } else if (state is LoanLoaded) {
            // 🟢 Sort both lists by date ascending
            final sortedInstallments = [...state.installments]..sort((a, b) {
                final aDate =
                    a['date'] is DateTime ? a['date'] : a['date'].toDate();
                final bDate =
                    b['date'] is DateTime ? b['date'] : b['date'].toDate();
                return bDate.compareTo(aDate);

                // return aDate.compareTo(bDate); // ascending
              });

            final sortedRepayments = [...state.repayments]..sort((a, b) {
                final aDate =
                    a['date'] is DateTime ? a['date'] : a['date'].toDate();
                final bDate =
                    b['date'] is DateTime ? b['date'] : b['date'].toDate();
                return bDate.compareTo(aDate);

                // return aDate.compareTo(bDate); // ascending
              });

            return Column(
              children: [
                // 🔹 Top Half - Loan Received (Installments)
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Column(
                      children: [
                        const ListTile(
                          title: Text(
                            "Loan Received (Installments)",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        Expanded(
                          child: sortedInstallments.isEmpty
                              ? const Center(
                                  child: Text(
                                    "No installments added",
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                )
                              : ListView.builder(
                                  itemCount: sortedInstallments.length,
                                  itemBuilder: (context, index) {
                                    final inst = sortedInstallments[index];
                                    return ListTile(
                                      title: Text("₹${inst["amount"]}"),
                                      subtitle: Text(formatDate(inst["date"])),
                                      trailing: PopupMenuButton<String>(
                                        onSelected: (value) {
                                          if (value == 'edit') {
                                            _showEditDialog(context, inst['id'],
                                                inst, true);
                                          } else if (value == 'delete') {
                                            context.read<LoanBloc>().add(
                                                DeleteInstallment(
                                                    groupId, inst['id']));
                                          }
                                        },
                                        itemBuilder: (context) => const [
                                          PopupMenuItem(
                                              value: 'edit',
                                              child: Text('Edit')),
                                          PopupMenuItem(
                                              value: 'delete',
                                              child: Text('Delete')),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                ),

                const Divider(height: 1, thickness: 1),

                // 🔹 Bottom Half - Loan Payments (Repayments)
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Column(
                      children: [
                        const ListTile(
                          title: Text(
                            "Loan Payments (Repayments)",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        Expanded(
                          child: sortedRepayments.isEmpty
                              ? const Center(
                                  child: Text(
                                    "No repayments added",
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                )
                              : ListView.builder(
                                  itemCount: sortedRepayments.length,
                                  itemBuilder: (context, index) {
                                    final rep = sortedRepayments[index];
                                    return ListTile(
                                      title: Text("₹${rep["amount"]}"),
                                      subtitle: Text(formatDate(rep["date"])),
                                      trailing: PopupMenuButton<String>(
                                        onSelected: (value) {
                                          if (value == 'edit') {
                                            _showEditDialog(
                                                context, rep['id'], rep, false);
                                          } else if (value == 'delete') {
                                            context.read<LoanBloc>().add(
                                                DeleteRepayment(
                                                    groupId, rep['id']));
                                          }
                                        },
                                        itemBuilder: (context) => const [
                                          PopupMenuItem(
                                              value: 'edit',
                                              child: Text('Edit')),
                                          PopupMenuItem(
                                              value: 'delete',
                                              child: Text('Delete')),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }

          return const SizedBox();
        },
      ),

      // FAB for Adding Loan / Payment
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // open dialog or bottom sheet
          _showAddLoanDialog(context);
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddLoanDialog(BuildContext context) {
    const groupId = "family123";
    String type = 'installment';
    final _formKey = GlobalKey<FormState>();
    final TextEditingController _amountController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: StatefulBuilder(
            builder: (context, setState) {
              return SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        "Add Entry",
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 16),

                      // Dropdown for loan type
                      DropdownButtonFormField<String>(
                        value: type,
                        items: const [
                          DropdownMenuItem(
                            value: 'installment',
                            child: Text("Loan Received"),
                          ),
                          DropdownMenuItem(
                            value: 'repayment',
                            child: Text("Loan Payment"),
                          ),
                        ],
                        onChanged: (v) => setState(() => type = v!),
                        decoration: const InputDecoration(
                          labelText: "Entry Type",
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Amount input field with validation
                      TextFormField(
                        controller: _amountController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: "Amount",
                          hintText: "Enter amount",
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return "Please enter an amount";
                          }
                          final amount = double.tryParse(value);
                          if (amount == null || amount <= 0) {
                            return "Enter a valid positive number";
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 20),

                      ElevatedButton(
                        onPressed: () {
                          if (_formKey.currentState!.validate()) {
                            final amount = double.parse(_amountController.text);
                            final data = {
                              "amount": amount,
                              "date": DateTime.now(),
                            };

                            if (type == 'installment') {
                              context
                                  .read<LoanBloc>()
                                  .add(AddInstallment(groupId, data));
                            } else {
                              context
                                  .read<LoanBloc>()
                                  .add(AddRepayment(groupId, data));
                            }

                            Navigator.pop(context);
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 45),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text("Save"),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _showEditDialog(
    BuildContext context,
    String docId,
    Map<String, dynamic> data,
    bool isInstallment,
  ) {
    final _formKey = GlobalKey<FormState>();
    final TextEditingController _amountController =
        TextEditingController(text: data["amount"].toString());

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "Edit ${isInstallment ? 'Loan Received' : 'Loan Payment'}",
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: "Amount",
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Please enter an amount";
                    }
                    final amount = double.tryParse(value);
                    if (amount == null || amount <= 0) {
                      return "Enter a valid positive number";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    if (_formKey.currentState!.validate()) {
                      final updatedData = {
                        "amount": double.parse(_amountController.text),
                        "date": DateTime.now(),
                      };
                      if (isInstallment) {
                        context.read<LoanBloc>().add(
                              UpdateInstallment(groupId, docId, updatedData),
                            );
                      } else {
                        context.read<LoanBloc>().add(
                              UpdateRepayment(groupId, docId, updatedData),
                            );
                      }
                      Navigator.pop(context);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 45),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text("Update"),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
