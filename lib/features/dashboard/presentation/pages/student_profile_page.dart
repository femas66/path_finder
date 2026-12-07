import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';

import '../../../../core/errors/error_mapper.dart';
import '../../data/student_repository.dart';
import '../providers/student_provider.dart';
import '../widgets/dashboard_app_bar.dart';
import '../widgets/student_api_state.dart';

class StudentProfilePage extends ConsumerWidget {
  const StudentProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: const DashboardTabAppBar(title: 'Edit Profil Mahasiswa'),
    body: ref
        .watch(studentProfileProvider)
        .when(
          loading: StudentLoading.new,
          error: (error, _) => StudentRetry(
            error: error,
            onRetry: () => ref.invalidate(studentProfileProvider),
          ),
          data: (profile) => _ProfileForm(profile: profile),
        ),
  );
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({required this.profile});

  final StudentProfile profile;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  final _form = GlobalKey<FormState>();
  final _changes = <String, String>{};
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    _form.currentState!.save();
    if (_changes.isEmpty) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    FocusScope.of(context).unfocus();
    try {
      await ref.read(studentRepositoryProvider).updateProfile(_changes);
      if (!mounted) return;
      ref.invalidate(studentProfileProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil disimpan.')),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutePaths.dashboard);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = ErrorMapper.fromObject(error).message);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(String key, String label, String initial, {bool url = true}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextFormField(
          initialValue: initial,
          enabled: !_saving,
          maxLength: url ? 500 : 255,
          keyboardType: url ? TextInputType.url : TextInputType.streetAddress,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
          validator: (raw) {
            final value = raw!.trim();
            if (value == initial) return null;
            if (value.isEmpty && initial.isNotEmpty) {
              return 'Server tidak mendukung penghapusan nilai ini.';
            }
            if (value.isNotEmpty && url && studentHttpUrl(value) == null) {
              return 'Masukkan URL HTTP atau HTTPS yang valid.';
            }
            return null;
          },
          onSaved: (raw) {
            final value = raw!.trim();
            if (value.isNotEmpty && value != initial) {
              _changes[key] = value;
            } else {
              _changes.remove(key);
            }
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    return PopScope(
      canPop: !_saving,
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Gunakan tautan yang dapat dibuka mitra. Foto profil, CV, dan portofolio wajib untuk melamar.',
            ),
            const SizedBox(height: 16),
            _field('location', 'Lokasi', profile.location, url: false),
            _field('profile_picture', 'URL Foto Profil', profile.picture),
            _field('cv', 'URL CV', profile.cv),
            _field('portfolio_url', 'URL Portofolio', profile.portfolio),
            if (_error case final error?)
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Menyimpan…' : 'Simpan Profil'),
            ),
          ],
        ),
      ),
    );
  }
}
