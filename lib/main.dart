import 'package:budget_tracker/logic/expense/expense_bloc.dart';
import 'package:budget_tracker/logic/loan/loan_bloc.dart';
import 'package:budget_tracker/presentation/widgets/auth_wrapper.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/expense_repository.dart';
import 'data/repositories/loan_repository.dart';
import 'firebase_options.dart';
import 'logic/auth/auth_bloc.dart';
import 'logic/auth/auth_event.dart';
import 'logic/user/user_bloc.dart';
import 'presentation/screens/dashboard_screen.dart';
import 'presentation/screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    final firestore = FirebaseFirestore.instance;
    final authRepo = AuthRepository();
    final expenseRepository = ExpenseRepository(firestore);
    final loanRepository = LoanRepository(firestore);
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => AuthBloc(authRepo)..add(CheckAuthStatusEvent()),
        ),
        BlocProvider(create: (_) => ExpenseBloc(expenseRepository)),
        BlocProvider(create: (_) => LoanBloc(loanRepository)),
        BlocProvider(create: (_) => UserBloc()),
      ],
      child: MaterialApp(
        title: 'Budget Home',
        theme: ThemeData(primarySwatch: Colors.blue),
        home: const AuthWrapper(),
      ),
    );
  }
}
