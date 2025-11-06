import 'package:flutter/material.dart';

import '../../data/services/firestore_service.dart';

class LoanDetailScreen extends StatelessWidget {
  final String groupId;
  final String loanId;
  const LoanDetailScreen(
      {super.key, required this.groupId, required this.loanId});

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();

    return Scaffold(
      appBar: AppBar(title: const Text("Loan Details")),
      body: StreamBuilder<Map<String, dynamic>>(
        stream: firestoreService.streamLoan(groupId, loanId),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final loan = snapshot.data!;
          final repayments =
              List<Map<String, dynamic>>.from(loan["repayments"] ?? []);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                title: Text("Lender: ${loan['lender']}"),
                subtitle: Text(
                  "Total: ₹${loan['totalAmount']} \nRemaining: ₹${loan['remaining']}",
                ),
              ),
              const Divider(),
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: Text("Repayment History",
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              Expanded(
                child: repayments.isEmpty
                    ? const Center(child: Text("No repayments yet"))
                    : ListView.builder(
                        itemCount: repayments.length,
                        itemBuilder: (context, i) {
                          final r = repayments[i];
                          return ListTile(
                            title: Text("₹${r['amount']}"),
                            subtitle: Text(r['date'].toDate().toString()),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () async {
          final amountController = TextEditingController();
          await showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text("Add Repayment"),
              content: TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "Amount"),
              ),
              actions: [
                TextButton(
                  onPressed: () async {
                    final amount = double.tryParse(amountController.text) ?? 0;
                    if (amount > 0) {
                      await firestoreService.addRepayment(
                          groupId, loanId, amount);
                    }
                    Navigator.pop(context);
                  },
                  child: const Text("Save"),
                )
              ],
            ),
          );
        },
      ),
    );
  }
}
