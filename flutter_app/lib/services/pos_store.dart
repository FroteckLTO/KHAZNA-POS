import 'dart:async';
import 'dart:convert';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/pos_models.dart';

class DayClosingMetrics {
  final String dayKey;
  final double totalSales;
  final double cashSales;
  final double creditSales;
  final int creditSalesCount;
  final double debtPaymentsTotal;
  final double totalRefunds;
  final double cogs;
  final double dailyGains;
  final int billCount;
  final double expectedCash;
  final double openSupplierDebt;
  final bool isClosed;

  const DayClosingMetrics({
    required this.dayKey,
    required this.totalSales,
    required this.cashSales,
    required this.creditSales,
    required this.creditSalesCount,
    required this.debtPaymentsTotal,
    required this.totalRefunds,
    required this.cogs,
    required this.dailyGains,
    required this.billCount,
    required this.expectedCash,
    required this.openSupplierDebt,
    required this.isClosed,
  });
}

class OwnerAlert {
  final String id;
  final String title;
  final String description;
  final bool isCritical;

  const OwnerAlert({
    required this.id,
    required this.title,
    required this.description,
    required this.isCritical,
  });
}

class PosStore extends ChangeNotifier {
  Database? _db;
  Timer? _saveTimer;

  ShopConfig? shop;
  List<UserAccount> users = [];
  String? currentUserId;
  AppLanguage language = AppLanguage.fr;
  AppThemeMode themeMode = AppThemeMode.system;

  List<Category> categories = [];
  List<Product> products = [];
  List<Supplier> suppliers = [];
  List<RestockOrder> restockOrders = [];
  List<Customer> customers = [];
  List<CustomerDebtPayment> customerDebtPayments = [];
  List<Bill> bills = [];
  List<CreditNote> creditNotes = [];
  List<DailyClosing> dailyClosings = [];

  String counterMonthKey = '';
  int lastCounter = 0;

  bool initialized = false;

  UserAccount? get currentUser {
    for (final u in users) {
      if (u.id == currentUserId && u.active) return u;
    }
    return null;
  }

  bool get isOwner => currentUser?.role == UserRole.owner;

  List<Category> get rootCategories =>
      categories.where((c) => c.parentId == null).toList();

  List<Category> subCategoriesFor(String parentId) =>
      categories.where((c) => c.parentId == parentId).toList();

  static String dayKeyOf([DateTime? d]) {
    final dt = d ?? DateTime.now();
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  static String monthKeyOf([DateTime? d]) {
    final dt = d ?? DateTime.now();
    return '${dt.month.toString().padLeft(2, '0')}${dt.year}';
  }

  static String uid([String prefix = 'id']) {
    final ts = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    return '${prefix}_$ts';
  }

  static String sanitizeShopPrefix(String name) {
    const accents = 'ÀÁÂÃÄÅàáâãäåÒÓÔÕÖØòóôõöøÈÉÊËèéêëÇçÌÍÎÏìíîïÙÚÛÜùúûüÿÑñ';
    const plain = 'AAAAAAaaaaaaOOOOOOooooooEEEEeeeeCcIIIIiiiiUUUUuuuuyNn';
    var out = name;
    for (var i = 0; i < accents.length; i++) {
      out = out.replaceAll(accents[i], plain[i]);
    }
    out = out.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    return out.isEmpty ? 'KHAZNA' : out;
  }

  Future<void> init() async {
    final dbPath = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dbPath, 'khazna_pos.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE kv_store (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
        );
      },
    );
    await reloadFromDisk();
    initialized = true;
    notifyListeners();
  }

  Future<void> reloadFromDisk() async {
    if (_db == null) return;
    final rows = await _db!.query('kv_store', where: 'key = ?', whereArgs: ['state']);
    if (rows.isEmpty) return;
    try {
      final raw = rows.first['value'] as String;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      _applyJsonMap(map);
      notifyListeners();
    } catch (_) {
      // ignore corrupted state
    }
  }

  void _applyJsonMap(Map<String, dynamic> map) {
    shop = map['shop'] != null
        ? ShopConfig.fromJson(map['shop'] as Map<String, dynamic>)
        : null;
    users = ((map['users'] as List?) ?? [])
        .map((e) => UserAccount.fromJson(e as Map<String, dynamic>))
        .toList();
    currentUserId = map['currentUserId'] as String?;
    language = AppLanguage.values.firstWhere(
      (e) => e.name == map['language'],
      orElse: () => AppLanguage.fr,
    );
    themeMode = AppThemeMode.values.firstWhere(
      (e) => e.name == map['themeMode'],
      orElse: () => AppThemeMode.system,
    );
    categories = ((map['categories'] as List?) ?? [])
        .map((e) => Category.fromJson(e as Map<String, dynamic>))
        .toList();
    products = ((map['products'] as List?) ?? [])
        .map((e) => Product.fromJson(e as Map<String, dynamic>))
        .toList();
    suppliers = ((map['suppliers'] as List?) ?? [])
        .map((e) => Supplier.fromJson(e as Map<String, dynamic>))
        .toList();
    restockOrders = ((map['restockOrders'] as List?) ?? [])
        .map((e) => RestockOrder.fromJson(e as Map<String, dynamic>))
        .toList();
    customers = ((map['customers'] as List?) ?? [])
        .map((e) => Customer.fromJson(e as Map<String, dynamic>))
        .toList();
    customerDebtPayments = ((map['customerDebtPayments'] as List?) ?? [])
        .map((e) => CustomerDebtPayment.fromJson(e as Map<String, dynamic>))
        .toList();
    bills = ((map['bills'] as List?) ?? [])
        .map((e) => Bill.fromJson(e as Map<String, dynamic>))
        .toList();
    creditNotes = ((map['creditNotes'] as List?) ?? [])
        .map((e) => CreditNote.fromJson(e as Map<String, dynamic>))
        .toList();
    dailyClosings = ((map['dailyClosings'] as List?) ?? [])
        .map((e) => DailyClosing.fromJson(e as Map<String, dynamic>))
        .toList();
    counterMonthKey = (map['counterMonthKey'] as String?) ?? monthKeyOf();
    lastCounter = (map['lastCounter'] as num?)?.toInt() ?? 0;
  }

  Map<String, dynamic> toJsonMap() => {
        'shop': shop?.toJson(),
        'users': users.map((e) => e.toJson()).toList(),
        'currentUserId': currentUserId,
        'language': language.name,
        'themeMode': themeMode.name,
        'categories': categories.map((e) => e.toJson()).toList(),
        'products': products.map((e) => e.toJson()).toList(),
        'suppliers': suppliers.map((e) => e.toJson()).toList(),
        'restockOrders': restockOrders.map((e) => e.toJson()).toList(),
        'customers': customers.map((e) => e.toJson()).toList(),
        'customerDebtPayments':
            customerDebtPayments.map((e) => e.toJson()).toList(),
        'bills': bills.map((e) => e.toJson()).toList(),
        'creditNotes': creditNotes.map((e) => e.toJson()).toList(),
        'dailyClosings': dailyClosings.map((e) => e.toJson()).toList(),
        'counterMonthKey': counterMonthKey,
        'lastCounter': lastCounter,
      };

  void _schedulePersist({bool immediate = false}) {
    notifyListeners();
    _saveTimer?.cancel();
    if (immediate) {
      _flushPersist();
    } else {
      _saveTimer = Timer(const Duration(milliseconds: 250), _flushPersist);
    }
  }

  Future<void> _flushPersist() async {
    if (_db == null) return;
    final payload = jsonEncode(toJsonMap());
    await _db!.insert(
      'kv_store',
      {'key': 'state', 'value': payload},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  void setLanguage(AppLanguage next) {
    language = next;
    shop = shop?.copyWith(defaultLanguage: next.name);
    _schedulePersist(immediate: true);
  }

  void setThemeMode(AppThemeMode mode) {
    themeMode = mode;
    _schedulePersist(immediate: true);
  }

  void setupShop({
    required String shopName,
    required String ownerName,
    required String address,
    required String phone,
    required String ownerPin,
    required int lowStockThreshold,
    required bool seedDemo,
  }) {
    final now = DateTime.now().toIso8601String();
    final owner = UserAccount(
      id: uid('usr'),
      name: ownerName.trim(),
      role: UserRole.owner,
      pin: ownerPin.trim(),
      active: true,
      biometricEnabled: true,
      createdAt: now,
    );

    shop = ShopConfig(
      name: shopName.trim(),
      ownerName: ownerName.trim(),
      address: address.trim(),
      phone: phone.trim(),
      defaultLanguage: language.name,
      lowStockThreshold: lowStockThreshold.clamp(1, 9999),
      createdAt: now,
    );

    users = [owner];
    currentUserId = owner.id;
    counterMonthKey = monthKeyOf();
    lastCounter = 0;

    if (seedDemo) {
      final catBoissons = Category(id: uid('cat1'), name: 'Boissons & Eaux');
      final subEaux = Category(
        id: uid('sub1'),
        name: 'Eaux Minérales',
        parentId: catBoissons.id,
      );
      final subSodas = Category(
        id: uid('sub2'),
        name: 'Sodas & Jus',
        parentId: catBoissons.id,
      );
      final catLaitier = Category(id: uid('cat2'), name: 'Produits Laitiers');
      final catEpicerie = Category(id: uid('cat3'), name: 'Épicerie Sèche');
      final subHuiles = Category(
        id: uid('sub3'),
        name: 'Huiles & Sucre',
        parentId: catEpicerie.id,
      );
      final catVrac = Category(id: uid('cat4'), name: 'Fruits & Vrac');

      categories = [
        catBoissons,
        subEaux,
        subSodas,
        catLaitier,
        catEpicerie,
        subHuiles,
        catVrac,
      ];

      products = [
        Product(
          id: uid('prd1'),
          barcode: '6130001000011',
          name: 'Eau Minérale Ifri',
          variantLabel: '1.5L',
          purchasePrice: 28,
          sellingPrice: 40,
          quantity: 48,
          categoryId: catBoissons.id,
          subCategoryId: subEaux.id,
          updatedAt: now,
        ),
        Product(
          id: uid('prd2'),
          barcode: '6130002000014',
          name: 'Lait Candia Viva',
          variantLabel: '1L',
          purchasePrice: 115,
          sellingPrice: 135,
          quantity: 24,
          categoryId: catLaitier.id,
          updatedAt: now,
        ),
        Product(
          id: uid('prd3'),
          barcode: '6130003000017',
          name: 'Huile Elio',
          variantLabel: '2L',
          purchasePrice: 250,
          sellingPrice: 290,
          quantity: 18,
          categoryId: catEpicerie.id,
          subCategoryId: subHuiles.id,
          updatedAt: now,
        ),
        Product(
          id: uid('prd4'),
          barcode: '',
          name: 'Tomates Fraîches',
          purchasePrice: 80,
          sellingPrice: 120,
          quantity: 25,
          categoryId: catVrac.id,
          unitType: UnitType.kg,
          updatedAt: now,
        ),
      ];

      final sup = Supplier(
        id: uid('sup1'),
        name: 'SARL Distri-Alimentaire',
        phone: '0550 12 34 56',
        notes: 'Livraison Mardi & Vendredi',
      );
      suppliers = [sup];

      customers = [
        Customer(
          id: uid('cus1'),
          name: 'Karim Benali',
          phone: '0770 45 22 10',
          notes: 'Client habituel',
          balanceOwed: 1450,
          createdAt: now,
        ),
      ];

      users.add(
        UserAccount(
          id: uid('usr2'),
          name: 'Yacine (Caissier)',
          role: UserRole.cashier,
          pin: '0000',
          active: true,
          createdAt: now,
        ),
      );
    } else {
      categories = [
        Category(id: uid('cat1'), name: 'Général'),
        Category(id: uid('cat2'), name: 'Boissons'),
      ];
    }

    _schedulePersist(immediate: true);
  }

  bool loginWithPin(String userId, String pin) {
    final user = users.where((u) => u.id == userId && u.active).firstOrNull;
    if (user == null || user.pin != pin) return false;
    currentUserId = user.id;
    _schedulePersist(immediate: true);
    return true;
  }

  bool loginOwnerBiometric() {
    final owner = users
        .where((u) => u.role == UserRole.owner && u.active && u.biometricEnabled)
        .firstOrNull;
    if (owner == null) return false;
    currentUserId = owner.id;
    _schedulePersist(immediate: true);
    return true;
  }

  void logout() {
    currentUserId = null;
    _schedulePersist(immediate: true);
  }

  bool verifyOwnerPin(String pin) {
    final owner = users.where((u) => u.role == UserRole.owner).firstOrNull;
    return owner != null && owner.pin == pin;
  }

  Future<bool> deleteAllData(String pin) async {
    if (!verifyOwnerPin(pin)) return false;
    _saveTimer?.cancel();
    shop = null;
    users = [];
    currentUserId = null;
    categories = [];
    products = [];
    suppliers = [];
    restockOrders = [];
    customers = [];
    customerDebtPayments = [];
    bills = [];
    creditNotes = [];
    dailyClosings = [];
    if (_db != null) {
      await _db!.delete('kv_store');
    }
    notifyListeners();
    return true;
  }

  // Categories & Sub-categories
  void addCategory(String name, {String? parentId}) {
    categories = [
      ...categories,
      Category(id: uid('cat'), name: name.trim(), parentId: parentId),
    ];
    _schedulePersist();
  }

  void renameCategory(String id, String name) {
    categories = categories
        .map((c) => c.id == id ? Category(id: c.id, name: name.trim(), parentId: c.parentId) : c)
        .toList();
    _schedulePersist();
  }

  void deleteCategory(String id) {
    final target = categories.where((c) => c.id == id).firstOrNull;
    if (target == null) return;
    if (target.parentId != null) {
      categories = categories.where((c) => c.id != id).toList();
      products = products
          .map((p) => p.subCategoryId == id ? p.copyWith(clearSubCategory: true) : p)
          .toList();
    } else {
      final childIds = categories.where((c) => c.parentId == id).map((c) => c.id).toSet();
      final fallback = categories.where((c) => c.parentId == null && c.id != id).firstOrNull?.id ?? '';
      categories = categories.where((c) => c.id != id && !childIds.contains(c.id)).toList();
      products = products.map((p) {
        if (p.categoryId == id) {
          return p.copyWith(categoryId: fallback, clearSubCategory: true);
        }
        if (p.subCategoryId != null && childIds.contains(p.subCategoryId)) {
          return p.copyWith(clearSubCategory: true);
        }
        return p;
      }).toList();
    }
    _schedulePersist();
  }

  // Products
  String? upsertProduct(Product input) {
    final cleanBarcode = input.barcode.trim();
    if (input.unitType == UnitType.unit && cleanBarcode.isNotEmpty) {
      final dup = products.where((p) => p.barcode == cleanBarcode && p.id != input.id).firstOrNull;
      if (dup != null) {
        return 'Barcode $cleanBarcode already used by ${dup.name}';
      }
    }
    final validSub = input.subCategoryId != null &&
            categories.any((c) => c.id == input.subCategoryId && c.parentId == input.categoryId)
        ? input.subCategoryId
        : null;
    final clean = input.copyWith(
      barcode: cleanBarcode,
      subCategoryId: validSub,
      clearSubCategory: validSub == null,
      updatedAt: DateTime.now().toIso8601String(),
    );
    final idx = products.indexWhere((p) => p.id == clean.id);
    if (idx >= 0) {
      products = [...products]..[idx] = clean;
    } else {
      products = [clean, ...products];
    }
    _schedulePersist();
    return null;
  }

  void deleteProduct(String id) {
    products = products.where((p) => p.id != id).toList();
    _schedulePersist();
  }

  bool isDayLocked([String? dayKey]) {
    final target = dayKey ?? dayKeyOf();
    return dailyClosings.any((c) => c.dayKey == target);
  }

  String _nextBillNumber(DateTime now) {
    final mk = monthKeyOf(now);
    final next = counterMonthKey == mk ? lastCounter + 1 : 1;
    counterMonthKey = mk;
    lastCounter = next;
    final prefix = sanitizeShopPrefix(shop?.name ?? 'KHAZNA');
    return '$prefix-$mk-${next.toString().padLeft(5, '0')}';
  }

  Bill? createSaleBill({
    required List<BillLineItem> items,
    required bool isCredit,
    String? customerId,
  }) {
    final user = currentUser;
    if (user == null || items.isEmpty) return null;
    final now = DateTime.now();
    final dayKey = dayKeyOf(now);
    if (isDayLocked(dayKey)) return null;
    if (isCredit && !isOwner) return null;

    Customer? customer;
    if (isCredit) {
      customer = customers.where((c) => c.id == customerId).firstOrNull;
      if (customer == null) return null;
    }

    final total = items.fold<double>(0, (s, i) => s + i.total);
    final bill = Bill(
      id: uid('bil'),
      billNumber: _nextBillNumber(now),
      date: now.toIso8601String(),
      dayKey: dayKey,
      cashierId: user.id,
      cashierName: user.name,
      items: items,
      total: double.parse(total.toStringAsFixed(2)),
      isCredit: isCredit,
      customerId: customer?.id,
      customerName: customer?.name,
    );

    products = products.map((prod) {
      final sold = items
          .where((it) => !it.isOther && it.productId == prod.id)
          .fold<double>(0, (s, it) => s + it.quantity);
      if (sold <= 0) return prod;
      final nextQty = (prod.quantity - sold).clamp(0, double.infinity).toDouble();
      return prod.copyWith(quantity: nextQty, updatedAt: now.toIso8601String());
    }).toList();

    if (isCredit && customer != null) {
      customers = customers
          .map((c) => c.id == customer!.id
              ? c.copyWith(balanceOwed: c.balanceOwed + bill.total)
              : c)
          .toList();
    }

    bills = [bill, ...bills];
    _schedulePersist(immediate: true);
    return bill;
  }

  Bill? updateBillItems(String billId, List<BillLineItem> newItems) {
    if (!isOwner || newItems.isEmpty) return null;
    final idx = bills.indexWhere((b) => b.id == billId);
    if (idx < 0) return null;
    final existing = bills[idx];
    if (existing.isCancelled || isDayLocked(existing.dayKey)) return null;

    final oldByProd = <String, double>{};
    for (final it in existing.items) {
      if (!it.isOther && it.productId != null) {
        oldByProd[it.productId!] = (oldByProd[it.productId!] ?? 0) + it.quantity;
      }
    }
    final newByProd = <String, double>{};
    for (final it in newItems) {
      if (!it.isOther && it.productId != null) {
        newByProd[it.productId!] = (newByProd[it.productId!] ?? 0) + it.quantity;
      }
    }

    final now = DateTime.now().toIso8601String();
    products = products.map((prod) {
      final delta = (oldByProd[prod.id] ?? 0) - (newByProd[prod.id] ?? 0);
      if (delta == 0) return prod;
      return prod.copyWith(
        quantity: (prod.quantity + delta).clamp(0, double.infinity).toDouble(),
        updatedAt: now,
      );
    }).toList();

    final newTotal = newItems.fold<double>(0, (s, i) => s + i.total);
    final totalDelta = newTotal - existing.total;

    if (existing.isCredit && existing.customerId != null && totalDelta != 0) {
      customers = customers
          .map((c) => c.id == existing.customerId
              ? c.copyWith(
                  balanceOwed:
                      (c.balanceOwed + totalDelta).clamp(0, double.infinity).toDouble(),
                )
              : c)
          .toList();
    }

    final updated = Bill(
      id: existing.id,
      billNumber: existing.billNumber,
      date: existing.date,
      dayKey: existing.dayKey,
      cashierId: existing.cashierId,
      cashierName: existing.cashierName,
      items: newItems,
      total: double.parse(newTotal.toStringAsFixed(2)),
      isCredit: existing.isCredit,
      customerId: existing.customerId,
      customerName: existing.customerName,
      editedAt: now,
      isCancelled: false,
    );
    bills = [...bills]..[idx] = updated;
    _schedulePersist(immediate: true);
    return updated;
  }

  CreditNote? issueCreditNote(Bill bill, Map<String, double> returnQuantities, bool isFull) {
    if (!isOwner || bill.isCancelled || isDayLocked(bill.dayKey)) return null;
    double refund = 0;
    final retByProd = <String, double>{};

    for (final it in bill.items) {
      final qty = isFull ? it.quantity : (returnQuantities[it.id] ?? 0).clamp(0, it.quantity).toDouble();
      if (qty <= 0) continue;
      refund += qty * it.unitPrice;
      if (!it.isOther && it.productId != null) {
        retByProd[it.productId!] = (retByProd[it.productId!] ?? 0) + qty;
      }
    }
    if (refund <= 0) return null;

    final now = DateTime.now();
    final seq = (creditNotes.where((c) => c.billId == bill.id).length + 1)
        .toString()
        .padLeft(2, '0');
    final cn = CreditNote(
      id: uid('cn'),
      creditNoteNumber: 'AV-${bill.billNumber}-$seq',
      billId: bill.id,
      billNumber: bill.billNumber,
      date: now.toIso8601String(),
      dayKey: dayKeyOf(now),
      totalRefund: double.parse(refund.toStringAsFixed(2)),
      isFull: isFull,
    );

    products = products.map((prod) {
      final ret = retByProd[prod.id] ?? 0;
      if (ret <= 0) return prod;
      return prod.copyWith(
        quantity: prod.quantity + ret,
        updatedAt: now.toIso8601String(),
      );
    }).toList();

    if (bill.isCredit && bill.customerId != null) {
      customers = customers
          .map((c) => c.id == bill.customerId
              ? c.copyWith(
                  balanceOwed: (c.balanceOwed - refund).clamp(0, double.infinity).toDouble(),
                )
              : c)
          .toList();
    }

    if (isFull || refund >= bill.total - 0.01) {
      bills = bills.map((b) => b.id == bill.id
          ? Bill(
              id: b.id,
              billNumber: b.billNumber,
              date: b.date,
              dayKey: b.dayKey,
              cashierId: b.cashierId,
              cashierName: b.cashierName,
              items: b.items,
              total: b.total,
              isCredit: b.isCredit,
              customerId: b.customerId,
              customerName: b.customerName,
              editedAt: b.editedAt,
              isCancelled: true,
            )
          : b).toList();
    }

    creditNotes = [cn, ...creditNotes];
    _schedulePersist(immediate: true);
    return cn;
  }

  // Customers & Debt Payments (auto-added to Today's Closing!)
  void addCustomer(String name, String phone, String notes) {
    customers = [
      Customer(
        id: uid('cus'),
        name: name.trim(),
        phone: phone.trim(),
        notes: notes.trim(),
        balanceOwed: 0,
        createdAt: DateTime.now().toIso8601String(),
      ),
      ...customers,
    ];
    _schedulePersist();
  }

  void recordCustomerDebtPayment(String customerId, double amount, [String? note]) {
    final c = customers.where((x) => x.id == customerId).firstOrNull;
    if (c == null) return;
    final pay = amount.clamp(0, c.balanceOwed).toDouble();
    if (pay <= 0) return;

    final now = DateTime.now();
    customers = customers
        .map((x) => x.id == customerId ? x.copyWith(balanceOwed: x.balanceOwed - pay) : x)
        .toList();
    customerDebtPayments = [
      CustomerDebtPayment(
        id: uid('cdp'),
        customerId: c.id,
        customerName: c.name,
        amount: pay,
        date: now.toIso8601String(),
        dayKey: dayKeyOf(now),
        note: note,
      ),
      ...customerDebtPayments,
    ];
    _schedulePersist(immediate: true);
  }

  // Suppliers & Restock Orders (partial or total payments!)
  void addSupplier(String name, String phone, String notes) {
    suppliers = [
      Supplier(id: uid('sup'), name: name.trim(), phone: phone.trim(), notes: notes.trim()),
      ...suppliers,
    ];
    _schedulePersist();
  }

  void createRestockOrder({
    required String supplierId,
    required List<RestockLineItem> lineItems,
    required bool paidNow,
    required bool receivedNow,
  }) {
    final sup = suppliers.where((s) => s.id == supplierId).firstOrNull;
    if (sup == null || lineItems.isEmpty) return;
    final now = DateTime.now();
    final total = lineItems.fold<double>(0, (s, i) => s + i.quantity * i.purchasePrice);
    final order = RestockOrder(
      id: uid('rst'),
      supplierId: sup.id,
      supplierName: sup.name,
      arrivalDate: dayKeyOf(now),
      billingDate: now.toIso8601String(),
      dueDate: dayKeyOf(now.add(const Duration(days: 30))),
      lineItems: lineItems,
      totalAmount: total,
      paidAmount: paidNow ? total : 0,
      received: receivedNow,
      paymentHistory: paidNow
          ? [SupplierPaymentRecord(id: uid('pay'), amount: total, date: now.toIso8601String())]
          : [],
    );

    if (receivedNow) {
      products = products.map((prod) {
        final add = lineItems
            .where((li) => li.productId == prod.id)
            .fold<double>(0, (s, li) => s + li.quantity);
        if (add <= 0) return prod;
        return prod.copyWith(quantity: prod.quantity + add, updatedAt: now.toIso8601String());
      }).toList();
    }

    restockOrders = [order, ...restockOrders];
    _schedulePersist(immediate: true);
  }

  void markRestockReceived(String orderId) {
    final idx = restockOrders.indexWhere((o) => o.id == orderId);
    if (idx < 0 || restockOrders[idx].received) return;
    final order = restockOrders[idx];
    final now = DateTime.now().toIso8601String();
    products = products.map((prod) {
      final add = order.lineItems
          .where((li) => li.productId == prod.id)
          .fold<double>(0, (s, li) => s + li.quantity);
      if (add <= 0) return prod;
      return prod.copyWith(quantity: prod.quantity + add, updatedAt: now);
    }).toList();
    restockOrders = [...restockOrders]
      ..[idx] = RestockOrder(
        id: order.id,
        supplierId: order.supplierId,
        supplierName: order.supplierName,
        arrivalDate: order.arrivalDate,
        billingDate: order.billingDate,
        dueDate: order.dueDate,
        lineItems: order.lineItems,
        totalAmount: order.totalAmount,
        paidAmount: order.paidAmount,
        received: true,
        paymentHistory: order.paymentHistory,
      );
    _schedulePersist(immediate: true);
  }

  void paySupplierOrder(String orderId, double amount, [String? note]) {
    final idx = restockOrders.indexWhere((o) => o.id == orderId);
    if (idx < 0) return;
    final order = restockOrders[idx];
    final pay = amount.clamp(0, order.remainingDebt).toDouble();
    if (pay <= 0) return;

    restockOrders = [...restockOrders]
      ..[idx] = RestockOrder(
        id: order.id,
        supplierId: order.supplierId,
        supplierName: order.supplierName,
        arrivalDate: order.arrivalDate,
        billingDate: order.billingDate,
        dueDate: order.dueDate,
        lineItems: order.lineItems,
        totalAmount: order.totalAmount,
        paidAmount: order.paidAmount + pay,
        received: order.received,
        paymentHistory: [
          ...order.paymentHistory,
          SupplierPaymentRecord(
            id: uid('pay'),
            amount: pay,
            date: DateTime.now().toIso8601String(),
            note: note,
          ),
        ],
      );
    _schedulePersist(immediate: true);
  }

  // Daily Closing
  DayClosingMetrics computeClosingMetrics([String? targetDayKey]) {
    final dk = targetDayKey ?? dayKeyOf();
    final dayBills = bills.where((b) => b.dayKey == dk).toList();
    final dayNotes = creditNotes.where((c) => c.dayKey == dk).toList();
    final dayPayments = customerDebtPayments.where((p) => p.dayKey == dk).toList();

    double totalSales = 0;
    double cashSales = 0;
    double creditSales = 0;
    int creditCount = 0;
    double cogs = 0;

    for (final b in dayBills) {
      totalSales += b.total;
      if (b.isCredit) {
        creditSales += b.total;
        creditCount++;
      } else {
        cashSales += b.total;
      }
      for (final it in b.items) {
        cogs += it.purchasePrice * it.quantity;
      }
    }

    double totalRefunds = 0;
    double cashRefunds = 0;
    for (final cn in dayNotes) {
      totalRefunds += cn.totalRefund;
      final orig = bills.where((b) => b.id == cn.billId).firstOrNull;
      if (orig == null || !orig.isCredit) {
        cashRefunds += cn.totalRefund;
      }
    }

    final debtPaymentsTotal = dayPayments.fold<double>(0, (s, p) => s + p.amount);
    final gains = totalSales - totalRefunds - cogs;
    final expectedCash = cashSales + debtPaymentsTotal - cashRefunds;
    final openSupDebt = restockOrders.fold<double>(0, (s, o) => s + o.remainingDebt);

    return DayClosingMetrics(
      dayKey: dk,
      totalSales: totalSales,
      cashSales: cashSales,
      creditSales: creditSales,
      creditSalesCount: creditCount,
      debtPaymentsTotal: debtPaymentsTotal,
      totalRefunds: totalRefunds,
      cogs: cogs,
      dailyGains: gains,
      billCount: dayBills.length,
      expectedCash: expectedCash,
      openSupplierDebt: openSupDebt,
      isClosed: isDayLocked(dk),
    );
  }

  DailyClosing? closeToday(double countedCash) {
    if (!isOwner) return null;
    final dk = dayKeyOf();
    if (isDayLocked(dk)) return null;
    final m = computeClosingMetrics(dk);
    final closing = DailyClosing(
      id: uid('cls'),
      dayKey: dk,
      closedAt: DateTime.now().toIso8601String(),
      totalSales: m.totalSales,
      cashSales: m.cashSales,
      creditSales: m.creditSales,
      debtPaymentsTotal: m.debtPaymentsTotal,
      totalRefunds: m.totalRefunds,
      dailyGains: m.dailyGains,
      billCount: m.billCount,
      expectedCash: m.expectedCash,
      countedCash: countedCash,
      cashDifference: countedCash - m.expectedCash,
    );
    dailyClosings = [closing, ...dailyClosings];
    _schedulePersist(immediate: true);
    return closing;
  }

  // Settings & Cashiers
  void updateShopInfo({
    required String name,
    required String ownerName,
    required String address,
    required String phone,
    required int lowStockThreshold,
  }) {
    if (shop == null) return;
    shop = shop!.copyWith(
      name: name.trim(),
      ownerName: ownerName.trim(),
      address: address.trim(),
      phone: phone.trim(),
      lowStockThreshold: lowStockThreshold.clamp(1, 9999),
    );
    _schedulePersist();
  }

  void upsertCashier({String? id, required String name, required String pin, required bool active}) {
    if (id != null) {
      users = users
          .map((u) => u.id == id ? u.copyWith(name: name.trim(), pin: pin.trim(), active: active) : u)
          .toList();
    } else {
      users = [
        ...users,
        UserAccount(
          id: uid('usr'),
          name: name.trim(),
          role: UserRole.cashier,
          pin: pin.trim(),
          active: active,
          createdAt: DateTime.now().toIso8601String(),
        ),
      ];
    }
    _schedulePersist();
  }

  List<OwnerAlert> getOwnerAlerts() {
    if (!isOwner) return [];
    final alerts = <OwnerAlert>[];
    final def = (shop?.lowStockThreshold ?? 5).toDouble();
    final now = DateTime.now();

    for (final p in products) {
      final thresh = p.lowStockThreshold ?? def;
      if (p.quantity <= 0) {
        alerts.add(OwnerAlert(
          id: 'stk0_${p.id}',
          title: p.displayName,
          description: 'Stock: 0',
          isCritical: true,
        ));
      } else if (p.quantity <= thresh) {
        alerts.add(OwnerAlert(
          id: 'stklow_${p.id}',
          title: p.displayName,
          description: 'Stock: ${p.quantity} / $thresh',
          isCritical: false,
        ));
      }
    }

    for (final o in restockOrders) {
      if (o.isPaid) continue;
      final days = now.difference(DateTime.parse(o.billingDate)).inDays;
      if (days >= 30) {
        alerts.add(OwnerAlert(
          id: 'sup_${o.id}',
          title: o.supplierName,
          description: '${o.remainingDebt} DA (${days ~/ 30} mois)',
          isCritical: true,
        ));
      }
    }

    return alerts;
  }
}
