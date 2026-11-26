import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/pos_models.dart';
import '../services/export_service.dart';
import '../services/pos_store.dart';
import '../widgets/scanner_dialog.dart';

class PosScreen extends StatefulWidget {
  final PosStore store;
  final String? selectedCategoryId;
  final ValueChanged<String?> onSelectCategory;

  const PosScreen({
    super.key,
    required this.store,
    required this.selectedCategoryId,
    required this.onSelectCategory,
  });

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final List<BillLineItem> _cart = [];
  String? _selectedSubCategoryId;

  @override
  void didUpdateWidget(covariant PosScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedCategoryId != widget.selectedCategoryId &&
        widget.selectedCategoryId == null) {
      _selectedSubCategoryId = null;
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  double get _cartTotal => _cart.fold<double>(0, (s, i) => s + i.total);

  void _addProduct(Product p) {
    if (widget.store.isDayLocked()) return;
    if (p.unitType == UnitType.kg || p.unitType == UnitType.gram) {
      _showWeighedDialog(p);
      return;
    }
    setState(() {
      final idx = _cart.indexWhere((it) => !it.isOther && it.productId == p.id);
      if (idx >= 0) {
        final existing = _cart[idx];
        final qty = existing.quantity + 1;
        _cart[idx] = existing.copyWith(quantity: qty, total: qty * existing.unitPrice);
      } else {
        _cart.add(BillLineItem(
          id: PosStore.uid('li'),
          productId: p.id,
          name: p.displayName,
          barcode: p.barcode,
          unitType: p.unitType,
          quantity: 1,
          purchasePrice: p.purchasePrice,
          unitPrice: p.sellingPrice,
          total: p.sellingPrice,
        ));
      }
    });
  }

  Future<void> _scanBarcode() async {
    final code = await BarcodeScannerDialog.show(
      context,
      AppStrings.get(widget.store.language, 'scan'),
    );
    if (code == null) return;
    final found = widget.store.products.where((p) => p.barcode == code).firstOrNull;
    if (found != null) {
      _addProduct(found);
    } else {
      setState(() => _searchCtrl.text = code);
    }
  }

  Future<void> _showOtherDialog() async {
    final ctrl = TextEditingController();
    final price = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Autre'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Prix (DA)', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, double.tryParse(ctrl.text)),
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
    if (price != null && price > 0) {
      setState(() {
        _cart.add(BillLineItem(
          id: PosStore.uid('li'),
          name: 'Autre',
          quantity: 1,
          purchasePrice: 0,
          unitPrice: price,
          total: price,
          isOther: true,
        ));
      });
    }
  }

  Future<void> _showWeighedDialog(Product p) async {
    final qtyCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(p.name),
        content: TextField(
          controller: qtyCtrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: p.unitType == UnitType.kg ? 'Poids (kg)' : 'Poids (g)',
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ajouter')),
        ],
      ),
    );
    final qty = double.tryParse(qtyCtrl.text) ?? 0;
    if (ok == true && qty > 0) {
      setState(() {
        _cart.add(BillLineItem(
          id: PosStore.uid('li'),
          productId: p.id,
          name: p.displayName,
          unitType: p.unitType,
          quantity: qty,
          purchasePrice: p.purchasePrice,
          unitPrice: p.sellingPrice,
          total: qty * p.sellingPrice,
        ));
      });
    }
  }

  Future<void> _checkout({required bool isCredit}) async {
    if (_cart.isEmpty) return;
    String? customerId;
    if (isCredit) {
      if (widget.store.customers.isEmpty) return;
      customerId = widget.store.customers.first.id;
      customerId = await showDialog<String>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: const Text('Client'),
          children: widget.store.customers
              .map((c) => SimpleDialogOption(
                    onPressed: () => Navigator.pop(ctx, c.id),
                    child: Text('${c.name} (${formatDA(c.balanceOwed, widget.store.language)})'),
                  ))
              .toList(),
        ),
      );
      if (customerId == null) return;
    }

    final bill = widget.store.createSaleBill(
      items: List.of(_cart),
      isCredit: isCredit,
      customerId: customerId,
    );
    if (bill != null) {
      setState(() => _cart.clear());
      if (mounted && widget.store.shop != null) {
        await ExportService.printBill58mm(bill, widget.store.shop!, widget.store.language);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.store.language;
    final query = _searchCtrl.text.trim().toLowerCase();
    final rootCats = widget.store.rootCategories;
    final activeSubs = widget.selectedCategoryId != null && widget.selectedCategoryId != '__ALL__'
        ? widget.store.subCategoriesFor(widget.selectedCategoryId!)
        : <Category>[];

    final filteredProducts = query.isNotEmpty
        ? widget.store.products.where((p) => p.name.toLowerCase().contains(query) || p.barcode.toLowerCase().contains(query)).toList()
        : widget.selectedCategoryId == '__ALL__'
            ? widget.store.products
            : widget.selectedCategoryId != null
                ? widget.store.products.where((p) {
                    if (p.categoryId != widget.selectedCategoryId) return false;
                    if (_selectedSubCategoryId != null && p.subCategoryId != _selectedSubCategoryId) return false;
                    return true;
                  }).toList()
                : <Product>[];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: 'Nom ou code-barres...',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: _scanBarcode,
                icon: const Icon(Icons.qr_code_scanner),
                label: Text(AppStrings.get(lang, 'scan')),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _showOtherDialog,
                child: Text(AppStrings.get(lang, 'autre')),
              ),
            ],
          ),
        ),
        Expanded(
          child: query.isEmpty && widget.selectedCategoryId == null
              ? ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(AppStrings.get(lang, 'categories'), style: const TextStyle(fontWeight: FontWeight.bold)),
                        TextButton(
                          onPressed: () => widget.onSelectCategory('__ALL__'),
                          child: Text(AppStrings.get(lang, 'allCategories')),
                        ),
                      ],
                    ),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: rootCats.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.6,
                      ),
                      itemBuilder: (ctx, i) {
                        final cat = rootCats[i];
                        final count = widget.store.products.where((p) => p.categoryId == cat.id).length;
                        return Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              setState(() => _selectedSubCategoryId = null);
                              widget.onSelectCategory(cat.id);
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Icon(Icons.folder_open),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(cat.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
                                      Text('$count', style: Theme.of(context).textTheme.bodySmall),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        children: [
                          TextButton.icon(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _selectedSubCategoryId = null);
                              widget.onSelectCategory(null);
                            },
                            icon: const Icon(Icons.arrow_back),
                            label: Text(AppStrings.get(lang, 'categories')),
                          ),
                        ],
                      ),
                    ),
                    if (activeSubs.isNotEmpty)
                      SizedBox(
                        height: 44,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          children: [
                            ChoiceChip(
                              label: Text(AppStrings.get(lang, 'allSubCategories')),
                              selected: _selectedSubCategoryId == null,
                              onSelected: (_) => setState(() => _selectedSubCategoryId = null),
                            ),
                            ...activeSubs.map((s) => Padding(
                                  padding: const EdgeInsets.only(left: 8),
                                  child: ChoiceChip(
                                    label: Text(s.name),
                                    selected: _selectedSubCategoryId == s.id,
                                    onSelected: (_) => setState(() => _selectedSubCategoryId = s.id),
                                  ),
                                )),
                          ],
                        ),
                      ),
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: filteredProducts.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 1.5,
                        ),
                        itemBuilder: (ctx, i) {
                          final p = filteredProducts[i];
                          return Card(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => _addProduct(p),
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(p.displayName, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(formatDA(p.sellingPrice, lang), style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)),
                                        Text('${p.quantity}', style: Theme.of(context).textTheme.bodySmall),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
        ),
        // Bottom Cart Bar
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${AppStrings.get(lang, 'cart')} (${_cart.length})'),
                    Text(
                      formatDA(_cartTotal, lang),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              if (widget.store.isOwner) ...[
                OutlinedButton(
                  onPressed: _cart.isEmpty ? null : () => _checkout(isCredit: true),
                  child: Text(AppStrings.get(lang, 'payCredit')),
                ),
                const SizedBox(width: 8),
              ],
              FilledButton(
                onPressed: _cart.isEmpty ? null : () => _checkout(isCredit: false),
                child: Text(AppStrings.get(lang, 'payCash')),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
