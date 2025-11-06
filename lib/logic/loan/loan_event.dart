abstract class LoanEvent {}

class StartLoanStream extends LoanEvent {
  final String groupId;
  StartLoanStream(this.groupId);
}

class LoansUpdated extends LoanEvent {
  final List<Map<String, dynamic>> loans;
  LoansUpdated(this.loans);
}

class StartRepaymentStream extends LoanEvent {
  final String groupId;
  StartRepaymentStream(this.groupId);
}

class RepaymentsUpdated extends LoanEvent {
  final String loanId;
  final List<Map<String, dynamic>> repayments;
  RepaymentsUpdated(this.loanId, this.repayments);
}

class AddRepayment extends LoanEvent {
  final String groupId;
  final Map<String, dynamic> data;
  AddRepayment(this.groupId, this.data);
}

class AddLoan extends LoanEvent {
  final String groupId;
  final Map<String, dynamic> loan;
  AddLoan(this.groupId, this.loan);
}

class UpdateLoanBalance extends LoanEvent {
  final String groupId;
  final String loanId;
  final double newRemaining;
  UpdateLoanBalance(this.groupId, this.loanId, this.newRemaining);
}

class StartInstallmentStream extends LoanEvent {
  final String groupId;
  StartInstallmentStream(this.groupId);
}

class InstallmentsUpdated extends LoanEvent {
  final String loanId;
  final List<Map<String, dynamic>> installments;
  InstallmentsUpdated(this.loanId, this.installments);
}

class AddInstallment extends LoanEvent {
  final String groupId;
  final Map<String, dynamic> data;
  AddInstallment(this.groupId, this.data);
}

class UpdateInstallment extends LoanEvent {
  final String groupId;
  final String docId;
  final Map<String, dynamic> data;
  UpdateInstallment(this.groupId, this.docId, this.data);
}

class UpdateRepayment extends LoanEvent {
  final String groupId;
  final String docId;
  final Map<String, dynamic> data;
  UpdateRepayment(this.groupId, this.docId, this.data);
}

class DeleteInstallment extends LoanEvent {
  final String groupId;
  final String docId;
  DeleteInstallment(this.groupId, this.docId);
}

class DeleteRepayment extends LoanEvent {
  final String groupId;
  final String docId;
  DeleteRepayment(this.groupId, this.docId);
}
