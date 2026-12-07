import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../../core/errors/app_exception.dart';
import '../../../../auth/domain/entities/auth_user.dart';

class EditCompanyProfileSheet extends StatefulWidget {
  const EditCompanyProfileSheet({
    super.key,
    required this.initialProfile,
    required this.onSave,
  });

  final AuthUser initialProfile;
  final Future<void> Function(Map<String, String>) onSave;

  @override
  State<EditCompanyProfileSheet> createState() =>
      _EditCompanyProfileSheetState();
}

class _EditCompanyProfileSheetState extends State<EditCompanyProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  static const _fields = [
    (
      key: 'name',
      label: 'Nama Perusahaan',
      min: 2,
      max: 150,
      icon: Icons.business_rounded,
    ),
    (
      key: 'industry',
      label: 'Bidang Industri',
      min: 2,
      max: 150,
      icon: Icons.category_outlined,
    ),
    (
      key: 'location',
      label: 'Lokasi',
      min: 0,
      max: 255,
      icon: Icons.location_city_rounded,
    ),
    (
      key: 'address',
      label: 'Alamat Kantor',
      min: 5,
      max: 500,
      icon: Icons.place_outlined,
    ),
    (
      key: 'description',
      label: 'Deskripsi Perusahaan',
      min: 0,
      max: 2000,
      icon: Icons.description_outlined,
    ),
    (
      key: 'phone',
      label: 'Nomor Telepon',
      min: 6,
      max: 30,
      icon: Icons.phone_outlined,
    ),
    (
      key: 'website',
      label: 'Situs Web',
      min: 0,
      max: 255,
      icon: Icons.language_outlined,
    ),
    (
      key: 'profile_picture',
      label: 'URL Foto Profil',
      min: 0,
      max: 500,
      icon: Icons.image_outlined,
    ),
  ];
  late final _initial = {
    'name': widget.initialProfile.name,
    'industry': widget.initialProfile.industry ?? '',
    'location': widget.initialProfile.location ?? '',
    'address': widget.initialProfile.address ?? '',
    'description': widget.initialProfile.description ?? '',
    'phone': widget.initialProfile.phone ?? '',
    'website': widget.initialProfile.website ?? '',
    'profile_picture': widget.initialProfile.profilePicture ?? '',
  };
  late final _controllers = _initial.map(
    (key, value) => MapEntry(key, TextEditingController(text: value)),
  );
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final changes = <String, String>{};
    for (final entry in _controllers.entries) {
      final text = entry.value.text.trim();
      if (text != _initial[entry.key]!.trim() && text.isNotEmpty) {
        changes[entry.key] = text;
      }
    }
    if (changes.isEmpty) {
      Navigator.pop(context);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(changes);
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, true);
      }
    } on AppException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _inputDecoration({required String label, IconData? icon}) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Color(0xFF475569)),
      errorMaxLines: 4,
      prefixIcon: icon != null
          ? Icon(icon, size: 18, color: const Color(0xFF64748B))
          : null,
      filled: true,
      fillColor: const Color(0xFFF0F5FA),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFF0F5FA)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFF0F5FA)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF2373F4), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFDC2626)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return PopScope(
      canPop: !_saving,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: media.size.height * .9),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Edit Profil Perusahaan',
                      style: GoogleFonts.sen(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Nilai yang sudah tersimpan tidak bisa dikosongkan. Email akun tidak dapat diubah di sini.',
                    ),
                    for (final field in _fields) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        key: Key('company_${field.key}_field'),
                        controller: _controllers[field.key],
                        enabled: !_saving,
                        maxLines: field.key == 'description' ? 3 : 1,
                        keyboardType: switch (field.key) {
                          'phone' => TextInputType.phone,
                          'website' || 'profile_picture' => TextInputType.url,
                          _ => TextInputType.text,
                        },
                        decoration: _inputDecoration(
                          label: field.label,
                          icon: field.icon,
                        ),
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          final previous = _initial[field.key]!.trim();
                          if (text == previous) return null;
                          if (text.isEmpty) {
                            return 'Nilai tersimpan tidak bisa dikosongkan';
                          }
                          final length = text.runes.length;
                          if (length < field.min) {
                            return 'Minimal ${field.min} karakter';
                          }
                          if (length > field.max) {
                            return 'Maksimal ${field.max} karakter';
                          }
                          if (field.key == 'website' ||
                              field.key == 'profile_picture') {
                            final uri = Uri.tryParse(text);
                            if (uri == null ||
                                uri.host.isEmpty ||
                                !(uri.isScheme('http') ||
                                    uri.isScheme('https')) ||
                                RegExp(r'\s').hasMatch(text)) {
                              return 'Masukkan URL http:// atau https:// yang valid';
                            }
                          }
                          return null;
                        },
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
                    const SizedBox(height: 16),
                    OverflowBar(
                      alignment: MainAxisAlignment.end,
                      spacing: 10,
                      overflowSpacing: 8,
                      children: [
                        OutlinedButton(
                          key: const Key('cancel_edit_profile_button'),
                          onPressed: _saving
                              ? null
                              : () => Navigator.pop(context),
                          child: const Text('Batal'),
                        ),
                        FilledButton(
                          key: const Key('save_company_profile_button'),
                          onPressed: _saving ? null : _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF2373F4),
                          ),
                          child: Text(
                            _saving ? 'Menyimpan…' : 'Simpan Perubahan',
                          ),
                        ),
                      ],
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
