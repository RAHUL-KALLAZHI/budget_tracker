import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'user_event.dart';
import 'user_state.dart';

class UserBloc extends Bloc<UserEvent, UserState> {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  UserBloc() : super(UserInitial()) {
    on<LoadUserProfile>(_onLoadUserProfile);
  }

  Future<void> _onLoadUserProfile(
      LoadUserProfile event, Emitter<UserState> emit) async {
    try {
      emit(UserLoading());
      final user = _auth.currentUser;
      if (user == null) {
        emit(const UserError("No authenticated user"));
        return;
      }

      emit(UserLoaded(
        name: user.displayName ?? "Unknown User",
        email: user.email ?? "No Email",
        photoUrl: user.photoURL,
      ));
    } catch (e) {
      emit(UserError(e.toString()));
    }
  }
}
