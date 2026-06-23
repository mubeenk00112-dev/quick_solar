import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/user_model.dart';
import '../../domain/entities/user_entity.dart';
import '../../../../core/constants/app_constants.dart';

abstract class AuthRemoteDataSource {
  Stream<User?> get authStateChanges;
  Future<UserModel> signInWithEmailPassword(String email, String password);
  Future<UserModel> registerWithEmailPassword({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required UserRole role,
  });
  Future<void> signOut();
  Future<void> sendPasswordResetEmail(String email);
  Future<UserModel> getCurrentUser();
  Future<UserModel> updateProfile(String uid, Map<String, dynamic> data);
  Future<String> uploadProfileImage(String uid, String imagePath);
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  AuthRemoteDataSourceImpl({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
    required FirebaseStorage storage,
  }) : _auth = auth,
       _firestore = firestore,
       _storage = storage;

  @override
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  @override
  Future<UserModel> signInWithEmailPassword(
    String email,
    String password,
  ) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final doc =
        await _firestore
            .collection(AppConstants.usersCollection)
            .doc(credential.user!.uid)
            .get();
    if (!doc.exists) throw Exception('User data not found');
    return UserModel.fromFirestore(doc);
  }

  @override
  Future<UserModel> registerWithEmailPassword({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required UserRole role,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await credential.user!.updateDisplayName(fullName);

    final user = UserModel(
      uid: credential.user!.uid,
      email: email,
      fullName: fullName,
      phone: phone,
      role: role,
      isVerified: false,
      createdAt: DateTime.now(),
    );

    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(credential.user!.uid)
        .set(user.toFirestore());

    return user;
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> sendPasswordResetEmail(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  @override
  Future<UserModel> getCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('No authenticated user');
    final doc =
        await _firestore
            .collection(AppConstants.usersCollection)
            .doc(user.uid)
            .get();
    if (!doc.exists) throw Exception('User data not found');
    return UserModel.fromFirestore(doc);
  }

  @override
  Future<UserModel> updateProfile(String uid, Map<String, dynamic> data) async {
    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .update(data);
    final doc =
        await _firestore
            .collection(AppConstants.usersCollection)
            .doc(uid)
            .get();
    return UserModel.fromFirestore(doc);
  }

  @override
  Future<String> uploadProfileImage(String uid, String imagePath) async {
    if (AppConstants.cloudinaryCloudName == 'YOUR_CLOUD_NAME') {
      throw Exception(
        'Cloudinary Cloud Name is not configured. Please add it to app_constants.dart',
      );
    }

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/${AppConstants.cloudinaryCloudName}/image/upload',
    );
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = AppConstants.cloudinaryUploadPreset;

    if (kIsWeb) {
      final bytes = await http.readBytes(Uri.parse(imagePath));
      request.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: 'profile_pic_$uid.jpg'),
      );
    } else {
      request.files.add(await http.MultipartFile.fromPath('file', imagePath));
    }

    final response = await request.send();
    final responseData = await response.stream.toBytes();
    final responseString = String.fromCharCodes(responseData);
    final jsonMap = json.decode(responseString);

    if (response.statusCode == 200) {
      return jsonMap['secure_url'];
    } else {
      throw Exception(
        jsonMap['error']?['message'] ?? 'Failed to upload image to Cloudinary',
      );
    }
  }
}
