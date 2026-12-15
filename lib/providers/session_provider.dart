import '../models/location_result.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';

class SessionProvider extends ChangeNotifier {
  final AuthService _auth = AuthService();

  StreamSubscription<AppUser?>? _authSubscription;
  StreamSubscription<AppUser?>? _profileSubscription;

  AppUser? profile;
  AppUser? firebaseUser;

  bool loading = true;
  String? error;

  SessionProvider() {
    _authSubscription = _auth.authChanges().listen(
      (user) async {
        try {
          error = null;
          firebaseUser = user;

          _profileSubscription?.cancel();

          if (user == null) {
            profile = null;
            loading = false;
            notifyListeners();
          } else {
            // Subscribe to real-time profile updates (e.g. approval status changes by Admin)
            _profileSubscription = _auth.watchUserProfile(user.uid).listen(
              (updatedProfile) {
                profile = updatedProfile;
                loading = false;
                if (updatedProfile != null) {
                  NotificationService.instance.syncFcmToken(updatedProfile.uid);
                  NotificationService.instance.startOrderNotificationsListener(updatedProfile);
                }
                notifyListeners();
              },
              onError: (e) {
                error = e.toString();
                loading = false;
                notifyListeners();
              },
            );
          }
        } catch (e) {
          error = e.toString();
          profile = null;
          loading = false;
          notifyListeners();
        }
      },
      onError: (Object e) {
        error = e.toString();
        loading = false;
        notifyListeners();
      },
    );
  }

  // Sign in an existing user.
  Future<void> signIn(
    String email,
    String password,
  ) async {
    loading = true;
    error = null;
    notifyListeners();

    try {
      await _auth.signIn(email, password);
      final user = _auth.currentUser;
      firebaseUser = user;
      if (user != null) {
        profile = await _auth.loadProfile(user.uid);
      } else {
        profile = null;
      }
    } catch (e) {
      error = e.toString();
      rethrow;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  // Register a new user with company logo & document photo uploads.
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
    loading = true;
    error = null;
    notifyListeners();

    try {
      await _auth.register(
        email: email,
        password: password,
        displayName: displayName,
        role: role,
        businessName: businessName,
        phone: phone,
        location: location,
        companyDocumentUrl: companyDocumentUrl,
        vehicleNumber: vehicleNumber,
        vehicleModel: vehicleModel,
        vehicleDocumentUrl: vehicleDocumentUrl,
        companyLogoImage: companyLogoImage,
        shopImage: shopImage,
        cnicFrontImage: cnicFrontImage,
        cnicBackImage: cnicBackImage,
        drivingLicenseImage: drivingLicenseImage,
        vehicleImage: vehicleImage,
        tradeLicenseImage: tradeLicenseImage,
        taxDocImage: taxDocImage,
        secpDocImage: secpDocImage,
        bankIbanImage: bankIbanImage,
        form29Image: form29Image,
        pswWebocImage: pswWebocImage,
        fbrCertImage: fbrCertImage,
        vehicleRegImage: vehicleRegImage,
      );

      final user = _auth.currentUser;
      firebaseUser = user;

      if (user != null) {
        profile = await _auth.loadProfile(user.uid);
      } else {
        profile = null;
      }
    } catch (e) {
      error = e.toString();
      rethrow;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  // Request a password reset.
  Future<void> resetPassword(String email) async {
    error = null;

    try {
      await _auth.sendPasswordReset(email);
    } catch (e) {
      error = e.toString();
      rethrow;
    }
  }

  // Reload the signed-in user's profile.
  Future<void> refreshProfile() async {
    loading = true;
    error = null;
    notifyListeners();

    try {
      final user = _auth.currentUser;
      firebaseUser = user;

      if (user == null) {
        profile = null;
      } else {
        profile = await _auth.loadProfile(user.uid);
      }
    } catch (e) {
      error = e.toString();
      rethrow;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> updateProfilePhoto(String uid, XFile image) =>
      _auth.updateProfilePhoto(uid, image);
  // Sign out the current user.
  Future<void> signOut() async {
    try {
      _profileSubscription?.cancel();
      await NotificationService.instance.clearAccount();
      await _auth.signOut();

      firebaseUser = null;
      profile = null;
      error = null;
    } finally {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _profileSubscription?.cancel();
    _auth.dispose();
    super.dispose();
  }
}
