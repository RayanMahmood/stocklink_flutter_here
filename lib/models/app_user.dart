class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.role,
    required this.approvalStatus,
    this.businessName = '',
    this.phone = '',
    this.city = 'Islamabad',
    this.address = '',
    this.latitude = 0.0,
    this.longitude = 0.0,
    this.demeritPoints = 0,
    this.rejectionReason = '',
    this.approvedBy = '',
    this.rejectedBy = '',
    this.companyDocumentUrl = '',
    this.vehicleNumber = '',
    this.vehicleModel = '',
    this.vehicleDocumentUrl = '',
    this.shopImageUrl = '',
    this.cnicFrontUrl = '',
    this.cnicBackUrl = '',
    this.drivingLicenseUrl = '',
    this.vehicleImageUrl = '',
    this.tradeLicenseUrl = '',
    this.taxDocUrl = '',
    this.companyLogoUrl = '',
    this.form29Url = '',
    this.pswWebocUrl = '',
    this.profilePhotoUrl = '',
  });

  final String uid;
  final String email;
  final String displayName;
  final String role;
  final String approvalStatus;
  final String businessName;
  final String phone;
  final String city;
  final String address;
  final double latitude;
  final double longitude;
  final int demeritPoints;
  final String rejectionReason;
  final String approvedBy;
  final String rejectedBy;
  final String companyDocumentUrl;
  final String vehicleNumber;
  final String vehicleModel;
  final String vehicleDocumentUrl;

  // Role-Specific Document & Logo Image URLs
  final String shopImageUrl;
  final String cnicFrontUrl;
  final String cnicBackUrl;
  final String drivingLicenseUrl;
  final String vehicleImageUrl;
  final String tradeLicenseUrl;
  final String taxDocUrl;
  final String companyLogoUrl;
  final String form29Url;
  final String pswWebocUrl;
  final String profilePhotoUrl;

  bool get isApproved => role == 'admin' || approvalStatus == 'approved';
  bool get isBanned => approvalStatus == 'banned';
  bool get isBanEligible => demeritPoints >= 5;

  String get demeritRiskLevel {
    if (isBanned) return 'BANNED';
    if (demeritPoints >= 5) return 'CRITICAL (BAN WARNING)';
    if (demeritPoints >= 3) return 'MODERATE RISK';
    if (demeritPoints >= 1) return 'LOW RISK';
    return 'GOOD STANDING';
  }

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) => AppUser(
        uid: uid,
        email: map['email'] as String? ?? '',
        displayName: map['displayName'] as String? ?? '',
        role: (map['role'] as String? ?? 'shopkeeper').trim().toLowerCase(),
        approvalStatus: (map['approvalStatus'] as String? ?? 'pending')
            .trim()
            .toLowerCase(),
        businessName: map['businessName'] as String? ?? '',
        phone: map['phone'] as String? ?? '',
        city: map['city'] as String? ?? 'Islamabad',
        address: map['address'] as String? ?? '',
        latitude: (map['latitude'] as num? ?? 0.0).toDouble(),
        longitude: (map['longitude'] as num? ?? 0.0).toDouble(),
        demeritPoints: (map['demeritPoints'] as num? ?? 0).toInt(),
        rejectionReason: map['rejectionReason'] as String? ?? '',
        approvedBy: map['approvedBy'] as String? ?? '',
        rejectedBy: map['rejectedBy'] as String? ?? '',
        companyDocumentUrl: map['companyDocumentUrl'] as String? ?? '',
        vehicleNumber: map['vehicleNumber'] as String? ?? '',
        vehicleModel: map['vehicleModel'] as String? ?? '',
        vehicleDocumentUrl: map['vehicleDocumentUrl'] as String? ?? '',
        shopImageUrl: map['shopImageUrl'] as String? ?? '',
        cnicFrontUrl: map['cnicFrontUrl'] as String? ?? '',
        cnicBackUrl: map['cnicBackUrl'] as String? ?? '',
        drivingLicenseUrl: map['drivingLicenseUrl'] as String? ?? '',
        vehicleImageUrl: map['vehicleImageUrl'] as String? ?? '',
        tradeLicenseUrl: map['tradeLicenseUrl'] as String? ?? '',
        taxDocUrl: map['taxDocUrl'] as String? ?? '',
        companyLogoUrl: map['companyLogoUrl'] as String? ?? '',
        form29Url: map['form29Url'] as String? ?? '',
        pswWebocUrl: map['pswWebocUrl'] as String? ?? '',
        profilePhotoUrl: map['profilePhotoUrl'] as String? ?? '',
      );

  Map<String, dynamic> toMap() => {
        'email': email,
        'displayName': displayName,
        'role': role.trim().toLowerCase(),
        'approvalStatus': approvalStatus.trim().toLowerCase(),
        'businessName': businessName,
        'phone': phone,
        'city': city,
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
        'demeritPoints': demeritPoints,
        'rejectionReason': rejectionReason,
        'approvedBy': approvedBy,
        'rejectedBy': rejectedBy,
        'companyDocumentUrl': companyDocumentUrl,
        'vehicleNumber': vehicleNumber,
        'vehicleModel': vehicleModel,
        'vehicleDocumentUrl': vehicleDocumentUrl,
        'shopImageUrl': shopImageUrl,
        'cnicFrontUrl': cnicFrontUrl,
        'cnicBackUrl': cnicBackUrl,
        'drivingLicenseUrl': drivingLicenseUrl,
        'vehicleImageUrl': vehicleImageUrl,
        'tradeLicenseUrl': tradeLicenseUrl,
        'taxDocUrl': taxDocUrl,
        'companyLogoUrl': companyLogoUrl,
        'form29Url': form29Url,
        'pswWebocUrl': pswWebocUrl,
        'profilePhotoUrl': profilePhotoUrl,
      };
}
