
enum UserRole {
  shopkeeper,
  wholesaler,
  company,
  transporter,
  admin,
}

extension UserRoleExtension on UserRole {
  String get displayName {
    switch (this) {
      case UserRole.shopkeeper:
        return 'Shopkeeper / Retailer';
      case UserRole.wholesaler:
        return 'Wholesaler';
      case UserRole.company:
        return 'Company / Manufacturer';
      case UserRole.transporter:
        return 'Transporter / Courier';
      case UserRole.admin:
        return 'StockLink Admin';
    }
  }

  String get shortTag {
    switch (this) {
      case UserRole.shopkeeper:
        return 'SHOPKEEPER';
      case UserRole.wholesaler:
        return 'WHOLESALER';
      case UserRole.company:
        return 'COMPANY';
      case UserRole.transporter:
        return 'TRANSPORTER';
      case UserRole.admin:
        return 'ADMIN';
    }
  }
}

class SupplierQuote {
  final String supplierName;
  final double price;
  final bool isBestPrice;
  final String estimatedDelivery;

  const SupplierQuote({
    required this.supplierName,
    required this.price,
    required this.isBestPrice,
    required this.estimatedDelivery,
  });
}

class OrderItem {
  final String orderId;
  final String productName;
  final int quantity;
  final double totalAmount;
  final String status;
  final String deliveryAddress;
  final String transporterName;

  const OrderItem({
    required this.orderId,
    required this.productName,
    required this.quantity,
    required this.totalAmount,
    required this.status,
    required this.deliveryAddress,
    required this.transporterName,
  });
}

class TransporterJob {
  final String jobId;
  final String pickupLocation;
  final String deliveryDestination;
  final String cargoDetails;
  final double payout;
  final String distance;

  const TransporterJob({
    required this.jobId,
    required this.pickupLocation,
    required this.deliveryDestination,
    required this.cargoDetails,
    required this.payout,
    required this.distance,
  });
}

// Order Return / Fraud Investigation Request Model
class OrderReturnRequest {
  final String requestId;
  final String orderId;
  final String productName;
  final String requesterRole;
  final String requesterName;
  final String targetSupplier;
  final String reason;
  final double amount;
  String status; // 'PENDING_INVESTIGATION', 'RETURN_APPROVED', 'REJECTED'
  final DateTime createdAt;

  OrderReturnRequest({
    required this.requestId,
    required this.orderId,
    required this.productName,
    required this.requesterRole,
    required this.requesterName,
    required this.targetSupplier,
    required this.reason,
    required this.amount,
    this.status = 'PENDING_INVESTIGATION',
    required this.createdAt,
  });
}

// Business Entity & Demerit Points Tracking Model
class BusinessEntity {
  final String id;
  final String name;
  final UserRole role;
  final String email;
  int monthlyDemeritPoints; // Resets monthly, 5 points = Banning Threshold
  int consecutiveRefusals; // 3 consecutive non-deliveries = Removal Threshold
  String status; // 'ACTIVE', 'WARNING', 'BANNED'

  BusinessEntity({
    required this.id,
    required this.name,
    required this.role,
    required this.email,
    this.monthlyDemeritPoints = 0,
    this.consecutiveRefusals = 0,
    this.status = 'ACTIVE',
  });

  bool get isBanEligible =>
      monthlyDemeritPoints >= 5 || consecutiveRefusals >= 3;
}
