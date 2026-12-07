import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../providers/company_profile_provider.dart';

class MitraProfileOnboardingPage extends ConsumerStatefulWidget {
  const MitraProfileOnboardingPage({super.key});

  @override
  ConsumerState<MitraProfileOnboardingPage> createState() =>
      _MitraProfileOnboardingPageState();
}

class _MitraProfileOnboardingPageState
    extends ConsumerState<MitraProfileOnboardingPage> {
  final _form = GlobalKey<FormState>();
  final _values = <String, String>{};
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    final session = ref.read(authControllerProvider).asData?.value;
    if (session?.user.needsMitraOnboarding != true) return;
    _form.currentState!.save();
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await saveCompanyProfile(ref, session!, _values, onboarding: true);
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
    final user = ref.watch(authControllerProvider).asData?.value?.user;
    if (user?.needsMitraOnboarding != true) return const Scaffold();
    final name = user!.name;
    final fields = [
      ('name', 'Nama perusahaan', name == user.email ? '' : name, 2, 150),
      ('industry', 'Bidang industri', user.industry ?? '', 2, 150),
      ('address', 'Alamat kantor', user.address ?? '', 5, 500),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Perusahaan'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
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
                    'Lengkapi profil sebelum membuka dasbor mitra.',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  for (final (key, label, initial, minimum, maximum)
                      in fields) ...[
                    const SizedBox(height: 16),
                    TextFormField(
                      key: ValueKey('mitra_profile_$key'),
                      initialValue: initial,
                      enabled: !_busy,
                      decoration: InputDecoration(
                        labelText: label,
                        alignLabelWithHint: key == 'address',
                      ),
                      maxLines: key == 'address' ? 3 : 1,
                      validator: (value) {
                        final length = (value ?? '').trim().runes.length;
                        return length < minimum || length > maximum
                            ? 'Isi $minimum–$maximum karakter.'
                            : null;
                      },
                      onSaved: (value) => _values[key] = value!.trim(),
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
                    child: Text(_busy ? 'Menyimpan…' : 'Simpan Profil'),
                  ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () async {
                            await ref
                                .read(authControllerProvider.notifier)
                                .logout();
                            if (context.mounted) {
                              context.go(AppRoutePaths.login);
                            }
                          },
                    child: const Text('Keluar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
