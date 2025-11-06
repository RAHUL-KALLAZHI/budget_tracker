abstract class LoanState {
  final List<Map<String, dynamic>> installments;
  final List<Map<String, dynamic>> repayments;

  LoanState({this.installments = const [], this.repayments = const []});
}

class LoanLoading extends LoanState {}

class LoanLoaded extends LoanState {
  LoanLoaded(
      {List<Map<String, dynamic>> installments = const [],
      List<Map<String, dynamic>> repayments = const []})
      : super(installments: installments, repayments: repayments);
}

class LoanError extends LoanState {
  final String message;
  LoanError(this.message);
}
