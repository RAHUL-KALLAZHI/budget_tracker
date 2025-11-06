abstract class ExpenseEvent {}

class StartExpenseStream extends ExpenseEvent {
  final String groupId;
  StartExpenseStream(this.groupId);
}

class ExpensesUpdated extends ExpenseEvent {
  final List<Map<String, dynamic>> expenses;
  ExpensesUpdated(this.expenses);
}

class AddExpense extends ExpenseEvent {
  final String groupId;
  final Map<String, dynamic> expense;
  AddExpense(this.groupId, this.expense);
}

class UpdateExpense extends ExpenseEvent {
  final String groupId;
  final String expenseId;
  final Map<String, dynamic> updatedExpense;
  UpdateExpense(this.groupId, this.expenseId, this.updatedExpense);
}

class DeleteExpense extends ExpenseEvent {
  final String groupId;
  final String expenseId;
  DeleteExpense(this.groupId, this.expenseId);
}

class StopExpenseStream extends ExpenseEvent {}
