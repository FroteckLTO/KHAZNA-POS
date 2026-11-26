import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../services/export_service.dart';
import '../services/pos_store.dart';

class ClosingScreen extends StatefulWidget {
  final PosStore store;
  const ClosingScreen({super.key, required this.store});

  @override
  State<ClosingScreen> createState() => _ClosingScreenState();
}

class _ClosingScreenState extends State<ClosingScreen> {
  final _countedCtrl = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _countedCtrl.dispose();
    super.dispose();
  }

  Future<void> _closeDay(double expectedCash) async {
    setState(() => _busy = true);
    final counted = double.tryParse(_countedCtrl.text) ?? expectedCash;
    final closed = widget.store.closeToday(counted);
    String? xlsxPath;
    if (closed != null) {
      xlsxPath = await ExportService.exportDailyXlsx(widget.store);
    }
    setState(() => _busy = false);
    if (mounted && xlsxPath != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Clôture enregistrée • $xlsxPath')),
      );
    }
  }

  Widget _metricTile(String label, String value, {Color? valueColor}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text(label)),
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: valueColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.store.language;
    final m = widget.store.computeClosingMetrics();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${AppStrings.get(lang, 'closingTitle')} (${m.dayKey})',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            Chip(
              label: Text(m.isClosed ? 'Verrouillée' : 'Ouverte'),
              backgroundColor: m.isClosed
                  ? Theme.of(context).colorScheme.errorContainer
                  : Theme.of(context).colorScheme.primaryContainer,
            ),
          ],
        ),
        const SizedBox(height: 10),
        _metricTile(AppStrings.get(lang, 'totalSalesDay'), formatDA(m.totalSales, lang)),
        _metricTile(
          AppStrings.get(lang, 'debtPayments'),
          formatDA(m.debtPaymentsTotal, lang),
          valueColor: Theme.of(context).colorScheme.primary,
        ),
        _metricTile('Ventes Espèces', formatDA(m.cashSales, lang)),
        _metricTile('Ventes Crédit (${m.creditSalesCount})', formatDA(m.creditSales, lang)),
        _metricTile('Avoirs / Remboursements', formatDA(m.totalRefunds, lang),
            valueColor: Theme.of(context).colorScheme.error),
        _metricTile(
          AppStrings.get(lang, 'dailyGains'),
          formatDA(m.dailyGains, lang),
          valueColor: Theme.of(context).colorScheme.primary,
        ),
        _metricTile(AppStrings.get(lang, 'expectedCash'), formatDA(m.expectedCash, lang)),
        if (m.openSupplierDebt > 0)
          Card(
            color: Theme.of(context).colorScheme.errorContainer,
            child: ListTile(
              leading: Icon(Icons.warning_amber, color: Theme.of(context).colorScheme.onErrorContainer),
              title: Text(
                'Dettes fournisseurs ouvertes: ${formatDA(m.openSupplierDebt, lang)}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onErrorContainer,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        if (!m.isClosed) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _countedCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: AppStrings.get(lang, 'countedCash'),
              hintText: '${m.expectedCash}',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy ? null : () => _closeDay(m.expectedCash),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            icon: const Icon(Icons.lock_clock),
            label: Text(AppStrings.get(lang, 'closeDayBtn')),
          ),
        ],
        if (widget.store.dailyClosings.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text('Historique des clôtures', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          ...widget.store.dailyClosings.map((c) => Card(
                child: ListTile(
                  title: Text(c.dayKey, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    'Ventes: ${formatDA(c.totalSales, lang)} • Dettes: ${formatDA(c.debtPaymentsTotal, lang)}',
                  ),
                  trailing: Text(formatDA(c.countedCash, lang), style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              )),
        ],
      ],
    );
  }
}
