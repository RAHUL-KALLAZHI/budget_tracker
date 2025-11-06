import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/services/firestore_service.dart';

class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final firestoreService = FirestoreService();
    const groupId = "family123";

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF6F6FF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "Summary Report",
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 22,
          ),
        ),
      ),
      body: Stack(
        children: [
          // 🌈 Gradient background (fixed)
          Container(
            height: size.height,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF7A5CF3), Color(0xFF8A7BFF)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(40)),
            ),
          ),

          // 📜 Scrollable content positioned below the header
          Positioned.fill(
            top: kToolbarHeight + size.height * 0.05,
            child: StreamBuilder(
              stream: firestoreService.streamMonthlyExpenses(groupId),
              builder: (context, expensesSnap) {
                return StreamBuilder(
                  stream: firestoreService.streamMonthlyRepayments(groupId),
                  builder: (context, repaySnap) {
                    return StreamBuilder(
                      stream:
                          firestoreService.streamMonthlyInstallments(groupId),
                      builder: (context, instSnap) {
                        if (!expensesSnap.hasData ||
                            !repaySnap.hasData ||
                            !instSnap.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: Color(0xFF7A5CF3),
                            ),
                          );
                        }

                        final expenses = expensesSnap.data!;
                        final repayments = repaySnap.data!;
                        final installments = instSnap.data!;

                        // Merge all months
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
                        final installmentValues = allMonths
                            .map((m) => installments[m] ?? 0.0)
                            .toList();

                        // Totals
                        final totalExpenses =
                            expenseValues.fold<double>(0, (a, b) => a + b);
                        final totalInstallments =
                            installmentValues.fold<double>(0, (a, b) => a + b);
                        final totalRepayments =
                            repaymentValues.fold<double>(0, (a, b) => a + b);

                        // Derived
                        final balanceAmount = totalInstallments - totalExpenses;
                        final averageRepayment = repaymentValues.isNotEmpty
                            ? totalRepayments / repaymentValues.length
                            : 0.0;

                        return SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: Column(
                            children: [
                              const SizedBox(height: 20),
                              _sectionCard(
                                title: "Financial Overview",
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        _summaryItem(
                                            "Total Installments",
                                            totalInstallments,
                                            const Color(0xFF7A5CF3)),
                                        _summaryItem("Expenses", totalExpenses,
                                            Colors.redAccent),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        _summaryItem("Balance", balanceAmount,
                                            Colors.orange),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),
                              _sectionCard(
                                title: "Repayment Summary",
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        _summaryItem("Total Repaid",
                                            totalRepayments, Colors.green),
                                        _summaryItem("Avg. Monthly",
                                            averageRepayment, Colors.teal),
                                      ],
                                    ),
                                    const SizedBox(height: 24),
                                    SizedBox(
                                      height: 220,
                                      child: PieChart(
                                        PieChartData(
                                          sections: [
                                            PieChartSectionData(
                                              color: Colors.green,
                                              value: totalRepayments,
                                              title:
                                                  "Repaid\n₹${totalRepayments.toStringAsFixed(0)}",
                                              titleStyle: GoogleFonts.poppins(
                                                fontSize: 12,
                                                color: Colors.red,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            PieChartSectionData(
                                              color: Colors.orangeAccent,
                                              value: (totalInstallments -
                                                      totalRepayments)
                                                  .clamp(0, double.infinity),
                                              title:
                                                  "Remaining\n₹${(totalInstallments - totalRepayments).toStringAsFixed(0)}",
                                              titleStyle: GoogleFonts.poppins(
                                                fontSize: 12,
                                                color: Colors.blue,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                          sectionsSpace: 2,
                                          centerSpaceRadius: 45,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),
                              _sectionCard(
                                title: "Financial Distribution",
                                child: SizedBox(
                                  height: 240,
                                  child: PieChart(
                                    PieChartData(
                                      sections: [
                                        PieChartSectionData(
                                          value: totalExpenses,
                                          title:
                                              "Expenses\n₹${totalExpenses.toStringAsFixed(0)}",
                                          color: Colors.redAccent,
                                          radius: 85,
                                          titleStyle: GoogleFonts.poppins(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 12,
                                          ),
                                        ),
                                        PieChartSectionData(
                                          value: totalRepayments,
                                          title:
                                              "Repaid\n₹${totalRepayments.toStringAsFixed(0)}",
                                          color: Colors.green,
                                          radius: 85,
                                          titleStyle: GoogleFonts.poppins(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 12,
                                          ),
                                        ),
                                        PieChartSectionData(
                                          value: balanceAmount < 0
                                              ? 0
                                              : balanceAmount,
                                          title:
                                              "Balance\n₹${balanceAmount.toStringAsFixed(0)}",
                                          color: const Color(0xFF7A5CF3),
                                          radius: 85,
                                          titleStyle: GoogleFonts.poppins(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                      sectionsSpace: 2,
                                      centerSpaceRadius: 45,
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
          ),
        ],
      ),
    );
  }

  // 🟣 Themed Section Card
  Widget _sectionCard({
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 3),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: GoogleFonts.poppins(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              )),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  // 🟣 Summary Item (used in cards)
  // 🟣 Summary Item (used in cards)
  Widget _summaryItem(String title, double value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: color.withOpacity(0.7),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),

        // ✨ Animated Number
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: value),
          duration: const Duration(milliseconds: 1000),
          curve: Curves.easeOut,
          builder: (context, animatedValue, child) {
            return Text(
              "₹${animatedValue.toStringAsFixed(2)}",
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            );
          },
        ),
      ],
    );
  }
}
