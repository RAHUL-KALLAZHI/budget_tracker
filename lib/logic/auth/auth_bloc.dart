import 'package:flutter_bloc/flutter_bloc.dart';
import 'auth_event.dart';
import 'auth_state.dart';
import '../../data/repositories/auth_repository.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository repository;

  AuthBloc(this.repository) : super(AuthInitial()) {
    on<SignInWithGoogleEvent>((event, emit) async {
      emit(AuthLoading());
      try {
        final userCredential = await repository.signInWithGoogle();
        emit(Authenticated(userCredential.user!));
      } catch (e) {
        print("SignInWithGoogleEvent error: $e");
        emit(AuthError(e.toString()));
      }
    });

    on<SignOutEvent>((event, emit) async {
      await repository.signOut();
      emit(Unauthenticated());
    });
  }
}
