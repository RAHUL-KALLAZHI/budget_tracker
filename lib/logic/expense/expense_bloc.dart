import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'expense_event.dart';
import 'expense_state.dart';
import '../../data/repositories/expense_repository.dart';

class ExpenseBloc extends Bloc<ExpenseEvent, ExpenseState> {
  final ExpenseRepository expenseRepository;
  StreamSubscription? _expenseSubscription;

  ExpenseBloc(this.expenseRepository) : super(ExpenseLoading()) {
    on<UpdateExpense>(_onUpdateExpense);
    on<DeleteExpense>(_onDeleteExpense);
    on<StartExpenseStream>((event, emit) async {
      emit(ExpenseLoading());

      await _expenseSubscription?.cancel();
      _expenseSubscription =
          expenseRepository.streamExpenses(event.groupId).listen((expenses) {
        add(ExpensesUpdated(expenses));
      });
    });

    on<StopExpenseStream>((event, emit) async {
      await _expenseSubscription?.cancel();
      _expenseSubscription = null;
      emit(ExpenseLoaded([]));
    });

    on<ExpensesUpdated>((event, emit) {
      emit(ExpenseLoaded(event.expenses));
    });

    on<AddExpense>((event, emit) async {
      try {
        await expenseRepository.addExpense(
            event.groupId, event.expense, event.date);
        // No need to reload manually — stream auto-updates
      } catch (e) {
        emit(ExpenseError(e.toString()));
      }
    });
  }

  @override
  Future<void> close() {
    _expenseSubscription?.cancel();
    return super.close();
  }

  FutureOr<void> _onUpdateExpense(
      UpdateExpense event, Emitter<ExpenseState> emit) async {
    try {
      await expenseRepository.updateExpense(
          event.groupId, event.expenseId, event.updatedExpense);
      // No need to reload manually — stream auto-updates
    } catch (e) {
      emit(ExpenseError(e.toString()));
    }
  }

  FutureOr<void> _onDeleteExpense(
      DeleteExpense event, Emitter<ExpenseState> emit) async {
    try {
      await expenseRepository.deleteExpense(event.groupId, event.expenseId);
      // No need to reload manually — stream auto-updates
    } catch (e) {
      emit(ExpenseError(e.toString()));
    }
  }
}
