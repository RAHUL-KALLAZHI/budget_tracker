import 'package:cloud_firestore/cloud_firestore.dart';

class ExpenseRepository {
  final FirebaseFirestore firestore;

  ExpenseRepository(this.firestore);

  // Stream of expenses for a group
  Stream<List<Map<String, dynamic>>> streamExpenses(String groupId) {
    return firestore
        .collection("groups")
        .doc(groupId)
        .collection("expenses")
        .orderBy("date", descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              print("Expense snapshot size: ${snapshot.docs.length}");
              for (var doc in snapshot.docs) {
                print("Expense doc: ${doc.data()}");
              }
              return {
                "id": doc.id,
                ...doc.data(),
              };
            }).toList());
  }

  Future<void> addExpense(
      String groupId, Map<String, dynamic> expense, DateTime date) async {
    await firestore
        .collection("groups")
        .doc(groupId)
        .collection("expenses")
        .add({
      ...expense,
      "date": date,
    });
  }

  Future<void> updateExpense(
      String groupId, String expenseId, Map<String, dynamic> data) async {
    await firestore
        .collection('groups')
        .doc(groupId)
        .collection('expenses')
        .doc(expenseId)
        .update(data);
  }

  Future<void> deleteExpense(String groupId, String expenseId) async {
    await firestore
        .collection('groups')
        .doc(groupId)
        .collection('expenses')
        .doc(expenseId)
        .delete();
  }
}
