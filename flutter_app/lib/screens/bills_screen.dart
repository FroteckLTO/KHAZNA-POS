import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/pos_models.dart';
import '../services/export_service.dart';
import '../services/pos_store.dart';
import '../widgets/scanner_dialog.dart';

class BillsScreen extends StatefulWidget {
  final PosStore store;
  const BillsScreen({super.key, required this.store});

  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends State<BillsScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _showEditBillDialog(Bill bill) async {
    final lang = widget.store.language;
    final items = bill.items.map((e) => e).toList();
    final addSearchCtrl = TextEditingController();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          void addProd(Product p) {
            final idx = items.indexWhere((it) => !it.isOther && it.productId == p.id);
            setSheetState(() {
              if (idx >= 0) {
                final cur = items[idx];
                final q = cur.quantity + 1;
                items[idx] = cur.copyWith(quantity: q, total: q * cur.unitPrice);
              } else {
                items.add(BillLineItem(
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

          final q = addSearchCtrl.text.trim().toLowerCase();
          final matches = q.isEmpty
              ? <Product>[]
              : widget.store.products
                  .where((p) =>
                      p.name.toLowerCase().contains(q) ||
                      p.barcode.toLowerCase().contains(q))
                  .take(6)
                  .toList();
          final total = items.fold<double>(0, (s, i) => s + i.total);

          return Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      bill.billNumber,
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: addSearchCtrl,
                        onChanged: (_) => setSheetState(() {}),
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.add_shopping_cart),
                          hintText: 'Ajouter produit / code-barres...',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      onPressed: () async {
                        final code = await BarcodeScannerDialog.show(
                          ctx,
                          AppStrings.get(lang, 'scan'),
                        );
                        if (code == null) return;
                        final found = widget.store.products
                            .where((p) => p.barcode == code)
                            .firstOrNull;
                        if (found != null) {
                          addProd(found);
                        } else {
                          addSearchCtrl.text = code;
                          setSheetState(() {});
                        }
                      },
                      icon: const Icon(Icons.qr_code_scanner),
                    ),
                  ],
                ),
                if (matches.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    constraints: const BoxConstraints(maxHeight: 150),
                    decoration: BoxDecoration(
                      border: Border.all(color: Theme.of(ctx).dividerColor),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: matches.length,
                      itemBuilder: (_, i) {
                        final p = matches[i];
                        return ListTile(
                          dense: true,
                          title: Text(p.displayName),
                          trailing: Text(formatDA(p.sellingPrice, lang)),
                          onTap: () {
                            addProd(p);
                            addSearchCtrl.clear();
                          },
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 10),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final it = items[i];
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(it.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text('${formatDA(it.unitPrice, lang)} × ${it.quantity}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline),
                              onPressed: () {
                                setSheetState(() {
                                  if (it.quantity > 1) {
                                    final nq = it.quantity - 1;
                                    items[i] = it.copyWith(quantity: nq, total: nq * it.unitPrice);
                                  } else {
                                    items.removeAt(i);
                                  }
                                });
                              },
                            ),
                            Text(formatDA(it.total, lang), style: const TextStyle(fontWeight: FontWeight.bold)),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: () {
                                setSheetState(() {
                                  final nq = it.quantity + 1;
                                  items[i] = it.copyWith(quantity: nq, total: nq * it.unitPrice);
                                });
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: items.isEmpty ? null : () => Navigator.pop(ctx, true),
                  child: Text('${AppStrings.get(lang, 'save')} • ${formatDA(total, lang)}'),
                ),
              ],
            ),
          );
        },
      ),
    );

    addSearchCtrl.dispose();
    if (saved == true && items.isNotEmpty) {
      widget.store.updateBillItems(bill.id, items);
    }
  }

  Future<void> _showCreditNoteDialog(Bill bill) async {
    final lang = widget.store.language;
    final retQty = <String, double>{for (final it in bill.items) it.id: 0};
    bool isFull = false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text('Avoir — ${bill.billNumber}'),
          content: SizedBox(
            width: 340,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    value: isFull,
                    onChanged: (v) => setDlgState(() => isFull = v),
                    title: const Text('Annulation totale'),
                  ),
                  if (!isFull)
                    ...bill.items.map((it) {
                      final cur = retQty[it.id] ?? 0;
                      return Row(
                        children: [
                          Expanded(child: Text('${it.name} (max ${it.quantity})')),
                          IconButton(
                            icon: const Icon(Icons.remove),
                            onPressed: cur > 0
                                ? () => setDlgState(() => retQty[it.id] = (cur - 1).clamp(0, it.quantity))
                                : null,
                          ),
                          Text('$cur'),
                          IconButton(
                            icon: const Icon(Icons.add),
                            onPressed: cur < it.quantity
                                ? () => setDlgState(() => retQty[it.id] = (cur + 1).clamp(0, it.quantity))
                                : null,
                          ),
                        ],
                      );
                    }),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(AppStrings.get(lang, 'cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(AppStrings.get(lang, 'save'))),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      widget.store.issueCreditNote(bill, retQty, isFull);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.store.language;
    final isOwner = widget.store.isOwner;
    final uid = widget.store.currentUserId;
    final q = _searchCtrl.text.trim().toLowerCase();

    final visibleBills = widget.store.bills.where((b) {
      if (!isOwner && b.cashierId != uid) return false;
      if (q.isNotEmpty) {
        return b.billNumber.toLowerCase().contains(q) ||
            (b.customerName?.toLowerCase().contains(q) ?? false);
      }
      return true;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: '${AppStrings.get(lang, 'billsTitle')}...',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              isDense: true,
            ),
          ),
        ),
        Expanded(
          child: visibleBills.isEmpty
              ? Center(child: Text(AppStrings.get(lang, 'billsTitle')))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  itemCount: visibleBills.length,
                  itemBuilder: (_, i) {
                    final b = visibleBills[i];
                    final locked = widget.store.isDayLocked(b.dayKey);
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    b.billNumber,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                                Text(
                                  formatDA(b.total, lang),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${b.date.substring(0, 16)} • ${b.cashierName}'
                              '${b.isCredit ? ' • Crédit (${b.customerName ?? ''})' : ''}'
                              '${b.isCancelled ? ' • ANNULÉE' : ''}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: widget.store.shop == null
                                      ? null
                                      : () => ExportService.printBill58mm(b, widget.store.shop!, lang),
                                  icon: const Icon(Icons.print, size: 16),
                                  label: const Text('PDF 58mm'),
                                ),
                                if (isOwner && !b.isCancelled && !locked) ...[
                                  OutlinedButton.icon(
                                    onPressed: () => _showEditBillDialog(b),
                                    icon: const Icon(Icons.edit, size: 16),
                                    label: const Text('Modifier'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => _showCreditNoteDialog(b),
                                    icon: const Icon(Icons.assignment_return, size: 16),
                                    label: const Text('Avoir'),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (isOwner && widget.store.creditNotes.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Avoirs (${widget.store.creditNotes.length})', style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(
                  formatDA(
                    widget.store.creditNotes.fold<double>(0, (s, c) => s + c.totalRefund),
                    lang,
                  ),
                  style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
