import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/pos_models.dart';
import '../services/pos_store.dart';
import '../widgets/scanner_dialog.dart';

class StockScreen extends StatefulWidget {
  final PosStore store;
  const StockScreen({super.key, required this.store});

  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  final _searchCtrl = TextEditingController();
  String? _filterCategoryId;
  String? _filterSubCategoryId;
  bool _lowOnly = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _showCategoriesManager() async {
    final lang = widget.store.language;
    final nameCtrl = TextEditingController();
    String? parentForNew;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          final roots = widget.store.rootCategories;
          return AlertDialog(
            title: Text(AppStrings.get(lang, 'manageCategories')),
            content: SizedBox(
              width: 360,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String?>(
                      value: parentForNew,
                      decoration: InputDecoration(
                        labelText: AppStrings.get(lang, 'categories'),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text('-- ${AppStrings.get(lang, 'categories')} --'),
                        ),
                        ...roots.map((r) => DropdownMenuItem<String?>(
                              value: r.id,
                              child: Text('↳ ${AppStrings.get(lang, 'subCategory')}: ${r.name}'),
                            )),
                      ],
                      onChanged: (v) => setDlgState(() => parentForNew = v),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: nameCtrl,
                            decoration: const InputDecoration(
                              hintText: 'Nom...',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: () {
                            if (nameCtrl.text.trim().isEmpty) return;
                            widget.store.addCategory(nameCtrl.text, parentId: parentForNew);
                            nameCtrl.clear();
                            setDlgState(() {});
                          },
                          child: const Icon(Icons.add),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...roots.map((root) {
                      final subs = widget.store.subCategoriesFor(root.id);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ListTile(
                            dense: true,
                            title: Text(root.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline, size: 18),
                              onPressed: () {
                                widget.store.deleteCategory(root.id);
                                setDlgState(() {});
                              },
                            ),
                          ),
                          ...subs.map((sub) => Padding(
                                padding: const EdgeInsets.only(left: 20),
                                child: ListTile(
                                  dense: true,
                                  leading: const Icon(Icons.subdirectory_arrow_right, size: 16),
                                  title: Text(sub.name),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete_outline, size: 18),
                                    onPressed: () {
                                      widget.store.deleteCategory(sub.id);
                                      setDlgState(() {});
                                    },
                                  ),
                                ),
                              )),
                        ],
                      );
                    }),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
            ],
          );
        },
      ),
    );
    nameCtrl.dispose();
  }

  Future<void> _showProductDialog({Product? existing, bool asVariant = false}) async {
    final lang = widget.store.language;
    final roots = widget.store.rootCategories;
    final barcodeCtrl = TextEditingController(text: asVariant ? '' : (existing?.barcode ?? ''));
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final variantCtrl = TextEditingController(text: asVariant ? '' : (existing?.variantLabel ?? ''));
    final buyCtrl = TextEditingController(text: existing != null ? '${existing.purchasePrice}' : '');
    final sellCtrl = TextEditingController(text: existing != null ? '${existing.sellingPrice}' : '');
    final qtyCtrl = TextEditingController(text: existing != null && !asVariant ? '${existing.quantity}' : '0');
    final threshCtrl = TextEditingController(
      text: existing?.lowStockThreshold != null ? '${existing!.lowStockThreshold}' : '',
    );

    String catId = existing?.categoryId ?? (roots.firstOrNull?.id ?? '');
    String? subId = existing?.subCategoryId;
    UnitType unitType = existing?.unitType ?? UnitType.unit;
    String? err;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          final subs = widget.store.subCategoriesFor(catId);
          if (subId != null && !subs.any((s) => s.id == subId)) {
            subId = null;
          }

          return AlertDialog(
            title: Text(existing == null || asVariant ? AppStrings.get(lang, 'addProduct') : existing.name),
            content: SizedBox(
              width: 380,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: barcodeCtrl,
                            enabled: unitType == UnitType.unit,
                            decoration: const InputDecoration(labelText: 'Code-barres', border: OutlineInputBorder(), isDense: true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          onPressed: unitType == UnitType.unit
                              ? () async {
                                  final code = await BarcodeScannerDialog.show(ctx, AppStrings.get(lang, 'scan'));
                                  if (code != null) barcodeCtrl.text = code;
                                }
                              : null,
                          icon: const Icon(Icons.qr_code_scanner),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Nom', border: OutlineInputBorder(), isDense: true),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: variantCtrl,
                      decoration: const InputDecoration(labelText: 'Variante (ex: 1.5L, L)', border: OutlineInputBorder(), isDense: true),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: roots.any((r) => r.id == catId) ? catId : null,
                      decoration: InputDecoration(labelText: AppStrings.get(lang, 'categories'), border: const OutlineInputBorder(), isDense: true),
                      items: roots.map((r) => DropdownMenuItem(value: r.id, child: Text(r.name))).toList(),
                      onChanged: (v) => setDlgState(() {
                        catId = v ?? '';
                        subId = null;
                      }),
                    ),
                    if (subs.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String?>(
                        value: subId,
                        decoration: InputDecoration(labelText: AppStrings.get(lang, 'subCategory'), border: const OutlineInputBorder(), isDense: true),
                        items: [
                          const DropdownMenuItem<String?>(value: null, child: Text('—')),
                          ...subs.map((s) => DropdownMenuItem<String?>(value: s.id, child: Text(s.name))),
                        ],
                        onChanged: (v) => setDlgState(() => subId = v),
                      ),
                    ],
                    const SizedBox(height: 10),
                    DropdownButtonFormField<UnitType>(
                      value: unitType,
                      decoration: const InputDecoration(labelText: 'Unité', border: OutlineInputBorder(), isDense: true),
                      items: const [
                        DropdownMenuItem(value: UnitType.unit, child: Text('Unité')),
                        DropdownMenuItem(value: UnitType.kg, child: Text('KG')),
                        DropdownMenuItem(value: UnitType.gram, child: Text('Gramme')),
                      ],
                      onChanged: (v) => setDlgState(() => unitType = v ?? UnitType.unit),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: buyCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Achat (DA)', border: OutlineInputBorder(), isDense: true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: sellCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Vente (DA)', border: OutlineInputBorder(), isDense: true),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: qtyCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Quantité', border: OutlineInputBorder(), isDense: true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: threshCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Seuil alerte', border: OutlineInputBorder(), isDense: true),
                          ),
                        ),
                      ],
                    ),
                    if (err != null) ...[
                      const SizedBox(height: 8),
                      Text(err!, style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: Text(AppStrings.get(lang, 'cancel'))),
              FilledButton(
                onPressed: () {
                  if (nameCtrl.text.trim().isEmpty) {
                    setDlgState(() => err = 'Nom requis');
                    return;
                  }
                  final prod = Product(
                    id: (existing == null || asVariant) ? PosStore.uid('prd') : existing.id,
                    barcode: unitType == UnitType.unit ? barcodeCtrl.text.trim() : '',
                    name: nameCtrl.text.trim(),
                    variantLabel: variantCtrl.text.trim().isEmpty ? null : variantCtrl.text.trim(),
                    purchasePrice: double.tryParse(buyCtrl.text) ?? 0,
                    sellingPrice: double.tryParse(sellCtrl.text) ?? 0,
                    quantity: double.tryParse(qtyCtrl.text) ?? 0,
                    lowStockThreshold: double.tryParse(threshCtrl.text),
                    categoryId: catId,
                    subCategoryId: subId,
                    unitType: unitType,
                    updatedAt: DateTime.now().toIso8601String(),
                  );
                  final res = widget.store.upsertProduct(prod);
                  if (res != null) {
                    setDlgState(() => err = res);
                  } else {
                    Navigator.pop(ctx);
                  }
                },
                child: Text(AppStrings.get(lang, 'save')),
              ),
            ],
          );
        },
      ),
    );

    barcodeCtrl.dispose();
    nameCtrl.dispose();
    variantCtrl.dispose();
    buyCtrl.dispose();
    sellCtrl.dispose();
    qtyCtrl.dispose();
    threshCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.store.language;
    final roots = widget.store.rootCategories;
    final subs = _filterCategoryId != null ? widget.store.subCategoriesFor(_filterCategoryId!) : <Category>[];
    final defThresh = (widget.store.shop?.lowStockThreshold ?? 5).toDouble();
    final q = _searchCtrl.text.trim().toLowerCase();

    final list = widget.store.products.where((p) {
      if (_filterCategoryId != null && p.categoryId != _filterCategoryId) return false;
      if (_filterSubCategoryId != null && p.subCategoryId != _filterSubCategoryId) return false;
      if (_lowOnly && p.quantity > (p.lowStockThreshold ?? defThresh)) return false;
      if (q.isNotEmpty) {
        return p.name.toLowerCase().contains(q) || p.barcode.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showProductDialog(),
        icon: const Icon(Icons.add),
        label: Text(AppStrings.get(lang, 'addProduct')),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: '${AppStrings.get(lang, 'stockTitle')}...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _showCategoriesManager,
                  icon: const Icon(Icons.category_outlined, size: 18),
                  label: Text(AppStrings.get(lang, 'manageCategories')),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('Alerte stock'),
                    selected: _lowOnly,
                    onSelected: (v) => setState(() => _lowOnly = v),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(AppStrings.get(lang, 'allCategories')),
                    selected: _filterCategoryId == null,
                    onSelected: (_) => setState(() {
                      _filterCategoryId = null;
                      _filterSubCategoryId = null;
                    }),
                  ),
                  ...roots.map((c) => Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: ChoiceChip(
                          label: Text(c.name),
                          selected: _filterCategoryId == c.id,
                          onSelected: (_) => setState(() {
                            _filterCategoryId = c.id;
                            _filterSubCategoryId = null;
                          }),
                        ),
                      )),
                ],
              ),
            ),
          ),
          if (subs.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: Text(AppStrings.get(lang, 'allSubCategories')),
                      selected: _filterSubCategoryId == null,
                      onSelected: (_) => setState(() => _filterSubCategoryId = null),
                    ),
                    ...subs.map((s) => Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: ChoiceChip(
                            label: Text(s.name),
                            selected: _filterSubCategoryId == s.id,
                            onSelected: (_) => setState(() => _filterSubCategoryId = s.id),
                          ),
                        )),
                  ],
                ),
              ),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 84),
              itemCount: list.length,
              itemBuilder: (_, i) {
                final p = list[i];
                final thresh = p.lowStockThreshold ?? defThresh;
                final isEmpty = p.quantity <= 0;
                final isLow = p.quantity <= thresh;
                final catName = widget.store.categories.where((c) => c.id == p.categoryId).firstOrNull?.name ?? '';
                final subName = p.subCategoryId != null
                    ? widget.store.categories.where((c) => c.id == p.subCategoryId).firstOrNull?.name
                    : null;

                return Card(
                  child: ListTile(
                    title: Text(p.displayName, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                      '$catName${subName != null ? ' › $subName' : ''}'
                      '${p.barcode.isNotEmpty ? ' • ${p.barcode}' : ''}\n'
                      'Achat: ${formatDA(p.purchasePrice, lang)} • Vente: ${formatDA(p.sellingPrice, lang)}',
                    ),
                    isThreeLine: true,
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${p.quantity}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: isEmpty
                                ? Theme.of(context).colorScheme.error
                                : isLow
                                    ? Colors.orange
                                    : Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              onTap: () => _showProductDialog(existing: p, asVariant: true),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(Icons.copy_outlined, size: 18),
                              ),
                            ),
                            InkWell(
                              onTap: () => _showProductDialog(existing: p),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(Icons.edit_outlined, size: 18),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
