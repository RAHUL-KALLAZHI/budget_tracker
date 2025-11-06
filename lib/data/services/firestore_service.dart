import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  FirebaseFirestore get db => _db;

  // Create/Update user
  Future<void> saveUser(String uid, String phone, String groupId) async {
    await _db.collection("users").doc(uid).set({
      "phone": phone,
      "groupId": groupId,
    }, SetOptions(merge: true));
  }

  // Add expense
  Future<void> addExpense(String groupId, Map<String, dynamic> expense) async {
    await _db.collection("groups").doc(groupId).collection("expenses").add({
      ...expense,
      "date": DateTime.now(),
    });
  }

  // Add loan
  Future<void> addLoan(String groupId, Map<String, dynamic> loan) async {
    await _db.collection("groups").doc(groupId).collection("loans").add(loan);
  }

  // Stream expenses
  Stream<List<Map<String, dynamic>>> streamExpenses(String groupId) {
    return _db
        .collection("groups")
        .doc(groupId)
        .collection("expenses")
        .orderBy("date", descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => d.data()).toList());
  }

  // Stream single loan with repayments
  Stream<Map<String, dynamic>> streamLoan(String groupId, String loanId) {
    return _db
        .collection("groups")
        .doc(groupId)
        .collection("loans")
        .doc(loanId)
        .snapshots()
        .map((doc) => doc.data() ?? {});
  }

  // Add repayment (and reduce remaining balance)
  Future<void> addRepayment(
      String groupId, String loanId, double amount) async {
    final loanRef =
        _db.collection("groups").doc(groupId).collection("loans").doc(loanId);

    await _db.runTransaction((txn) async {
      final snap = await txn.get(loanRef);
      final data = snap.data() as Map<String, dynamic>;

      final currentRemaining = (data["remaining"] ?? 0).toDouble();
      final repayments =
          List<Map<String, dynamic>>.from(data["repayments"] ?? []);

      repayments.add({
        "amount": amount,
        "date": DateTime.now(),
      });

      txn.update(loanRef, {
        "remaining": currentRemaining - amount,
        "repayments": repayments,
      });
    });
  }

  // Stream monthly expenses (sum per month)
  Stream<Map<String, double>> streamMonthlyExpenses(String groupId) {
    return _db
        .collection("groups")
        .doc(groupId)
        .collection("expenses")
        .snapshots()
        .map((snap) {
      final Map<String, double> monthlyTotals = {};
      for (var doc in snap.docs) {
        final data = doc.data();
        final date = (data["date"] as Timestamp).toDate();
        final month = DateFormat("yyyy-MM").format(date);
        final amount = (data["amount"] ?? 0).toDouble();
        monthlyTotals[month] = (monthlyTotals[month] ?? 0) + amount;
      }
      return monthlyTotals;
    });
  }

  // Stream monthly installments (sum per month)
  Stream<Map<String, double>> streamMonthlyInstallments(String groupId) {
    return _db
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
        if (data["date"] == null || data["amount"] == null) continue;

        final date = (data["date"] as Timestamp).toDate();
        final amount = (data["amount"] ?? 0).toDouble();
        final key = DateFormat("yyyy-MM").format(date);

        monthlyTotals[key] = (monthlyTotals[key] ?? 0) + amount;
      }

      return monthlyTotals;
    });
  }

  // Stream monthly repayments (sum per month)
  Stream<Map<String, double>> streamMonthlyRepayments(String groupId) {
    return _db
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
        final date = (data["date"] as Timestamp).toDate();
        final amount = (data["amount"] ?? 0).toDouble();
        final key = "${date.year}-${date.month.toString().padLeft(2, '0')}";
        monthlyTotals[key] = (monthlyTotals[key] ?? 0) + amount;
      }
      return monthlyTotals;
    });
  }
}
