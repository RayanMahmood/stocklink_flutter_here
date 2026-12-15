import '../models/location_result.dart';
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../core/app_constants.dart';
import '../models/app_user.dart';
import 'cloudinary_service.dart';
import 'local_db_service.dart';

class AuthService {
  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    CloudinaryService? cloudinary,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance,
        _cloudinary = cloudinary ?? CloudinaryService.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final CloudinaryService _cloudinary;

  AppUser? _cachedProfile;

  // The signed-in StockLink profile.
  AppUser? get currentUser => _cachedProfile;

  // Upload verification document & logo images to Cloudinary (Primary) or Firebase Storage (Fallback)
  Future<String> uploadDocumentImage(
      XFile image, String userId, String docType) async {
    try {
      final Uint8List imageBytes = await image.readAsBytes();
      if (imageBytes.isEmpty) return '';

      // Try Cloudinary as primary storage
      if (AppConstants.useCloudinaryAsPrimary && _cloudinary.isConfigured) {
        try {
          final res = await _cloudinary.uploadXFile(
            image,
            folder: '${AppConstants.cloudinaryFolder}/user_documents/$userId',
            fileName: '${docType}_${DateTime.now().millisecondsSinceEpoch}',
          );
          if (res.isSuccess && res.downloadUrl.isNotEmpty) {

            return res.downloadUrl;
          } else {
            debugPrint(
                'Cloudinary upload warning ($docType): ${res.errorMessage}. Falling back to Firebase Storage.');
          }
        } catch (e) {
          debugPrint('Cloudinary exception ($docType): $e. Falling back to Firebase Storage.');
        }
      }

      final extension = image.name.contains('.')
          ? image.name.split('.').last.toLowerCase()
          : 'jpg';

      final contentType = switch (extension) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/jpeg',
      };

      final fileName =
          '${docType}_${DateTime.now().millisecondsSinceEpoch}.$extension';
      final storageRef =
          _storage.ref().child('user_documents/$userId/$fileName');

      await storageRef.putData(
        imageBytes,
        SettableMetadata(contentType: contentType),
      );

      return await storageRef.getDownloadURL();
    } catch (e) {
      // Return empty if storage unavailable
      return '';
    }
  }

  // Listen for Firebase sign-in and sign-out changes.
  Stream<AppUser?> authChanges() async* {
    await for (final firebaseUser in _auth.authStateChanges()) {
      if (firebaseUser == null) {
        _cachedProfile = null;
        yield null;
        continue;
      }

      try {
        _cachedProfile = await loadProfile(firebaseUser.uid);
        yield _cachedProfile;
      } catch (_) {
        rethrow;
      }
    }
  }

  // Watch a user profile in real-time.
  Stream<AppUser?> watchUserProfile(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) return null;
      _cachedProfile = AppUser.fromMap(snapshot.id, snapshot.data()!);
      LocalDbService().cacheUser(_cachedProfile!);
      return _cachedProfile;
    });
  }

  // Load a profile from Firestore.
  Future<AppUser?> loadProfile(String uid) async {
    try {
      final snapshot = await _firestore.collection('users').doc(uid).get();

      if (!snapshot.exists) {
        _cachedProfile = null;
        return null;
      }

      final data = snapshot.data();
      if (data == null) {
        _cachedProfile = null;
        return null;
      }

      _cachedProfile = AppUser.fromMap(uid, data);
      await LocalDbService().cacheUser(_cachedProfile!);
      return _cachedProfile;
    } catch (e) {
      // Fallback to local SQL cache if offline
      final cachedUsers = await LocalDbService().getCachedUsers();
      final match = cachedUsers.where((u) => u.uid == uid).firstOrNull;
      if (match != null) {
        _cachedProfile = match;
        return match;
      }
      rethrow;
    }
  }

  // Stream all pending business registrations for Admin approval.
  Stream<List<AppUser>> watchPendingUsers() {
    return _firestore
        .collection('users')
        .where('approvalStatus', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) {
      final users = snapshot.docs
          .map((doc) => AppUser.fromMap(doc.id, doc.data()))
          .toList();
      for (final user in users) {
        LocalDbService().cacheUser(user);
      }
      return users;
    });
  }

  // Stream all registered users for Admin management.
  Stream<List<AppUser>> watchAllUsers() {
    return _firestore.collection('users').snapshots().map((snapshot) {
      final users = snapshot.docs
          .map((doc) => AppUser.fromMap(doc.id, doc.data()))
          .toList();
      for (final user in users) {
        LocalDbService().cacheUser(user);
      }
      return users;
    });
  }

  // Update business user approval status (e.g. 'approved' or 'rejected').
  Future<void> updateUserApproval(String uid, String status) async {
    final docRef = _firestore.collection('users').doc(uid);
    await docRef.set({
      'approvalStatus': status.trim().toLowerCase(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    try {
      final profile = await loadProfile(uid);
      if (profile != null) {
        await LocalDbService().cacheUser(profile);
      }
    } catch (_) {}
  }

  // Update business user approval status and rejection reason.
  Future<void> updateUserApprovalWithReason(
      String uid, String status, String rejectionReason) async {
    final docRef = _firestore.collection('users').doc(uid);
    await docRef.set({
      'approvalStatus': status.trim().toLowerCase(),
      'rejectionReason': rejectionReason.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    try {
      final profile = await loadProfile(uid);
      if (profile != null) {
        await LocalDbService().cacheUser(profile);
      }
    } catch (_) {}
  }

  // Update both role and approval status of a user (e.g., promote user to admin).
  Future<void> updateUserRoleAndApproval(
    String uid,
    String newRole,
    String newStatus,
  ) async {
    final docRef = _firestore.collection('users').doc(uid);
    await docRef.set({
      'role': newRole.trim().toLowerCase(),
      'approvalStatus': newStatus.trim().toLowerCase(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    try {
      final profile = await loadProfile(uid);
      if (profile != null) {
        await LocalDbService().cacheUser(profile);
      }
    } catch (_) {}
  }

  // Update full user details by Admin.
  Future<void> updateUserDetails({
    required String uid,
    required String displayName,
    required String businessName,
    required String phone,
    required String city,
    required String role,
    String? updatedAddress,
  }) async {
    final docRef = _firestore.collection('users').doc(uid);
    await docRef.set({
      'displayName': displayName.trim(),
      'businessName': businessName.trim(),
      'phone': phone.trim(),
      'city': city.trim(),
      'role': role.trim().toLowerCase(),
      if (updatedAddress != null) ...{
        'address': updatedAddress.trim(),
        'latitude': 0.0,
        'longitude': 0.0,
      },
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    try {
      final profile = await loadProfile(uid);
      if (profile != null) {
        await LocalDbService().cacheUser(profile);
      }
    } catch (_) {}
  }

  // Full Account Update by Admin (Name, Business Name, Phone, Role, Approval Status).
  Future<void> updateUserProfileByAdmin({
    required String uid,
    required String displayName,
    required String businessName,
    required String phone,
    required String role,
    required String approvalStatus,
  }) async {
    final docRef = _firestore.collection('users').doc(uid);
    await docRef.set({
      'displayName': displayName.trim(),
      'businessName': businessName.trim(),
      'phone': phone.trim(),
      'role': role.trim().toLowerCase(),
      'approvalStatus': approvalStatus.trim().toLowerCase(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    try {
      final profile = await loadProfile(uid);
      if (profile != null) {
        await LocalDbService().cacheUser(profile);
      }
    } catch (_) {}
  }

  Future<void> updateProfilePhoto(String uid, XFile image) async {
    if (_auth.currentUser?.uid != uid) {
      throw StateError('Sign in to update your profile photo.');
    }
    final length = await image.length();
    if (length == 0 || length >= 10 * 1024 * 1024) {
      throw const FormatException('Select an image smaller than 10 MB.');
    }
    final url = await uploadDocumentImage(image, uid, 'profile_photo');
    if (_auth.currentUser?.uid != uid) {
      throw StateError('Account changed during upload.');
    }
    if (url.isEmpty) throw StateError('The image upload failed.');
    await _firestore.collection('users').doc(uid).update({
      'profilePhotoUrl': url,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
  // Delete/Revoke a user account record permanently by Admin.
  Future<void> deleteUserAccountByAdmin(String uid) async {
    await _firestore.collection('users').doc(uid).delete();
    await LocalDbService().removeCachedUser(uid);
  }

  Future<void> deleteUserByAdmin(String uid) async =>
      deleteUserAccountByAdmin(uid);

  // Register a new account with Firebase Authentication & Company Logo & Document Uploads
  Future<void> register({
    required String email,
    required String password,
    required String displayName,
    required String role,
    required String businessName,
    required String phone,
    LocationResult? location,
    String companyDocumentUrl = '',
    String vehicleNumber = '',
    String vehicleModel = '',
    String vehicleDocumentUrl = '',
    XFile? companyLogoImage,
    XFile? shopImage,
    XFile? cnicFrontImage,
    XFile? cnicBackImage,
    XFile? drivingLicenseImage,
    XFile? vehicleImage,
    XFile? tradeLicenseImage,
    XFile? taxDocImage,
    XFile? secpDocImage,
    XFile? bankIbanImage,
    XFile? form29Image,
    XFile? pswWebocImage,
    XFile? fbrCertImage,
    XFile? vehicleRegImage,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedName = displayName.trim();
    final normalizedRole = role.trim().toLowerCase();

    if (normalizedRole == 'admin') {
      throw Exception(
        'Administrator accounts cannot be registered here.',
      );
    }

    if (normalizedEmail.isEmpty ||
        !normalizedEmail.contains('@') ||
        normalizedName.isEmpty ||
        businessName.trim().isEmpty ||
        phone.trim().isEmpty) {
      throw Exception('Please complete all required fields.');
    }

    if (password.length < 6) {
      throw Exception('Password must contain at least 6 characters.');
    }

    final credential = await _auth.createUserWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );

    final firebaseUser = credential.user;

    if (firebaseUser == null) {
      throw Exception('Firebase did not return the new account.');
    }

    try {
      await firebaseUser.updateDisplayName(normalizedName);

      const initialApprovalStatus = 'pending';

      // Upload company logo & role-specific verification document images
      String companyLogoUrl = '';
      String shopImageUrl = '';
      String cnicFrontUrl = '';
      String cnicBackUrl = '';
      String drivingLicenseUrl = '';
      String vehicleImageUrl = '';
      String tradeLicenseUrl = '';
      String taxDocUrl = '';

      if (companyLogoImage != null) {
        companyLogoUrl = await uploadDocumentImage(
            companyLogoImage, firebaseUser.uid, 'company_logo');
      }
      if (shopImage != null) {
        shopImageUrl =
            await uploadDocumentImage(shopImage, firebaseUser.uid, 'shop');
      }
      if (cnicFrontImage != null) {
        cnicFrontUrl = await uploadDocumentImage(
            cnicFrontImage, firebaseUser.uid, 'cnic_front');
      }
      if (cnicBackImage != null) {
        cnicBackUrl = await uploadDocumentImage(
            cnicBackImage, firebaseUser.uid, 'cnic_back');
      }
      if (drivingLicenseImage != null) {
        drivingLicenseUrl = await uploadDocumentImage(
            drivingLicenseImage, firebaseUser.uid, 'license');
      }
      if (vehicleImage != null) {
        vehicleImageUrl = await uploadDocumentImage(
            vehicleImage, firebaseUser.uid, 'vehicle');
      }
      if (tradeLicenseImage != null) {
        tradeLicenseUrl = await uploadDocumentImage(
            tradeLicenseImage, firebaseUser.uid, 'trade_license');
      }
      if (secpDocImage != null) {
        tradeLicenseUrl = await uploadDocumentImage(
            secpDocImage, firebaseUser.uid, 'secp_doc');
      }
      if (taxDocImage != null) {
        taxDocUrl =
            await uploadDocumentImage(taxDocImage, firebaseUser.uid, 'tax_doc');
      }
      if (bankIbanImage != null) {
        taxDocUrl = await uploadDocumentImage(
            bankIbanImage, firebaseUser.uid, 'bank_iban');
      }
      if (fbrCertImage != null) {
        companyDocumentUrl = await uploadDocumentImage(
            fbrCertImage, firebaseUser.uid, 'fbr_cert');
      }
      if (vehicleRegImage != null) {
        vehicleDocumentUrl = await uploadDocumentImage(
            vehicleRegImage, firebaseUser.uid, 'vehicle_reg');
      }

      final profileData = <String, dynamic>{
        'uid': firebaseUser.uid,
        'email': normalizedEmail,
        'displayName': normalizedName,
        'role': normalizedRole,
        'businessName': businessName.trim(),
        'phone': phone.trim(),
        'approvalStatus': initialApprovalStatus,
        'address': location?.address.trim() ?? '',
        'city': location?.city.trim() ?? '',
        'latitude': location?.latitude ?? 0.0,
        'longitude': location?.longitude ?? 0.0,
        'companyDocumentUrl': companyDocumentUrl,
        'vehicleNumber': vehicleNumber,
        'vehicleModel': vehicleModel,
        'vehicleDocumentUrl': vehicleDocumentUrl,
        'companyLogoUrl': companyLogoUrl,
        if (form29Image != null)
          'form29Url': await uploadDocumentImage(form29Image, firebaseUser.uid, 'form_29'),
        if (pswWebocImage != null)
          'pswWebocUrl': await uploadDocumentImage(pswWebocImage, firebaseUser.uid, 'psw_weboc'),
        'shopImageUrl': shopImageUrl,
        'cnicFrontUrl': cnicFrontUrl,
        'cnicBackUrl': cnicBackUrl,
        'drivingLicenseUrl': drivingLicenseUrl,
        'vehicleImageUrl': vehicleImageUrl,
        'tradeLicenseUrl': tradeLicenseUrl,
        'taxDocUrl': taxDocUrl,
        'createdAt': FieldValue.serverTimestamp(),
      };

      await _firestore
          .collection('users')
          .doc(firebaseUser.uid)
          .set(profileData, SetOptions(merge: true));

      _cachedProfile = await loadProfile(firebaseUser.uid);

      if (_cachedProfile == null) {
        throw Exception(
          'The account was created, but its profile could not be loaded.',
        );
      }
    } catch (_) {
      rethrow;
    }
  }

  // Sign in an existing Firebase account.
  Future<void> signIn(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final firebaseUser = credential.user;

    if (firebaseUser == null) {
      throw Exception('Firebase could not sign in this account.');
    }

    final loadedProfile = await loadProfile(firebaseUser.uid);
    if (loadedProfile == null) {
      await _auth.signOut();
      throw StateError('Account profile unavailable. Contact an administrator.');
    }
    _cachedProfile = loadedProfile;
  }

  // Send a password-reset email.
  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(
      email: email.trim(),
    );
  }

  // Sign out the current account.
  Future<void> signOut() async {
    _cachedProfile = null;
    await _auth.signOut();
  }

  void dispose() {
    // Do not close Firebase's shared streams.
  }
}
