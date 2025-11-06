import 'package:cloud_firestore/cloud_firestore.dart';

class LoanRepository {
  final FirebaseFirestore firestore;

  LoanRepository(this.firestore);

  // Stream all loans for a group
  Stream<List<Map<String, dynamic>>> streamLoans(String groupId) {
    return firestore
        .collection("groups")
        .doc(groupId)
        .collection("loans")
        .orderBy("createdAt", descending: false)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => {"id": doc.id, ...doc.data()}).toList());
  }

  // Stream repayments for a specific loan
  // 🔹 Stream repayments
  Stream<List<Map<String, dynamic>>> streamRepayments(String groupId) {
    return firestore
        .collection("groups")
        .doc(groupId)
        .collection("loans")
        .doc("repayments")
        .collection(
            "repayments") // to match groups/{groupId}/loans/repayments/{docId}
        .snapshots()
        .map(
            (snap) => snap.docs.map((d) => {"id": d.id, ...d.data()}).toList());
  }

  // ✅ Better version following your requested structure exactly:
  Stream<List<Map<String, dynamic>>> streamInstallmentsExact(String groupId) {
    return firestore
        .collection("groups")
        .doc(groupId)
        .collection("loans")
        .doc("installments")
        .collection(
            "installments") // to match groups/{groupId}/loans/installments/{docId}
        .snapshots()
        .map(
            (snap) => snap.docs.map((d) => {"id": d.id, ...d.data()}).toList());
  }

  // 🔹 Stream installments
  Stream<List<Map<String, dynamic>>> streamInstallments(String groupId) {
    return firestore
        .collection("groups")
        .doc(groupId)
        .collection("loans")
        .doc("installments") // parent document for structure
        .collection("items") // OR directly use subcollection "installments"
        .snapshots()
        .map(
            (snap) => snap.docs.map((d) => {"id": d.id, ...d.data()}).toList());
  }

  // 🔹 Add repayment
  Future<void> addRepayment(String groupId, Map<String, dynamic> data) async {
    await firestore
        .collection("groups")
        .doc(groupId)
        .collection("loans")
        .doc("repayments")
        .collection("repayments")
        .add(data);
  }

  // Add a new loan
  Future<void> addLoan(String groupId, Map<String, dynamic> loan) async {
    await firestore
        .collection("groups")
        .doc(groupId)
        .collection("loans")
        .add(loan);
  }

  // Get loan document (for remaining update)
  Future<Map<String, dynamic>> getLoan(String groupId, String loanId) async {
    final doc = await firestore
        .collection("groups")
        .doc(groupId)
        .collection("loans")
        .doc(loanId)
        .get();
    return doc.data() ?? {};
  }

  // Update loan remaining balance
  Future<void> updateLoanBalance(
      String groupId, String loanId, double newRemaining) async {
    await firestore
        .collection("groups")
        .doc(groupId)
        .collection("loans")
        .doc(loanId)
        .update({"remaining": newRemaining});
  }

  // 🔹 Add installment
  Future<void> addInstallment(String groupId, Map<String, dynamic> data) async {
    await firestore
        .collection("groups")
        .doc(groupId)
        .collection("loans")
        .doc("installments")
        .collection("installments")
        .add(data);
  }

  Future<void> updateLoanTotal(
    String groupId,
    String loanId,
    double newTotal,
  ) async {
    await firestore
        .collection('groups')
        .doc(groupId)
        .collection('loans')
        .doc(loanId)
        .update({'totalDisbursed': newTotal});
  }

  // ✅ New: Fetch all loans once
  Future<List<Map<String, dynamic>>> fetchLoans(String groupId) async {
    final snapshot = await firestore
        .collection("groups")
        .doc(groupId)
        .collection("loans")
        .get();
    return snapshot.docs.map((doc) => {...doc.data(), "id": doc.id}).toList();
  }

  // ✅ New: Fetch all repayments for all loans
  Future<Map<String, List<Map<String, dynamic>>>> fetchAllRepayments(
      String groupId) async {
    final result = <String, List<Map<String, dynamic>>>{};
    final loans = await fetchLoans(groupId);

    for (final loan in loans) {
      final loanId = loan["id"];
      final snapshot = await firestore
          .collection("groups")
          .doc(groupId)
          .collection("loans")
          .doc(loanId)
          .collection("repayments")
          .get();

      result[loanId] =
          snapshot.docs.map((doc) => {...doc.data(), "id": doc.id}).toList();
    }

    return result;
  }

  Stream<Map<String, double>> streamMonthlyInstallments(String groupId) {
    return firestore
        .collection("groups")
        .doc(groupId)
        .collection("loans")
        .doc("installments")
        .collection("installments")
        .snapshots()
        .map((snapshot) {
      final monthlyTotals = <String, double>{};

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final timestamp = data["date"];
        if (timestamp is! Timestamp) continue;

        final date = timestamp.toDate();
        final amount = (data["amount"] ?? 0).toDouble();
        final key = "${date.year}-${date.month.toString().padLeft(2, '0')}";

        monthlyTotals[key] = (monthlyTotals[key] ?? 0) + amount;
      }

      return monthlyTotals;
    });
  }

  Stream<Map<String, double>> streamMonthlyRepayments(String groupId) {
    return firestore
        .collection("groups")
        .doc(groupId)
        .collection("loans")
        .doc("repayments")
        .collection("repayments")
        .snapshots()
        .map((snapshot) {
      final monthlyTotals = <String, double>{};

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final timestamp = data["date"];
        if (timestamp is! Timestamp) continue;

        final date = timestamp.toDate();
        final amount = (data["amount"] ?? 0).toDouble();
        final key = "${date.year}-${date.month.toString().padLeft(2, '0')}";

        monthlyTotals[key] = (monthlyTotals[key] ?? 0) + amount;
      }

      return monthlyTotals;
    });
  }

  Future<void> updateInstallment(
      String groupId, String installmentId, Map<String, dynamic> data) async {
    await firestore
        .collection("groups")
        .doc(groupId)
        .collection("loans")
        .doc("installments")
        .collection("installments")
        .doc(installmentId)
        .update(data);
  }

  Future<void> deleteInstallment(String groupId, String installmentId) async {
    await firestore
        .collection("groups")
        .doc(groupId)
        .collection("loans")
        .doc("installments")
        .collection("installments")
        .doc(installmentId)
        .delete();
  }

  Future<void> updateRepayment(
      String groupId, String repaymentId, Map<String, dynamic> data) async {
    await firestore
        .collection("groups")
        .doc(groupId)
        .collection("loans")
        .doc("repayments")
        .collection("repayments")
        .doc(repaymentId)
        .update(data);
  }

  Future<void> deleteRepayment(String groupId, String repaymentId) async {
    await firestore
        .collection("groups")
        .doc(groupId)
        .collection("loans")
        .doc("repayments")
        .collection("repayments")
        .doc(repaymentId)
        .delete();
  }
}
