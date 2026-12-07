import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../core/errors/error_mapper.dart';
import '../providers/auth_controller.dart';

class MitraInvitationPage extends ConsumerStatefulWidget {
  const MitraInvitationPage({super.key});

  @override
  ConsumerState<MitraInvitationPage> createState() =>
      _MitraInvitationPageState();
}

class _MitraInvitationPageState extends ConsumerState<MitraInvitationPage> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  String? _verifiedCode;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    for (final controller in [_code, _email, _password, _confirmation]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final auth = ref.read(authControllerProvider.notifier);
      if (_verifiedCode case final code?) {
        await auth.claimMitraInvitation(
          code: code,
          email: _email.text.trim(),
          password: _password.text,
          confirmPassword: _confirmation.text,
        );
      } else {
        final code = _code.text;
        await auth.verifyMitraInvitation(code);
        if (mounted) setState(() => _verifiedCode = code);
      }
    } catch (error, stack) {
      if (mounted) {
        setState(() => _error = ErrorMapper.fromObject(error, stack).message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final verified = _verifiedCode != null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Undangan Mitra'),
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const BackButtonIcon(),
          onPressed: _busy ? null : () => context.go(AppRoutePaths.login),
        ),
      ),
      body: PopScope(
        canPop: !_busy,
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 488),
              child: Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    Text(
                      verified
                          ? 'Kode terverifikasi. Buat akun untuk melengkapi profil perusahaan.'
                          : 'Masukkan kode 6 digit dari admin PathFinder.',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 20),
                    if (!verified)
                      TextFormField(
                        key: const Key('mitra_code'),
                        controller: _code,
                        enabled: !_busy,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Kode undangan',
                        ),
                        validator: (value) =>
                            value?.length == 6 ? null : 'Masukkan 6 digit.',
                      )
                    else ...[
                      TextFormField(
                        controller: _email,
                        enabled: !_busy,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(
                          labelText: 'Email akun',
                        ),
                        validator: (value) {
                          final email = value?.trim() ?? '';
                          return email.length <= 100 &&
                                  RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                      .hasMatch(email)
                              ? null
                              : 'Masukkan email yang valid.';
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _password,
                        enabled: !_busy,
                        obscureText: true,
                        autofillHints: const [AutofillHints.newPassword],
                        decoration: const InputDecoration(
                          labelText: 'Kata sandi',
                        ),
                        validator: (value) {
                          final password = value ?? '';
                          if (password.runes.length < 6) {
                            return 'Minimal 6 karakter.';
                          }
                          // Go menggunakan bcrypt, yang menolak password di atas 72 byte.
                          return utf8.encode(password).length > 72
                              ? 'Kata sandi terlalu panjang.'
                              : null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _confirmation,
                        enabled: !_busy,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Konfirmasi kata sandi',
                        ),
                        validator: (value) => value == _password.text
                            ? null
                            : 'Kata sandi tidak sama.',
                      ),
                    ],
                    if (_error case final error?) ...[
                      const SizedBox(height: 12),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          error,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: Text(
                        _busy
                            ? 'Memproses…'
                            : verified
                            ? 'Buat Akun Mitra'
                            : 'Verifikasi Kode',
                      ),
                    ),
                    if (verified)
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                _verifiedCode = null;
                                _error = null;
                              }),
                        child: const Text('Ganti kode undangan'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
