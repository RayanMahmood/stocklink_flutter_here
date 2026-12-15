import 'package:flutter_test/flutter_test.dart';
import 'package:stocklink/models/app_user.dart';

void main() {
  group('Firebase Authentication & AppUser Serialization Tests', () {
    test('AppUser model handles user profile roles and approval statuses', () {
      const user = AppUser(
        uid: 'user_123',
        email: 'test@stocklink.com',
        displayName: 'Test Retailer',
        role: 'shopkeeper',
        businessName: 'Apex Electronics',
        phone: '+923001234567',
        approvalStatus: 'approved',
        profilePhotoUrl: 'https://example.org/avatar.jpg',
        form29Url: 'https://example.org/form29.jpg',
        pswWebocUrl: 'https://example.org/psw.jpg',
        companyLogoUrl:
            'https://res.cloudinary.com/r9mtsbrz/image/upload/v1/logo.png',
      );

      final map = user.toMap();
      expect(map['email'], equals('test@stocklink.com'));
      expect(map['role'], equals('shopkeeper'));
      expect(map['approvalStatus'], equals('approved'));
      expect(map['companyLogoUrl'], contains('cloudinary.com/r9mtsbrz'));

      final reconstructed = AppUser.fromMap('user_123', map);
      expect(reconstructed.profilePhotoUrl, user.profilePhotoUrl);
      expect(reconstructed.form29Url, user.form29Url);
      expect(reconstructed.pswWebocUrl, user.pswWebocUrl);
      expect(reconstructed.uid, equals('user_123'));
      expect(reconstructed.displayName, equals('Test Retailer'));
      expect(reconstructed.role, equals('shopkeeper'));
      expect(reconstructed.approvalStatus, equals('approved'));
    });

    test('Verify business approval status logic for all 5 roles', () {
      const companyUser = AppUser(
        uid: 'c_01',
        email: 'company@stocklink.com',
        displayName: 'National Hardware',
        role: 'company',
        businessName: 'National Hardware Ltd',
        phone: '+923001111111',
        approvalStatus: 'pending',
      );

      const wholesalerUser = AppUser(
        uid: 'w_01',
        email: 'wholesaler@stocklink.com',
        displayName: 'Apex Wholesalers',
        role: 'wholesaler',
        businessName: 'Apex Wholesalers Ltd',
        phone: '+923002222222',
        approvalStatus: 'approved',
      );

      const shopkeeperUser = AppUser(
        uid: 's_01',
        email: 'shop@stocklink.com',
        displayName: 'Corner Shop',
        role: 'shopkeeper',
        businessName: 'Corner Shop Store',
        phone: '+923003333333',
        approvalStatus: 'approved',
      );

      const transporterUser = AppUser(
        uid: 't_01',
        email: 'driver@stocklink.com',
        displayName: 'Kamran Khan',
        role: 'transporter',
        businessName: 'Kamran Transport Services',
        phone: '+923004444444',
        approvalStatus: 'approved',
      );

      const adminUser = AppUser(
        uid: 'a_01',
        email: 'admin@stocklink.com',
        displayName: 'Platform Administrator',
        role: 'admin',
        businessName: 'StockLink Admin',
        phone: '+923005555555',
        approvalStatus: 'approved',
      );

      expect(companyUser.isApproved, isFalse);
      expect(wholesalerUser.isApproved, isTrue);
      expect(shopkeeperUser.isApproved, isTrue);
      expect(transporterUser.isApproved, isTrue);
      expect(adminUser.isApproved, isTrue);
    });
  });
}
