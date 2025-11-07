import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../logic/loan/loan_bloc.dart';
import '../../logic/loan/loan_event.dart';
import '../../logic/loan/loan_state.dart';

class LoansScreen extends StatefulWidget {
  const LoansScreen({super.key});

  @override
  State<LoansScreen> createState() => _LoansScreenState();
}

class _LoansScreenState extends State<LoansScreen>
    with SingleTickerProviderStateMixin {
  final String groupId = "family123";

  late AnimationController _controller;
  late Animation<double> _receivedAnim;
  late Animation<double> _repaidAnim;
  late Animation<double> _balanceAnim;

  double totalReceived = 0;
  double totalRepaid = 0;
  double balance = 0;

  @override
  void initState() {
    super.initState();
    final bloc = context.read<LoanBloc>();
    bloc.add(StartInstallmentStream(groupId));
    bloc.add(StartRepaymentStream(groupId));

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _receivedAnim = Tween<double>(begin: 0, end: 0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _repaidAnim = Tween<double>(begin: 0, end: 0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _balanceAnim = Tween<double>(begin: 0, end: 0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  void _animateSummary(
      double newReceived, double newRepaid, double newBalance) {
    _receivedAnim =
        Tween<double>(begin: totalReceived, end: newReceived).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _repaidAnim = Tween<double>(begin: totalRepaid, end: newRepaid).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _balanceAnim = Tween<double>(begin: balance, end: newBalance).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _controller.forward(from: 0);

    totalReceived = newReceived;
    totalRepaid = newRepaid;
    balance = newBalance;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String formatDate(dynamic date) {
    if (date == null) return "";
    final dt = date is DateTime ? date : date.toDate();
    return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        extendBodyBehindAppBar: true,
        backgroundColor: const Color(0xFFF6F6FF),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          title: Text(
            "Loans Overview",
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 22,
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(70),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: TabBar(
                indicatorPadding: const EdgeInsets.symmetric(horizontal: -10),
                indicator: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                ),
                labelColor: const Color(0xFF7A5CF3),
                unselectedLabelColor: Colors.white,
                labelStyle: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                ),
                tabs: const [
                  Tab(text: "Installments"),
                  Tab(text: "Repayments"),
                ],
              ),
            ),
          ),
        ),
        body: Stack(
          children: [
            // 🌈 Background gradient
            Container(
              height: 260,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF7A5CF3), Color(0xFF8A7BFF)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius:
                    BorderRadius.vertical(bottom: Radius.circular(40)),
              ),
            ),

            BlocBuilder<LoanBloc, LoanState>(
              builder: (context, state) {
                if (state is LoanLoading) {
                  return const Center(child: CircularProgressIndicator());
                } else if (state is LoanError) {
                  return Center(child: Text("Error: ${state.message}"));
                } else if (state is LoanLoaded) {
                  final sortedInstallments = [...state.installments]
                    ..sort((a, b) {
                      final aDate = a['date'] is DateTime
                          ? a['date']
                          : a['date'].toDate();
                      final bDate = b['date'] is DateTime
                          ? b['date']
                          : b['date'].toDate();
                      return bDate.compareTo(aDate);
                    });

                  final sortedRepayments = [...state.repayments]..sort((a, b) {
                      final aDate = a['date'] is DateTime
                          ? a['date']
                          : a['date'].toDate();
                      final bDate = b['date'] is DateTime
                          ? b['date']
                          : b['date'].toDate();
                      return bDate.compareTo(aDate);
                    });

                  final newReceived = sortedInstallments.fold<double>(
                      0.0, (sum, i) => sum + (i["amount"] ?? 0));
                  final newRepaid = sortedRepayments.fold<double>(
                      0.0, (sum, i) => sum + (i["amount"] ?? 0));
                  final newBalance = newReceived - newRepaid;

                  // Trigger animation when totals change
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _animateSummary(newReceived, newRepaid, newBalance);
                  });

                  return AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      return Column(
                        children: [
                          Padding(
                            padding: EdgeInsets.only(
                              top: kToolbarHeight + size.height * 0.13,
                              left: 16,
                              right: 16,
                            ),
                            child: _buildOverviewCards(
                              _balanceAnim.value,
                              _receivedAnim.value,
                              _repaidAnim.value,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Expanded(
                            child: TabBarView(
                              children: [
                                _buildLoanList(sortedInstallments, true),
                                _buildLoanList(sortedRepayments, false),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  );
                }
                return const SizedBox();
              },
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: const Color(0xFF7A5CF3),
          onPressed: () => _showAddLoanDialog(context),
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }

  // 🟣 Overview Section (Top Cards)
  Widget _buildOverviewCards(
      double balance, double totalReceived, double totalRepaid) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildMiniCard(
                  "Received", totalReceived, const Color(0xFF7A5CF3)),
              _buildMiniCard("Repaid", totalRepaid, const Color(0xFF5BB381)),
            ],
          ),
        ],
      ),
    );
  }

  // 💠 Small cards inside overview
  Widget _buildMiniCard(String label, double amount, Color color) {
    return Container(
      width: 150,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "₹${amount.toStringAsFixed(2)}",
            style: GoogleFonts.poppins(
              color: Colors.black87,
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  // 💳 Loan list builder
  Widget _buildLoanList(List<Map<String, dynamic>> data, bool isInstallment) {
    if (data.isEmpty) {
      return const Center(
        child: Text("No records yet", style: TextStyle(color: Colors.grey)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      itemCount: data.length,
      itemBuilder: (context, index) {
        final item = data[index];
        final amount = item["amount"];
        final date = item["date"];
        final id = item["id"];

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 6),
          elevation: 3,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ListTile(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            title: Text(
              "₹$amount",
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: Colors.deepPurple,
                fontSize: 16,
              ),
            ),
            subtitle: Text(
              formatDate(date),
              style: GoogleFonts.poppins(fontSize: 13, color: Colors.black54),
            ),
            trailing: PopupMenuButton<String>(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              onSelected: (value) {
                if (value == 'edit') {
                  _showEditLoanDialog(context, id, item, isInstallment);
                } else if (value == 'delete') {
                  if (isInstallment) {
                    context
                        .read<LoanBloc>()
                        .add(DeleteInstallment(groupId, id));
                  } else {
                    context.read<LoanBloc>().add(DeleteRepayment(groupId, id));
                  }
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showEditLoanDialog(
    BuildContext context,
    String docId,
    Map<String, dynamic> data,
    bool isInstallment,
  ) {
    final formKey = GlobalKey<FormState>();
    final amountController =
        TextEditingController(text: data["amount"].toString());

    // 🗓️ Pre-fill date
    final selectedDate = ValueNotifier<DateTime>(
      data["date"] is DateTime
          ? data["date"]
          : (data["date"] as Timestamp).toDate(),
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _buildLoanBottomSheet(
          context,
          formKey,
          amountController,
          isEditing: true,
          type: isInstallment ? "installment" : "repayment",
          selectedDate: selectedDate,
          onSave: (selectedType, amount, date) {
            final updatedData = {
              "amount": amount,
              "date": date,
            };

            if (isInstallment) {
              context
                  .read<LoanBloc>()
                  .add(UpdateInstallment(groupId, docId, updatedData));
            } else {
              context
                  .read<LoanBloc>()
                  .add(UpdateRepayment(groupId, docId, updatedData));
            }

            Navigator.pop(context);
          },
        );
      },
    );
  }

  // 🟣 Add Loan Bottom Sheet (same as before)
  void _showAddLoanDialog(BuildContext context) {
    const groupId = "family123";
    String type = 'installment';
    final formKey = GlobalKey<FormState>();
    final amountController = TextEditingController();

    // ✅ Use ValueNotifier to hold and react to date changes
    final selectedDate = ValueNotifier<DateTime>(DateTime.now());

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _buildLoanBottomSheet(
          context,
          formKey,
          amountController,
          isEditing: false,
          type: type,
          selectedDate: selectedDate,
          onSave: (selectedType, amount, date) {
            final data = {
              "amount": amount,
              "date": date, // ✅ Correct selected date stored
            };

            if (selectedType == 'installment') {
              context.read<LoanBloc>().add(AddInstallment(groupId, data));
            } else {
              context.read<LoanBloc>().add(AddRepayment(groupId, data));
            }

            Navigator.pop(context);
          },
        );
      },
    );
  }

  Widget _buildLoanBottomSheet(
    BuildContext context,
    GlobalKey<FormState> formKey,
    TextEditingController controller, {
    bool isEditing = false,
    String type = 'installment',
    required ValueNotifier<DateTime> selectedDate,
    required Function(String type, double amount, DateTime date) onSave,
  }) {
    String selectedType = type;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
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
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: StatefulBuilder(
            builder: (context, setState) {
              return SingleChildScrollView(
                controller: scrollController,
                child: Form(
                  key: formKey,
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
                          isEditing ? "Edit Entry" : "Add Entry",
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // 🔽 Entry Type Dropdown
                      DropdownButtonFormField<String>(
                        value: selectedType,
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
                        onChanged: (v) => setState(() => selectedType = v!),
                        decoration: const InputDecoration(
                          labelText: "Entry Type",
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.compare_arrows_outlined),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // 💰 Amount Field
                      TextFormField(
                        controller: controller,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: "Amount",
                          hintText: "Enter amount",
                          prefixIcon: Icon(Icons.currency_rupee),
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

                      const SizedBox(height: 16),

                      // 🗓️ Date Picker Field
                      ValueListenableBuilder<DateTime>(
                        valueListenable: selectedDate,
                        builder: (context, value, _) {
                          return GestureDetector(
                            onTap: () async {
                              final pickedDate = await showDatePicker(
                                context: context,
                                initialDate: value,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (pickedDate != null) {
                                selectedDate.value =
                                    pickedDate; // ✅ update correctly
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
                                    DateFormat('dd MMM yyyy').format(value),
                                    style: GoogleFonts.poppins(
                                      fontSize: 15,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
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
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: Icon(
                              isEditing ? Icons.update : Icons.save_rounded),
                          label: Text(
                            isEditing ? "Update" : "Save",
                            style: const TextStyle(fontSize: 16),
                          ),
                          onPressed: () {
                            if (formKey.currentState!.validate()) {
                              final amount =
                                  double.parse(controller.text.trim());
                              onSave(selectedType, amount, selectedDate.value);
                            }
                          },
                        ),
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
}
