import 'package:equatable/equatable.dart';

// Ye base class hai tamaam errors/failures ke liye.
// Jab bhi koi error ata hai tou wo is class ki hi koi na koi shakal (child class) hota hai.
abstract class Failure extends Equatable {
  final String message; // Error ka aam feham message jo user ko dikhaya ja sake
  const Failure(this.message);
  
  @override
  List<Object> get props => [message];
}

// Server (Firebase/Backend) ki taraf se aane wale errors (jaise server down hona)
class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Server error occurred']);
}

// Internet connection na hone ya network ka masla aane pe ye error ata hai
class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'No internet connection']);
}

// Login, Sign up, ya user permissions ka masla (Ghalat password waghera)
class AuthFailure extends Failure {
  const AuthFailure([super.message = 'Authentication failed']);
}

// Jab koi data (jaise koi quotation ya product) database mein na milay
class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'Resource not found']);
}

// Jab user ko kisi cheez ki ijazat na ho (maslan Client Vendor ka dashboard kholay)
class PermissionFailure extends Failure {
  const PermissionFailure([super.message = 'Permission denied']);
}

// Mobile ki local memory (Cache) mein data save ya load karne mein masla
class CacheFailure extends Failure {
  const CacheFailure([super.message = 'Cache error occurred']);
}

// Jab user form mein ghalat data daale (jaise email ki bajaye kuch aur likh de)
class ValidationFailure extends Failure {
  const ValidationFailure([super.message = 'Validation failed']);
}

// Mobile ki memory ya file storage (Firebase Storage) mein tasweer waghera save karne ka masla
class StorageFailure extends Failure {
  const StorageFailure([super.message = 'Storage error occurred']);
}
