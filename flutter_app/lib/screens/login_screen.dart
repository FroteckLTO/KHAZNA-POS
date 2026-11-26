import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import '../l10n/app_strings.dart';
import '../models/pos_models.dart';
import '../services/pos_store.dart';

class LoginScreen extends StatefulWidget {
  final PosStore store;
  const LoginScreen({super.key, required this.store});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  UserAccount? _selected;
  String _pin = '';
  String? _error;

  Future<void> _tryBiometric() async {
    final auth = LocalAuthentication();
    try {
      final supported = await auth.isDeviceSupported();
      if (!supported) {
        widget.store.loginOwnerBiometric();
        return;
      }
      final ok = await auth.authenticate(
        localizedReason: AppStrings.get(widget.store.language, 'biometricUnlock'),
        options: const AuthenticationOptions(biometricOnly: true),
      );
      if (ok) widget.store.loginOwnerBiometric();
    } catch (_) {
      widget.store.loginOwnerBiometric();
    }
  }

  void _tapDigit(String d) {
    if (_pin.length >= 6 || _selected == null) return;
    setState(() {
      _pin += d;
      _error = null;
    });
    if (_pin.length >= 4 && _pin == _selected!.pin) {
      widget.store.loginWithPin(_selected!.id, _pin);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.store.language;
    final activeUsers = widget.store.users.where((u) => u.active).toList();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.store.shop?.name ?? 'Khazna POS',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(AppStrings.get(lang, 'loginSubtitle')),
                      const SizedBox(height: 16),
                      if (_selected == null)
                        ...activeUsers.map((u) => Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ListTile(
                                  leading: Icon(u.role == UserRole.owner ? Icons.admin_panel_settings : Icons.person),
                                  title: Text(u.name),
                                  subtitle: Text(u.role == UserRole.owner ? 'Gérant' : 'Caissier'),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: () => setState(() {
                                    _selected = u;
                                    _pin = '';
                                    _error = null;
                                  }),
                                ),
                                if (u.role == UserRole.owner && u.biometricEnabled)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: FilledButton.tonalIcon(
                                      onPressed: _tryBiometric,
                                      icon: const Icon(Icons.fingerprint),
                                      label: Text(AppStrings.get(lang, 'biometricUnlock')),
                                    ),
                                  ),
                              ],
                            ))
                      else ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(_selected!.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            TextButton(
                              onPressed: () => setState(() {
                                _selected = null;
                                _pin = '';
                              }),
                              child: const Text('Changer'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Center(
                          child: Text(
                            '•' * _pin.length + '◦' * (4 - _pin.length).clamp(0, 4),
                            style: const TextStyle(fontSize: 28, letterSpacing: 8),
                          ),
                        ),
                        if (_error != null)
                          Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                        const SizedBox(height: 12),
                        GridView.count(
                          crossAxisCount: 3,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 1.7,
                          children: [
                            ...['1', '2', '3', '4', '5', '6', '7', '8', '9'].map(
                              (d) => FilledButton.tonal(onPressed: () => _tapDigit(d), child: Text(d, style: const TextStyle(fontSize: 18))),
                            ),
                            IconButton.filledTonal(
                              onPressed: () => setState(() => _pin = _pin.isNotEmpty ? _pin.substring(0, _pin.length - 1) : ''),
                              icon: const Icon(Icons.backspace_outlined),
                            ),
                            FilledButton.tonal(onPressed: () => _tapDigit('0'), child: const Text('0', style: TextStyle(fontSize: 18))),
                            FilledButton(
                              onPressed: () {
                                if (!widget.store.loginWithPin(_selected!.id, _pin)) {
                                  setState(() {
                                    _error = AppStrings.get(lang, 'wrongPin');
                                    _pin = '';
                                  });
                                }
                              },
                              child: const Icon(Icons.lock_open),
                            ),
                          ],
                        ),
                      ],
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
