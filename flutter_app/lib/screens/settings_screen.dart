import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/pos_models.dart';
import '../services/export_service.dart';
import '../services/pos_store.dart';

class SettingsScreen extends StatefulWidget {
  final PosStore store;
  const SettingsScreen({super.key, required this.store});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _shopCtrl;
  late final TextEditingController _ownerCtrl;
  late final TextEditingController _addrCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _threshCtrl;

  @override
  void initState() {
    super.initState();
    final s = widget.store.shop;
    _shopCtrl = TextEditingController(text: s?.name ?? '');
    _ownerCtrl = TextEditingController(text: s?.ownerName ?? '');
    _addrCtrl = TextEditingController(text: s?.address ?? '');
    _phoneCtrl = TextEditingController(text: s?.phone ?? '');
    _threshCtrl = TextEditingController(text: '${s?.lowStockThreshold ?? 5}');
  }

  @override
  void dispose() {
    _shopCtrl.dispose();
    _ownerCtrl.dispose();
    _addrCtrl.dispose();
    _phoneCtrl.dispose();
    _threshCtrl.dispose();
    super.dispose();
  }

  Future<void> _upsertCashierDialog({UserAccount? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final pinCtrl = TextEditingController(text: existing?.pin ?? '');
    bool active = existing?.active ?? true;
    String? err;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text(existing == null ? 'Nouveau caissier' : existing.name),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Nom', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: pinCtrl,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(labelText: 'PIN (4-6 chiffres)', border: OutlineInputBorder()),
              ),
              SwitchListTile(
                value: active,
                onChanged: (v) => setDlgState(() => active = v),
                title: const Text('Actif'),
              ),
              if (err != null)
                Text(err!, style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(AppStrings.get(widget.store.language, 'cancel'))),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty || !RegExp(r'^\d{4,6}$').hasMatch(pinCtrl.text.trim())) {
                  setDlgState(() => err = 'Nom et PIN (4-6 chiffres) requis');
                  return;
                }
                widget.store.upsertCashier(
                  id: existing?.id,
                  name: nameCtrl.text,
                  pin: pinCtrl.text,
                  active: active,
                );
                Navigator.pop(ctx);
              },
              child: Text(AppStrings.get(widget.store.language, 'save')),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    pinCtrl.dispose();
  }

  Future<void> _deleteAccountDialog() async {
    final pinCtrl = TextEditingController();
    String? err;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text(AppStrings.get(widget.store.language, 'deleteAccount')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Entrez le PIN du Gérant pour supprimer toutes les données.'),
              const SizedBox(height: 10),
              TextField(
                controller: pinCtrl,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'PIN Gérant', border: OutlineInputBorder()),
              ),
              if (err != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(err!, style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(AppStrings.get(widget.store.language, 'cancel'))),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
              onPressed: () async {
                final ok = await widget.store.deleteAllData(pinCtrl.text.trim());
                if (!ctx.mounted) return;
                if (ok) {
                  Navigator.pop(ctx);
                } else {
                  setDlgState(() => err = AppStrings.get(widget.store.language, 'wrongPin'));
                }
              },
              child: Text(AppStrings.get(widget.store.language, 'deleteAccount')),
            ),
          ],
        ),
      ),
    );
    pinCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.store.language;
    final cashiers = widget.store.users.where((u) => u.role == UserRole.cashier).toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Boutique', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                TextField(controller: _shopCtrl, decoration: InputDecoration(labelText: AppStrings.get(lang, 'shopName'), border: const OutlineInputBorder(), isDense: true)),
                const SizedBox(height: 8),
                TextField(controller: _ownerCtrl, decoration: InputDecoration(labelText: AppStrings.get(lang, 'ownerName'), border: const OutlineInputBorder(), isDense: true)),
                const SizedBox(height: 8),
                TextField(controller: _addrCtrl, decoration: InputDecoration(labelText: AppStrings.get(lang, 'address'), border: const OutlineInputBorder(), isDense: true)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(controller: _phoneCtrl, decoration: InputDecoration(labelText: AppStrings.get(lang, 'phone'), border: const OutlineInputBorder(), isDense: true)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _threshCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: AppStrings.get(lang, 'lowStockDefault'), border: const OutlineInputBorder(), isDense: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () {
                    widget.store.updateShopInfo(
                      name: _shopCtrl.text,
                      ownerName: _ownerCtrl.text,
                      address: _addrCtrl.text,
                      phone: _phoneCtrl.text,
                      lowStockThreshold: int.tryParse(_threshCtrl.text) ?? 5,
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Enregistré')),
                    );
                  },
                  child: Text(AppStrings.get(lang, 'save')),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Langue & Apparence', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                SegmentedButton<AppLanguage>(
                  segments: const [
                    ButtonSegment(value: AppLanguage.fr, label: Text('FR')),
                    ButtonSegment(value: AppLanguage.ar, label: Text('AR')),
                    ButtonSegment(value: AppLanguage.en, label: Text('EN')),
                  ],
                  selected: {lang},
                  onSelectionChanged: (s) => widget.store.setLanguage(s.first),
                ),
                const SizedBox(height: 10),
                SegmentedButton<AppThemeMode>(
                  segments: const [
                    ButtonSegment(value: AppThemeMode.light, label: Text('Clair')),
                    ButtonSegment(value: AppThemeMode.dark, label: Text('Sombre')),
                    ButtonSegment(value: AppThemeMode.system, label: Text('Auto')),
                  ],
                  selected: {widget.store.themeMode},
                  onSelectionChanged: (s) => widget.store.setThemeMode(s.first),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Caissiers', style: TextStyle(fontWeight: FontWeight.bold)),
                    TextButton.icon(
                      onPressed: () => _upsertCashierDialog(),
                      icon: const Icon(Icons.person_add),
                      label: const Text('Ajouter'),
                    ),
                  ],
                ),
                ...cashiers.map((c) => ListTile(
                      dense: true,
                      title: Text(c.name),
                      subtitle: Text(c.active ? 'Actif' : 'Désactivé'),
                      trailing: IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () => _upsertCashierDialog(existing: c),
                      ),
                    )),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Sauvegardes locales', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final p = await ExportService.exportDailyXlsx(widget.store);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(p)));
                          }
                        },
                        icon: const Icon(Icons.table_view),
                        label: const Text('XLSX'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final p = await ExportService.exportMonthlyZip(widget.store);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(p)));
                          }
                        },
                        icon: const Icon(Icons.archive_outlined),
                        label: const Text('ZIP'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
            side: BorderSide(color: Theme.of(context).colorScheme.error),
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: _deleteAccountDialog,
          icon: const Icon(Icons.delete_forever),
          label: Text(AppStrings.get(lang, 'deleteAccount')),
        ),
      ],
    );
  }
}
