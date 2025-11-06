import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../data/services/firestore_service.dart';

class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();
    const groupId = "family123";

    return Scaffold(
      appBar: AppBar(title: const Text("Summary Report")),
      body: StreamBuilder(
        stream: firestoreService.streamMonthlyExpenses(groupId),
        builder: (context, expensesSnap) {
          return StreamBuilder(
            stream: firestoreService.streamMonthlyRepayments(groupId),
            builder: (context, repaySnap) {
              return StreamBuilder(
                stream: firestoreService.streamMonthlyInstallments(groupId),
                builder: (context, instSnap) {
                  if (!expensesSnap.hasData ||
                      !repaySnap.hasData ||
                      !instSnap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final expenses = expensesSnap.data!;
                  final repayments = repaySnap.data!;
                  final installments = instSnap.data!;

                  // Merge all month keys
                  final allMonths = {
                    ...expenses.keys,
                    ...repayments.keys,
                    ...installments.keys
                  }.toList()
                    ..sort();

                  // Convert to lists
                  final expenseValues =
                      allMonths.map((m) => expenses[m] ?? 0.0).toList();
                  final repaymentValues =
                      allMonths.map((m) => repayments[m] ?? 0.0).toList();
                  final installmentValues =
                      allMonths.map((m) => installments[m] ?? 0.0).toList();

                  // Totals
                  final totalExpenses =
                      expenseValues.fold<double>(0, (a, b) => a + b);
                  final totalInstallments =
                      installmentValues.fold<double>(0, (a, b) => a + b);
                  final totalRepayments =
                      repaymentValues.fold<double>(0, (a, b) => a + b);

                  // Derived values
                  final balanceAmount = totalInstallments - totalExpenses;
                  final averageRepayment = repaymentValues.isNotEmpty
                      ? totalRepayments / repaymentValues.length
                      : 0.0;

                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        // ---- Section 1: Financial Overview ----
                        _sectionCard(
                          title: "Financial Overview",
                          content: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  _summaryItem("Total Installments",
                                      totalInstallments, Colors.blue),
                                  _summaryItem(
                                      "Expenses", totalExpenses, Colors.red),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  _summaryItem(
                                      "Balance", balanceAmount, Colors.orange),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // ---- Section 2: Repayment Summary ----
                        _sectionCard(
                          title: "Repayment Summary",
                          content: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  _summaryItem("Total Repaid", totalRepayments,
                                      Colors.green),
                                  _summaryItem("Avg. Monthly", averageRepayment,
                                      Colors.teal),
                                ],
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                height: 200,
                                child: PieChart(
                                  PieChartData(
                                    sections: [
                                      PieChartSectionData(
                                        color: Colors.green,
                                        value: totalRepayments,
                                        title:
                                            "Repaid\n₹${totalRepayments.toStringAsFixed(0)}",
                                        titleStyle: const TextStyle(
                                            fontSize: 12, color: Colors.white),
                                      ),
                                      PieChartSectionData(
                                        color: Colors.orange,
                                        value:
                                            totalInstallments - totalRepayments,
                                        title:
                                            "Remaining\n₹${(totalInstallments - totalRepayments).toStringAsFixed(0)}",
                                        titleStyle: const TextStyle(
                                            fontSize: 12, color: Colors.white),
                                      ),
                                    ],
                                    sectionsSpace: 2,
                                    centerSpaceRadius: 40,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // ---- Section 3: Combined Overview ----
                        _sectionCard(
                          title: "Financial Distribution",
                          content: SizedBox(
                            height: 250,
                            child: PieChart(
                              PieChartData(
                                sections: [
                                  PieChartSectionData(
                                    value: totalExpenses,
                                    title:
                                        "Expenses\n₹${totalExpenses.toStringAsFixed(0)}",
                                    color: Colors.redAccent,
                                    radius: 80,
                                    titleStyle: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12),
                                  ),
                                  PieChartSectionData(
                                    value: totalRepayments,
                                    title:
                                        "Repaid\n₹${totalRepayments.toStringAsFixed(0)}",
                                    color: Colors.green,
                                    radius: 80,
                                    titleStyle: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12),
                                  ),
                                  PieChartSectionData(
                                    value:
                                        balanceAmount < 0 ? 0 : balanceAmount,
                                    title:
                                        "Balance\n₹${balanceAmount.toStringAsFixed(0)}",
                                    color: Colors.blueAccent,
                                    radius: 80,
                                    titleStyle: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12),
                                  ),
                                ],
                                sectionsSpace: 2,
                                centerSpaceRadius: 40,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required Widget content,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            content,
          ],
        ),
      ),
    );
  }

  Widget _summaryItem(String title, double value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: TextStyle(fontSize: 13, color: color.withOpacity(0.8))),
        const SizedBox(height: 5),
        Text(
          "₹${value.toStringAsFixed(2)}",
          style: TextStyle(
              fontSize: 16, fontWeight: FontWeight.bold, color: color),
        ),
      ],
    );
  }
}
