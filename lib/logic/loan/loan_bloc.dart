import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'loan_event.dart';
import 'loan_state.dart';
import '../../data/repositories/loan_repository.dart';

class LoanBloc extends Bloc<LoanEvent, LoanState> {
  final LoanRepository loanRepository;
  StreamSubscription? _loanSub;
  final Map<String, StreamSubscription> _repaymentSubs = {};
  final Map<String, StreamSubscription> _installmentSubs = {};

  LoanBloc(this.loanRepository) : super(LoanLoading()) {
    on<StartInstallmentStream>(_onInstallmentStream);
    on<StartRepaymentStream>(_onRepaymentStream);
    on<AddInstallment>(_onAddInstallment);
    on<AddRepayment>(_onAddRepayment);
    on<UpdateInstallment>((event, emit) async {
      await loanRepository.updateInstallment(
          event.groupId, event.docId, event.data);
    });

    on<UpdateRepayment>((event, emit) async {
      await loanRepository.updateRepayment(
          event.groupId, event.docId, event.data);
    });

    on<DeleteInstallment>((event, emit) async {
      await loanRepository.deleteInstallment(event.groupId, event.docId);
    });

    on<DeleteRepayment>((event, emit) async {
      await loanRepository.deleteRepayment(event.groupId, event.docId);
    });
  }

  @override
  Future<void> close() {
    _loanSub?.cancel();
    for (final sub in _repaymentSubs.values) {
      sub.cancel();
    }
    for (final sub in _installmentSubs.values) {
      sub.cancel();
    }
    return super.close();
  }

  Future<void> _onInstallmentStream(
      StartInstallmentStream event, Emitter<LoanState> emit) async {
    emit(LoanLoading());
    await emit.forEach(
      loanRepository.streamInstallmentsExact(event.groupId),
      onData: (installments) => LoanLoaded(
        installments: installments,
        repayments: state.repayments,
      ),
      onError: (_, __) => LoanError("Failed to load installments"),
    );
  }

  Future<void> _onRepaymentStream(
      StartRepaymentStream event, Emitter<LoanState> emit) async {
    emit(LoanLoading());
    await emit.forEach(
      loanRepository.streamRepayments(event.groupId),
      onData: (repayments) => LoanLoaded(
        installments: state.installments,
        repayments: repayments,
      ),
      onError: (_, __) => LoanError("Failed to load repayments"),
    );
  }

  Future<void> _onAddInstallment(
      AddInstallment event, Emitter<LoanState> emit) async {
    await loanRepository.addInstallment(event.groupId, event.data);
  }

  Future<void> _onAddRepayment(
      AddRepayment event, Emitter<LoanState> emit) async {
    await loanRepository.addRepayment(event.groupId, event.data);
  }
}
