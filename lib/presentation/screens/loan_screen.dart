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

class _LoansScreenState extends State<LoansScreen> {
  final String groupId = "family123";

  String formatDate(dynamic date) {
    if (date == null) return "";
    final dt = date is DateTime ? date : date.toDate();
    return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
  }

  @override
  void initState() {
    super.initState();
    final bloc = context.read<LoanBloc>();
    bloc.add(StartInstallmentStream(groupId));
    bloc.add(StartRepaymentStream(groupId));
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

                  final totalReceived = sortedInstallments.fold<double>(
                      0.0, (sum, i) => sum + (i["amount"] ?? 0));
                  final totalRepaid = sortedRepayments.fold<double>(
                      0.0, (sum, i) => sum + (i["amount"] ?? 0));
                  final balance = totalReceived - totalRepaid;

                  return Column(
                    children: [
                      // 🟣 Overview Cards
                      Padding(
                        padding: EdgeInsets.only(
                            top: kToolbarHeight + size.height * 0.13,
                            left: 16,
                            right: 16),
                        child: _buildOverviewCards(
                            totalReceived, totalRepaid, balance),
                      ),

                      const SizedBox(height: 10),

                      // 💳 Tabs Content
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
      double totalReceived, double totalRepaid, double balance) {
    return Column(
      children: [
        Container(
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
              Text(
                "Total Balance",
                style: GoogleFonts.poppins(
                    color: Colors.black54,
                    fontWeight: FontWeight.w500,
                    fontSize: 14),
              ),
              const SizedBox(height: 6),
              Text(
                "₹${balance.toStringAsFixed(2)}",
                style: GoogleFonts.poppins(
                  color: Colors.deepPurple,
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildMiniCard(
                      "Received", totalReceived, const Color(0xFF7A5CF3)),
                  _buildMiniCard(
                      "Repaid", totalRepaid, const Color(0xFF5BB381)),
                ],
              ),
            ],
          ),
        ),
      ],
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
              "₹${item["amount"]}",
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: Colors.deepPurple,
                fontSize: 16,
              ),
            ),
            subtitle: Text(
              formatDate(item["date"]),
              style: GoogleFonts.poppins(fontSize: 13, color: Colors.black54),
            ),
            trailing: PopupMenuButton<String>(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              onSelected: (value) {
                if (value == 'edit') {
                  _showEditDialog(context, item['id'], item, isInstallment);
                } else if (value == 'delete') {
                  if (isInstallment) {
                    context
                        .read<LoanBloc>()
                        .add(DeleteInstallment(groupId, item['id']));
                  } else {
                    context
                        .read<LoanBloc>()
                        .add(DeleteRepayment(groupId, item['id']));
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

  // 🟣 Add Loan Bottom Sheet
  void _showAddLoanDialog(BuildContext context) {
    const groupId = "family123";
    String type = 'installment';
    final formKey = GlobalKey<FormState>();
    final amountController = TextEditingController();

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
          onSave: (selectedType, amount) {
            final data = {
              "amount": amount,
              "date": DateTime.now(),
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

  // 🟣 Edit Loan Dialog
  void _showEditDialog(
    BuildContext context,
    String docId,
    Map<String, dynamic> data,
    bool isInstallment,
  ) {
    final formKey = GlobalKey<FormState>();
    final amountController =
        TextEditingController(text: data["amount"].toString());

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
          onSave: (_, amount) {
            final updatedData = {
              "amount": amount,
              "date": DateTime.now(),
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

  // 🔻 Reusable Bottom Sheet
  Widget _buildLoanBottomSheet(
    BuildContext context,
    GlobalKey<FormState> formKey,
    TextEditingController controller, {
    bool isEditing = false,
    String type = 'installment',
    required Function(String type, double amount) onSave,
  }) {
    String selectedType = type;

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
            top: 16,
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
                      const SizedBox(height: 24),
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
                              onSave(selectedType, amount);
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
