import 'package:equatable/equatable.dart';

class UserState extends Equatable {
  const UserState();

  @override
  List<Object?> get props => [];
}

class UserInitial extends UserState {}

class UserLoading extends UserState {}

class UserLoaded extends UserState {
  final String name;
  final String email;
  final String? photoUrl;

  const UserLoaded({
    required this.name,
    required this.email,
    this.photoUrl,
  });

  @override
  List<Object?> get props => [name, email, photoUrl];
}

class UserError extends UserState {
  final String message;
  const UserError(this.message);

  @override
  List<Object?> get props => [message];
}
