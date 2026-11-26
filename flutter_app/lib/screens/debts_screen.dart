import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/pos_models.dart';
import '../services/pos_store.dart';

class DebtsScreen extends StatefulWidget {
  final PosStore store;
  const DebtsScreen({super.key, required this.store});

  @override
  State<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends State<DebtsScreen> {
  Future<void> _addCustomerDialog() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nouveau client'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nom', border: OutlineInputBorder())),
            const SizedBox(height: 8),
            TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Téléphone', border: OutlineInputBorder())),
            const SizedBox(height: 8),
            TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes', border: OutlineInputBorder())),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(AppStrings.get(widget.store.language, 'cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(AppStrings.get(widget.store.language, 'save'))),
        ],
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      widget.store.addCustomer(nameCtrl.text, phoneCtrl.text, notesCtrl.text);
    }
    nameCtrl.dispose();
    phoneCtrl.dispose();
    notesCtrl.dispose();
  }

  Future<void> _recordCustomerPaymentDialog(Customer c) async {
    final amtCtrl = TextEditingController(text: '${c.balanceOwed}');
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Règlement — ${c.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Solde dû: ${formatDA(c.balanceOwed, widget.store.language)}'),
            const SizedBox(height: 10),
            TextField(
              controller: amtCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Montant (DA)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(labelText: 'Note', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(AppStrings.get(widget.store.language, 'cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(AppStrings.get(widget.store.language, 'save'))),
        ],
      ),
    );
    final amt = double.tryParse(amtCtrl.text) ?? 0;
    if (ok == true && amt > 0) {
      widget.store.recordCustomerDebtPayment(
        c.id,
        amt,
        noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
      );
    }
    amtCtrl.dispose();
    noteCtrl.dispose();
  }

  Future<void> _addSupplierDialog() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nouveau fournisseur'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nom', border: OutlineInputBorder())),
            const SizedBox(height: 8),
            TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Téléphone', border: OutlineInputBorder())),
            const SizedBox(height: 8),
            TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes', border: OutlineInputBorder())),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(AppStrings.get(widget.store.language, 'cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(AppStrings.get(widget.store.language, 'save'))),
        ],
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      widget.store.addSupplier(nameCtrl.text, phoneCtrl.text, notesCtrl.text);
    }
    nameCtrl.dispose();
    phoneCtrl.dispose();
    notesCtrl.dispose();
  }

  Future<void> _newRestockOrderDialog() async {
    if (widget.store.suppliers.isEmpty || widget.store.products.isEmpty) return;
    String supplierId = widget.store.suppliers.first.id;
    String productId = widget.store.products.first.id;
    final qtyCtrl = TextEditingController(text: '10');
    final priceCtrl = TextEditingController(text: '${widget.store.products.first.purchasePrice}');
    final lines = <RestockLineItem>[];
    bool paidNow = false;
    bool receivedNow = true;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Bon de réapprovisionnement'),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: supplierId,
                    decoration: const InputDecoration(labelText: 'Fournisseur', border: OutlineInputBorder(), isDense: true),
                    items: widget.store.suppliers.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name))).toList(),
                    onChanged: (v) => setDlgState(() => supplierId = v ?? supplierId),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: productId,
                    decoration: const InputDecoration(labelText: 'Produit', border: OutlineInputBorder(), isDense: true),
                    items: widget.store.products.map((p) => DropdownMenuItem(value: p.id, child: Text(p.displayName))).toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      final prod = widget.store.products.firstWhere((p) => p.id == v);
                      setDlgState(() {
                        productId = v;
                        priceCtrl.text = '${prod.purchasePrice}';
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: qtyCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Qté', border: OutlineInputBorder(), isDense: true),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: priceCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'P. Achat', border: OutlineInputBorder(), isDense: true),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonal(
                        onPressed: () {
                          final q = double.tryParse(qtyCtrl.text) ?? 0;
                          final pr = double.tryParse(priceCtrl.text) ?? 0;
                          if (q <= 0) return;
                          final prod = widget.store.products.firstWhere((p) => p.id == productId);
                          setDlgState(() {
                            lines.add(RestockLineItem(
                              productId: prod.id,
                              productName: prod.displayName,
                              quantity: q,
                              purchasePrice: pr,
                            ));
                          });
                        },
                        child: const Icon(Icons.add),
                      ),
                    ],
                  ),
                  ...lines.map((l) => ListTile(
                        dense: true,
                        title: Text(l.productName),
                        trailing: Text('${l.quantity} × ${l.purchasePrice} DA'),
                      )),
                  SwitchListTile(
                    value: receivedNow,
                    onChanged: (v) => setDlgState(() => receivedNow = v),
                    title: const Text('Reçu immédiatement (+Stock)'),
                  ),
                  SwitchListTile(
                    value: paidNow,
                    onChanged: (v) => setDlgState(() => paidNow = v),
                    title: const Text('Payé comptant'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(AppStrings.get(widget.store.language, 'cancel'))),
            FilledButton(
              onPressed: lines.isEmpty ? null : () => Navigator.pop(ctx, true),
              child: Text(AppStrings.get(widget.store.language, 'save')),
            ),
          ],
        ),
      ),
    );
    if (ok == true && lines.isNotEmpty) {
      widget.store.createRestockOrder(
        supplierId: supplierId,
        lineItems: lines,
        paidNow: paidNow,
        receivedNow: receivedNow,
      );
    }
    qtyCtrl.dispose();
    priceCtrl.dispose();
  }

  Future<void> _paySupplierOrderDialog(RestockOrder o) async {
    final amtCtrl = TextEditingController(text: '${o.remainingDebt}');
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Paiement — ${o.supplierName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Reste à payer: ${formatDA(o.remainingDebt, widget.store.language)}'),
            const SizedBox(height: 10),
            TextField(
              controller: amtCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Montant (DA)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(labelText: 'Note (partiel/total)', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(AppStrings.get(widget.store.language, 'cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(AppStrings.get(widget.store.language, 'save'))),
        ],
      ),
    );
    final amt = double.tryParse(amtCtrl.text) ?? 0;
    if (ok == true && amt > 0) {
      widget.store.paySupplierOrder(
        o.id,
        amt,
        noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
      );
    }
    amtCtrl.dispose();
    noteCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.store.language;

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            tabs: [
              Tab(text: AppStrings.get(lang, 'customers')),
              Tab(text: AppStrings.get(lang, 'suppliers')),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                // Customers Tab
                Scaffold(
                  floatingActionButton: FloatingActionButton(
                    onPressed: _addCustomerDialog,
                    child: const Icon(Icons.person_add),
                  ),
                  body: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
                    itemCount: widget.store.customers.length,
                    itemBuilder: (_, i) {
                      final c = widget.store.customers[i];
                      return Card(
                        child: ListTile(
                          title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${c.phone}${c.notes.isNotEmpty ? ' • ${c.notes}' : ''}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                formatDA(c.balanceOwed, lang),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: c.balanceOwed > 0
                                      ? Theme.of(context).colorScheme.error
                                      : Theme.of(context).colorScheme.primary,
                                ),
                              ),
                              if (c.balanceOwed > 0) ...[
                                const SizedBox(width: 8),
                                FilledButton.tonal(
                                  onPressed: () => _recordCustomerPaymentDialog(c),
                                  child: const Text('Encaisser'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                // Suppliers Tab
                Scaffold(
                  floatingActionButton: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FloatingActionButton.small(
                        heroTag: 'sup_add',
                        onPressed: _addSupplierDialog,
                        child: const Icon(Icons.store_mall_directory_outlined),
                      ),
                      const SizedBox(height: 8),
                      FloatingActionButton.extended(
                        heroTag: 'rst_add',
                        onPressed: _newRestockOrderDialog,
                        icon: const Icon(Icons.local_shipping_outlined),
                        label: const Text('Arrivage'),
                      ),
                    ],
                  ),
                  body: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 120),
                    itemCount: widget.store.restockOrders.length,
                    itemBuilder: (_, i) {
                      final o = widget.store.restockOrders[i];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(o.supplierName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                  Text(
                                    o.isPaid
                                        ? 'Payé'
                                        : o.isPartial
                                            ? 'Partiel (${formatDA(o.remainingDebt, lang)})'
                                            : 'Non payé (${formatDA(o.remainingDebt, lang)})',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: o.isPaid
                                          ? Theme.of(context).colorScheme.primary
                                          : Theme.of(context).colorScheme.error,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text('${o.arrivalDate} • Total: ${formatDA(o.totalAmount, lang)} • ${o.received ? 'Reçu' : 'En attente'}'),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                children: [
                                  if (!o.received)
                                    OutlinedButton(
                                      onPressed: () => widget.store.markRestockReceived(o.id),
                                      child: const Text('Marquer Reçu'),
                                    ),
                                  if (!o.isPaid)
                                    FilledButton.tonal(
                                      onPressed: () => _paySupplierOrderDialog(o),
                                      child: const Text('Payer'),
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
          ),
        ],
      ),
    );
  }
}
