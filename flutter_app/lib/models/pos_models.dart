enum AppLanguage { fr, ar, en }

enum AppThemeMode { light, dark, system }

enum UserRole { owner, cashier }

enum UnitType { unit, kg, gram }

class ShopConfig {
  final String name;
  final String ownerName;
  final String address;
  final String phone;
  final String defaultLanguage;
  final int lowStockThreshold;
  final String? bluetoothPrinterName;
  final String createdAt;

  const ShopConfig({
    required this.name,
    required this.ownerName,
    required this.address,
    required this.phone,
    this.defaultLanguage = 'fr',
    this.lowStockThreshold = 5,
    this.bluetoothPrinterName,
    required this.createdAt,
  });

  ShopConfig copyWith({
    String? name,
    String? ownerName,
    String? address,
    String? phone,
    String? defaultLanguage,
    int? lowStockThreshold,
    String? bluetoothPrinterName,
  }) {
    return ShopConfig(
      name: name ?? this.name,
      ownerName: ownerName ?? this.ownerName,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      defaultLanguage: defaultLanguage ?? this.defaultLanguage,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      bluetoothPrinterName: bluetoothPrinterName ?? this.bluetoothPrinterName,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'ownerName': ownerName,
        'address': address,
        'phone': phone,
        'defaultLanguage': defaultLanguage,
        'lowStockThreshold': lowStockThreshold,
        'bluetoothPrinterName': bluetoothPrinterName,
        'createdAt': createdAt,
      };

  factory ShopConfig.fromJson(Map<String, dynamic> j) => ShopConfig(
        name: j['name'] as String,
        ownerName: j['ownerName'] as String,
        address: (j['address'] as String?) ?? '',
        phone: (j['phone'] as String?) ?? '',
        defaultLanguage: (j['defaultLanguage'] as String?) ?? 'fr',
        lowStockThreshold: (j['lowStockThreshold'] as num?)?.toInt() ?? 5,
        bluetoothPrinterName: j['bluetoothPrinterName'] as String?,
        createdAt: j['createdAt'] as String,
      );
}

class UserAccount {
  final String id;
  final String name;
  final UserRole role;
  final String pin;
  final bool active;
  final bool biometricEnabled;
  final String createdAt;

  const UserAccount({
    required this.id,
    required this.name,
    required this.role,
    required this.pin,
    this.active = true,
    this.biometricEnabled = false,
    required this.createdAt,
  });

  UserAccount copyWith({
    String? name,
    String? pin,
    bool? active,
    bool? biometricEnabled,
  }) =>
      UserAccount(
        id: id,
        name: name ?? this.name,
        role: role,
        pin: pin ?? this.pin,
        active: active ?? this.active,
        biometricEnabled: biometricEnabled ?? this.biometricEnabled,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'role': role.name,
        'pin': pin,
        'active': active,
        'biometricEnabled': biometricEnabled,
        'createdAt': createdAt,
      };

  factory UserAccount.fromJson(Map<String, dynamic> j) => UserAccount(
        id: j['id'] as String,
        name: j['name'] as String,
        role: j['role'] == 'owner' ? UserRole.owner : UserRole.cashier,
        pin: j['pin'] as String,
        active: (j['active'] as bool?) ?? true,
        biometricEnabled: (j['biometricEnabled'] as bool?) ?? false,
        createdAt: j['createdAt'] as String,
      );
}

class Category {
  final String id;
  final String name;
  final String? parentId;

  const Category({
    required this.id,
    required this.name,
    this.parentId,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        if (parentId != null) 'parentId': parentId,
      };

  factory Category.fromJson(Map<String, dynamic> j) => Category(
        id: j['id'] as String,
        name: j['name'] as String,
        parentId: j['parentId'] as String?,
      );
}

class Product {
  final String id;
  final String barcode;
  final String name;
  final String? variantLabel;
  final double purchasePrice;
  final double sellingPrice;
  final double quantity;
  final double? lowStockThreshold;
  final String categoryId;
  final String? subCategoryId;
  final UnitType unitType;
  final String updatedAt;

  const Product({
    required this.id,
    required this.barcode,
    required this.name,
    this.variantLabel,
    required this.purchasePrice,
    required this.sellingPrice,
    required this.quantity,
    this.lowStockThreshold,
    required this.categoryId,
    this.subCategoryId,
    this.unitType = UnitType.unit,
    required this.updatedAt,
  });

  String get displayName =>
      variantLabel != null && variantLabel!.isNotEmpty ? '$name ($variantLabel)' : name;

  Product copyWith({
    String? barcode,
    String? name,
    String? variantLabel,
    double? purchasePrice,
    double? sellingPrice,
    double? quantity,
    double? lowStockThreshold,
    String? categoryId,
    String? subCategoryId,
    bool clearSubCategory = false,
    UnitType? unitType,
    String? updatedAt,
  }) =>
      Product(
        id: id,
        barcode: barcode ?? this.barcode,
        name: name ?? this.name,
        variantLabel: variantLabel ?? this.variantLabel,
        purchasePrice: purchasePrice ?? this.purchasePrice,
        sellingPrice: sellingPrice ?? this.sellingPrice,
        quantity: quantity ?? this.quantity,
        lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
        categoryId: categoryId ?? this.categoryId,
        subCategoryId: clearSubCategory ? null : (subCategoryId ?? this.subCategoryId),
        unitType: unitType ?? this.unitType,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'barcode': barcode,
        'name': name,
        'variantLabel': variantLabel,
        'purchasePrice': purchasePrice,
        'sellingPrice': sellingPrice,
        'quantity': quantity,
        'lowStockThreshold': lowStockThreshold,
        'categoryId': categoryId,
        'subCategoryId': subCategoryId,
        'unitType': unitType.name,
        'updatedAt': updatedAt,
      };

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: j['id'] as String,
        barcode: (j['barcode'] as String?) ?? '',
        name: j['name'] as String,
        variantLabel: j['variantLabel'] as String?,
        purchasePrice: (j['purchasePrice'] as num).toDouble(),
        sellingPrice: (j['sellingPrice'] as num).toDouble(),
        quantity: (j['quantity'] as num).toDouble(),
        lowStockThreshold: (j['lowStockThreshold'] as num?)?.toDouble(),
        categoryId: (j['categoryId'] as String?) ?? '',
        subCategoryId: j['subCategoryId'] as String?,
        unitType: UnitType.values.firstWhere(
          (e) => e.name == j['unitType'],
          orElse: () => UnitType.unit,
        ),
        updatedAt: (j['updatedAt'] as String?) ?? '',
      );
}

class Supplier {
  final String id;
  final String name;
  final String phone;
  final String notes;

  const Supplier({
    required this.id,
    required this.name,
    required this.phone,
    required this.notes,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'notes': notes,
      };

  factory Supplier.fromJson(Map<String, dynamic> j) => Supplier(
        id: j['id'] as String,
        name: j['name'] as String,
        phone: (j['phone'] as String?) ?? '',
        notes: (j['notes'] as String?) ?? '',
      );
}

class RestockLineItem {
  final String productId;
  final String productName;
  final double quantity;
  final double purchasePrice;

  const RestockLineItem({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.purchasePrice,
  });

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'productName': productName,
        'quantity': quantity,
        'purchasePrice': purchasePrice,
      };

  factory RestockLineItem.fromJson(Map<String, dynamic> j) => RestockLineItem(
        productId: j['productId'] as String,
        productName: j['productName'] as String,
        quantity: (j['quantity'] as num).toDouble(),
        purchasePrice: (j['purchasePrice'] as num).toDouble(),
      );
}

class SupplierPaymentRecord {
  final String id;
  final double amount;
  final String date;
  final String? note;

  const SupplierPaymentRecord({
    required this.id,
    required this.amount,
    required this.date,
    this.note,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount': amount,
        'date': date,
        'note': note,
      };

  factory SupplierPaymentRecord.fromJson(Map<String, dynamic> j) =>
      SupplierPaymentRecord(
        id: j['id'] as String,
        amount: (j['amount'] as num).toDouble(),
        date: j['date'] as String,
        note: j['note'] as String?,
      );
}

class RestockOrder {
  final String id;
  final String supplierId;
  final String supplierName;
  final String arrivalDate;
  final String billingDate;
  final String dueDate;
  final List<RestockLineItem> lineItems;
  final double totalAmount;
  final double paidAmount;
  final bool received;
  final List<SupplierPaymentRecord> paymentHistory;

  const RestockOrder({
    required this.id,
    required this.supplierId,
    required this.supplierName,
    required this.arrivalDate,
    required this.billingDate,
    required this.dueDate,
    required this.lineItems,
    required this.totalAmount,
    required this.paidAmount,
    required this.received,
    required this.paymentHistory,
  });

  double get remainingDebt => (totalAmount - paidAmount).clamp(0, totalAmount);
  bool get isPaid => remainingDebt <= 0.01;
  bool get isPartial => paidAmount > 0 && !isPaid;

  Map<String, dynamic> toJson() => {
        'id': id,
        'supplierId': supplierId,
        'supplierName': supplierName,
        'arrivalDate': arrivalDate,
        'billingDate': billingDate,
        'dueDate': dueDate,
        'lineItems': lineItems.map((e) => e.toJson()).toList(),
        'totalAmount': totalAmount,
        'paidAmount': paidAmount,
        'received': received,
        'paymentHistory': paymentHistory.map((e) => e.toJson()).toList(),
      };

  factory RestockOrder.fromJson(Map<String, dynamic> j) => RestockOrder(
        id: j['id'] as String,
        supplierId: j['supplierId'] as String,
        supplierName: j['supplierName'] as String,
        arrivalDate: j['arrivalDate'] as String,
        billingDate: j['billingDate'] as String,
        dueDate: j['dueDate'] as String,
        lineItems: (j['lineItems'] as List)
            .map((e) => RestockLineItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        totalAmount: (j['totalAmount'] as num).toDouble(),
        paidAmount: (j['paidAmount'] as num).toDouble(),
        received: (j['received'] as bool?) ?? false,
        paymentHistory: (j['paymentHistory'] as List)
            .map((e) => SupplierPaymentRecord.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class Customer {
  final String id;
  final String name;
  final String phone;
  final String notes;
  final double balanceOwed;
  final String createdAt;

  const Customer({
    required this.id,
    required this.name,
    required this.phone,
    required this.notes,
    required this.balanceOwed,
    required this.createdAt,
  });

  Customer copyWith({
    String? name,
    String? phone,
    String? notes,
    double? balanceOwed,
  }) =>
      Customer(
        id: id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        notes: notes ?? this.notes,
        balanceOwed: balanceOwed ?? this.balanceOwed,
        createdAt: createdAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'notes': notes,
        'balanceOwed': balanceOwed,
        'createdAt': createdAt,
      };

  factory Customer.fromJson(Map<String, dynamic> j) => Customer(
        id: j['id'] as String,
        name: j['name'] as String,
        phone: (j['phone'] as String?) ?? '',
        notes: (j['notes'] as String?) ?? '',
        balanceOwed: (j['balanceOwed'] as num?)?.toDouble() ?? 0,
        createdAt: j['createdAt'] as String,
      );
}

class CustomerDebtPayment {
  final String id;
  final String customerId;
  final String customerName;
  final double amount;
  final String date;
  final String dayKey;
  final String? note;

  const CustomerDebtPayment({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.amount,
    required this.date,
    required this.dayKey,
    this.note,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'customerId': customerId,
        'customerName': customerName,
        'amount': amount,
        'date': date,
        'dayKey': dayKey,
        'note': note,
      };

  factory CustomerDebtPayment.fromJson(Map<String, dynamic> j) =>
      CustomerDebtPayment(
        id: j['id'] as String,
        customerId: j['customerId'] as String,
        customerName: j['customerName'] as String,
        amount: (j['amount'] as num).toDouble(),
        date: j['date'] as String,
        dayKey: j['dayKey'] as String,
        note: j['note'] as String?,
      );
}

class BillLineItem {
  final String id;
  final String? productId;
  final String name;
  final String? barcode;
  final UnitType unitType;
  final double quantity;
  final double purchasePrice;
  final double unitPrice;
  final double total;
  final bool isOther;

  const BillLineItem({
    required this.id,
    this.productId,
    required this.name,
    this.barcode,
    this.unitType = UnitType.unit,
    required this.quantity,
    required this.purchasePrice,
    required this.unitPrice,
    required this.total,
    this.isOther = false,
  });

  BillLineItem copyWith({double? quantity, double? total}) => BillLineItem(
        id: id,
        productId: productId,
        name: name,
        barcode: barcode,
        unitType: unitType,
        quantity: quantity ?? this.quantity,
        purchasePrice: purchasePrice,
        unitPrice: unitPrice,
        total: total ?? this.total,
        isOther: isOther,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'productId': productId,
        'name': name,
        'barcode': barcode,
        'unitType': unitType.name,
        'quantity': quantity,
        'purchasePrice': purchasePrice,
        'unitPrice': unitPrice,
        'total': total,
        'isOther': isOther,
      };

  factory BillLineItem.fromJson(Map<String, dynamic> j) => BillLineItem(
        id: j['id'] as String,
        productId: j['productId'] as String?,
        name: j['name'] as String,
        barcode: j['barcode'] as String?,
        unitType: UnitType.values.firstWhere(
          (e) => e.name == j['unitType'],
          orElse: () => UnitType.unit,
        ),
        quantity: (j['quantity'] as num).toDouble(),
        purchasePrice: (j['purchasePrice'] as num).toDouble(),
        unitPrice: (j['unitPrice'] as num).toDouble(),
        total: (j['total'] as num).toDouble(),
        isOther: (j['isOther'] as bool?) ?? false,
      );
}

class Bill {
  final String id;
  final String billNumber;
  final String date;
  final String dayKey;
  final String cashierId;
  final String cashierName;
  final List<BillLineItem> items;
  final double total;
  final bool isCredit;
  final String? customerId;
  final String? customerName;
  final String? editedAt;
  final bool isCancelled;

  const Bill({
    required this.id,
    required this.billNumber,
    required this.date,
    required this.dayKey,
    required this.cashierId,
    required this.cashierName,
    required this.items,
    required this.total,
    this.isCredit = false,
    this.customerId,
    this.customerName,
    this.editedAt,
    this.isCancelled = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'billNumber': billNumber,
        'date': date,
        'dayKey': dayKey,
        'cashierId': cashierId,
        'cashierName': cashierName,
        'items': items.map((e) => e.toJson()).toList(),
        'total': total,
        'isCredit': isCredit,
        'customerId': customerId,
        'customerName': customerName,
        'editedAt': editedAt,
        'isCancelled': isCancelled,
      };

  factory Bill.fromJson(Map<String, dynamic> j) => Bill(
        id: j['id'] as String,
        billNumber: j['billNumber'] as String,
        date: j['date'] as String,
        dayKey: j['dayKey'] as String,
        cashierId: j['cashierId'] as String,
        cashierName: j['cashierName'] as String,
        items: (j['items'] as List)
            .map((e) => BillLineItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        total: (j['total'] as num).toDouble(),
        isCredit: (j['isCredit'] as bool?) ?? false,
        customerId: j['customerId'] as String?,
        customerName: j['customerName'] as String?,
        editedAt: j['editedAt'] as String?,
        isCancelled: (j['isCancelled'] as bool?) ?? false,
      );
}

class CreditNote {
  final String id;
  final String creditNoteNumber;
  final String billId;
  final String billNumber;
  final String date;
  final String dayKey;
  final double totalRefund;
  final bool isFull;

  const CreditNote({
    required this.id,
    required this.creditNoteNumber,
    required this.billId,
    required this.billNumber,
    required this.date,
    required this.dayKey,
    required this.totalRefund,
    required this.isFull,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'creditNoteNumber': creditNoteNumber,
        'billId': billId,
        'billNumber': billNumber,
        'date': date,
        'dayKey': dayKey,
        'totalRefund': totalRefund,
        'isFull': isFull,
      };

  factory CreditNote.fromJson(Map<String, dynamic> j) => CreditNote(
        id: j['id'] as String,
        creditNoteNumber: j['creditNoteNumber'] as String,
        billId: j['billId'] as String,
        billNumber: j['billNumber'] as String,
        date: j['date'] as String,
        dayKey: j['dayKey'] as String,
        totalRefund: (j['totalRefund'] as num).toDouble(),
        isFull: (j['isFull'] as bool?) ?? false,
      );
}

class DailyClosing {
  final String id;
  final String dayKey;
  final String closedAt;
  final double totalSales;
  final double cashSales;
  final double creditSales;
  final double debtPaymentsTotal;
  final double totalRefunds;
  final double dailyGains;
  final int billCount;
  final double expectedCash;
  final double countedCash;
  final double cashDifference;

  const DailyClosing({
    required this.id,
    required this.dayKey,
    required this.closedAt,
    required this.totalSales,
    required this.cashSales,
    required this.creditSales,
    required this.debtPaymentsTotal,
    required this.totalRefunds,
    required this.dailyGains,
    required this.billCount,
    required this.expectedCash,
    required this.countedCash,
    required this.cashDifference,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'dayKey': dayKey,
        'closedAt': closedAt,
        'totalSales': totalSales,
        'cashSales': cashSales,
        'creditSales': creditSales,
        'debtPaymentsTotal': debtPaymentsTotal,
        'totalRefunds': totalRefunds,
        'dailyGains': dailyGains,
        'billCount': billCount,
        'expectedCash': expectedCash,
        'countedCash': countedCash,
        'cashDifference': cashDifference,
      };

  factory DailyClosing.fromJson(Map<String, dynamic> j) => DailyClosing(
        id: j['id'] as String,
        dayKey: j['dayKey'] as String,
        closedAt: j['closedAt'] as String,
        totalSales: (j['totalSales'] as num).toDouble(),
        cashSales: (j['cashSales'] as num).toDouble(),
        creditSales: (j['creditSales'] as num).toDouble(),
        debtPaymentsTotal: (j['debtPaymentsTotal'] as num).toDouble(),
        totalRefunds: (j['totalRefunds'] as num).toDouble(),
        dailyGains: (j['dailyGains'] as num).toDouble(),
        billCount: (j['billCount'] as num).toInt(),
        expectedCash: (j['expectedCash'] as num).toDouble(),
        countedCash: (j['countedCash'] as num).toDouble(),
        cashDifference: (j['cashDifference'] as num).toDouble(),
      );
}
