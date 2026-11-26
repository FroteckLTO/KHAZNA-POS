import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../models/pos_models.dart';
import '../services/pos_store.dart';

class OnboardingScreen extends StatefulWidget {
  final PosStore store;
  const OnboardingScreen({super.key, required this.store});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _shopCtrl = TextEditingController();
  final _ownerCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _threshCtrl = TextEditingController(text: '5');
  bool _seedDemo = true;
  String? _error;

  @override
  void dispose() {
    _shopCtrl.dispose();
    _ownerCtrl.dispose();
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    _pinCtrl.dispose();
    _threshCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final pin = _pinCtrl.text.trim();
    if (_shopCtrl.text.trim().isEmpty || _ownerCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Nom du magasin et du gérant requis.');
      return;
    }
    if (!RegExp(r'^\d{4,6}$').hasMatch(pin)) {
      setState(() => _error = 'Le code PIN doit contenir 4 à 6 chiffres.');
      return;
    }
    widget.store.setupShop(
      shopName: _shopCtrl.text,
      ownerName: _ownerCtrl.text,
      address: _addressCtrl.text,
      phone: _phoneCtrl.text,
      ownerPin: pin,
      lowStockThreshold: int.tryParse(_threshCtrl.text) ?? 5,
      seedDemo: _seedDemo,
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.store.language;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              AppStrings.get(lang, 'onboardingTitle'),
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          SegmentedButton<AppLanguage>(
                            segments: const [
                              ButtonSegment(value: AppLanguage.fr, label: Text('FR')),
                              ButtonSegment(value: AppLanguage.ar, label: Text('AR')),
                              ButtonSegment(value: AppLanguage.en, label: Text('EN')),
                            ],
                            selected: {lang},
                            onSelectionChanged: (s) => widget.store.setLanguage(s.first),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _shopCtrl,
                        decoration: InputDecoration(labelText: AppStrings.get(lang, 'shopName'), border: const OutlineInputBorder()),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _ownerCtrl,
                        decoration: InputDecoration(labelText: AppStrings.get(lang, 'ownerName'), border: const OutlineInputBorder()),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _addressCtrl,
                        decoration: InputDecoration(labelText: AppStrings.get(lang, 'address'), border: const OutlineInputBorder()),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(labelText: AppStrings.get(lang, 'phone'), border: const OutlineInputBorder()),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _pinCtrl,
                              obscureText: true,
                              maxLength: 6,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(labelText: AppStrings.get(lang, 'ownerPin'), border: const OutlineInputBorder()),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _threshCtrl,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(labelText: AppStrings.get(lang, 'lowStockDefault'), border: const OutlineInputBorder()),
                            ),
                          ),
                        ],
                      ),
                      SwitchListTile(
                        value: _seedDemo,
                        onChanged: (v) => setState(() => _seedDemo = v),
                        title: Text(AppStrings.get(lang, 'seedDemo')),
                      ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                        ),
                      FilledButton(
                        onPressed: _submit,
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                        child: Text(AppStrings.get(lang, 'startShop')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
