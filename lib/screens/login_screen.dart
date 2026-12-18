import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_palette.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.api, required this.onLoggedIn});
  final ApiService api;
  final VoidCallback onLoggedIn;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_loading || !_form.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });
    try {
      await widget.api.login(_username.text.trim(), _password.text);
      if (mounted) widget.onLoggedIn();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420),
        child: Form(key: _form, child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.restaurant_menu, size: 68, color: AppPalette.primary),
            const SizedBox(height: 20),
            const Text('Teman Memasak', textAlign: TextAlign.center,
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            const Text('Masuk untuk mulai memasak menu favoritmu.', textAlign: TextAlign.center),
            const SizedBox(height: 32),
            TextFormField(controller: _username, enabled: !_loading,
              decoration: const InputDecoration(labelText: 'Username', prefixIcon: Icon(Icons.person_outline)),
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.username],
              validator: (v) => v == null || v.trim().isEmpty ? 'Isi username.' : null),
            const SizedBox(height: 16),
            TextFormField(controller: _password, enabled: !_loading, obscureText: _obscure,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) => _login(),
              decoration: InputDecoration(labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(onPressed: () => setState(() => _obscure = !_obscure),
                  tooltip: _obscure ? 'Tampilkan password' : 'Sembunyikan password',
                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined))),
              validator: (v) => v == null || v.isEmpty ? 'Isi password.' : null),
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 16),
              child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
            const SizedBox(height: 24),
            FilledButton(onPressed: _loading ? null : _login,
              child: _loading ? const SizedBox(width: 22, height: 22,
                child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Masuk')),
            const SizedBox(height: 20),
            const Text('Akun demo: chef / masak123', textAlign: TextAlign.center,
              style: TextStyle(color: AppPalette.muted)),
          ],
        )),
      ),
    ))),
  );
}
