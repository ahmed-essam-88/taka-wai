import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/brand.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../core/widgets/common.dart';
import '../domain/auth_service.dart';

final authServiceProvider = Provider<AuthService>((ref) => UnavailableAuthService());

final authUserProvider = StreamProvider<AuthUser?>((ref) async* {
  final s = ref.watch(authServiceProvider);
  yield s.current;
  yield* s.changes;
});

class AuthPage extends ConsumerStatefulWidget {
  const AuthPage({super.key});
  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _signup = false;
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() f, {String? okKey}) async {
    final l = L.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await f();
      if (okKey != null && mounted) showSnack(context, l.t(okKey));
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = l.t(e.key));
    } catch (_) {
      if (mounted) setState(() => _error = l.t('auth_err_generic'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final svc = ref.watch(authServiceProvider);
    final user = ref.watch(authUserProvider).value;
    return Scaffold(
      appBar: AppBar(title: Text(l.t('auth_title'))),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        const Center(child: BrandMark(size: 72)),
        const SizedBox(height: 16),
        if (!svc.available) ...[
          InfoBanner(text: l.t('auth_unavailable'), icon: Icons.cloud_off_rounded),
          const SizedBox(height: 14),
          PremiumCard(child: Row(children: [
            const Icon(Icons.person_outline_rounded, color: Brand.blue),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.t('auth_guest'), style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(l.t('auth_guest_sub'), style: TextStyle(color: Colors.grey.shade600, fontSize: 12.5)),
            ])),
          ])),
        ] else if (user != null) ...[
          PremiumCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.t('auth_signed_in'), style: const TextStyle(color: Brand.green, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(user.email),
            const SizedBox(height: 6),
            Text(user.verified ? l.t('auth_verified') : l.t('auth_verify_pending'),
                style: TextStyle(color: user.verified ? Brand.green : Brand.orange, fontSize: 12.5)),
          ])),
          const SizedBox(height: 12),
          if (!user.verified) ...[
            OutlinedButton(onPressed: _busy ? null : () => _run(svc.resendVerification, okKey: 'auth_verify_sent'), child: Text(l.t('auth_resend'))),
            TextButton(onPressed: _busy ? null : () => _run(svc.refresh), child: Text(l.t('retry'))),
          ],
          const SizedBox(height: 8),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Brand.red),
              onPressed: _busy ? null : () => _run(svc.signOut),
              child: Text(l.t('auth_logout'))),
        ] else
          Form(
            key: _form,
            child: Column(children: [
              Text(_signup ? l.t('auth_signup') : l.t('auth_login'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: InputDecoration(labelText: l.t('auth_email')),
                validator: (v) => (v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) ? l.t('auth_err_invalid_email') : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _pass,
                obscureText: _obscure,
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                  labelText: l.t('auth_password'),
                  suffixIcon: IconButton(onPressed: () => setState(() => _obscure = !_obscure), icon: Icon(_obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded)),
                ),
                validator: (v) => (v == null || v.length < 6) ? l.t('auth_err_weak') : null,
              ),
              if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: const TextStyle(color: Brand.red))),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _busy
                      ? null
                      : () {
                          if (!(_form.currentState?.validate() ?? false)) return;
                          _run(() => _signup ? svc.signUp(_email.text, _pass.text) : svc.signIn(_email.text, _pass.text),
                              okKey: _signup ? 'auth_verify_sent' : null);
                        },
                  child: Text(_busy ? l.t('auth_loading') : (_signup ? l.t('auth_signup') : l.t('auth_login'))),
                ),
              ),
              if (!_signup)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () {
                          if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_email.text.trim())) {
                            setState(() => _error = l.t('auth_err_invalid_email'));
                            return;
                          }
                          _run(() => svc.sendReset(_email.text), okKey: 'auth_reset_sent');
                        },
                  child: Text(l.t('auth_forgot')),
                ),
              TextButton(
                onPressed: () => setState(() {
                  _signup = !_signup;
                  _error = null;
                }),
                child: Text('${_signup ? l.t('auth_have_account') : l.t('auth_no_account')} ${_signup ? l.t('auth_login') : l.t('auth_signup')}'),
              ),
              const Divider(),
              TextButton(onPressed: () => Navigator.of(context).maybePop(), child: Text(l.t('auth_continue_guest'))),
            ]),
          ),
      ]),
    );
  }
}
