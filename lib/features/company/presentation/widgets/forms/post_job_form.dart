import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/errors/error_mapper.dart';
import '../../../domain/models/company_job.dart';
import '../../providers/company_jobs_provider.dart';

class PostJobForm extends ConsumerStatefulWidget {
  const PostJobForm({super.key, required this.onSubmitSuccess});
  final ValueChanged<CompanyJob> onSubmitSuccess;
  @override
  ConsumerState<PostJobForm> createState() => _PostJobFormState();
}

class _PostJobFormState extends ConsumerState<PostJobForm> {
  final _formKey = GlobalKey<FormState>();
  final _fields = {
    for (final name in [
      'title',
      'description',
      'location',
      'required_skills',
      'optional_skills',
      'source_url',
    ])
      name: TextEditingController(),
  };
  String? _category;
  String? _workType;
  List<String> _skills(String name) => _fields[name]!.text.trim().isEmpty
      ? []
      : _fields[name]!.text.split(',').map((s) => s.trim()).toList();

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final job = await ref
        .read(createJobProvider.notifier)
        .submit(
          CreateCompanyJob(
            title: _fields['title']!.text,
            category: _category!,
            description: _fields['description']!.text,
            location: _fields['location']!.text,
            workType: _workType!,
            requiredSkills: _skills('required_skills'),
            optionalSkills: _skills('optional_skills'),
            sourceUrl: _fields['source_url']!.text,
          ),
        );
    if (!mounted || job == null) return;
    for (final field in _fields.values) {
      field.clear();
    }
    _formKey.currentState!.reset();
    setState(() {
      _category = null;
      _workType = null;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Lowongan berhasil disimpan')));
    widget.onSubmitSuccess(job);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final controlSurface = colors.surfaceContainerLowest;
    final controlBorder = theme.brightness == Brightness.light
        ? const Color(0xFF949494)
        : colors.outline;
    final submission = ref.watch(createJobProvider);
    final busy = submission.isLoading;
    final text = theme.textTheme;
    final secondary = TextStyle(color: colors.onSurfaceVariant);
    final radius = BorderRadius.circular(12);
    OutlineInputBorder outline(Color color, {double width = 1}) =>
        OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: color, width: width),
        );

    InputDecoration decoration({String? hint, String? helper}) =>
        InputDecoration(
          hintText: hint,
          hintStyle: secondary,
          hintMaxLines: 2,
          helperText: helper,
          helperStyle: text.bodySmall?.merge(secondary),
          helperMaxLines: 5,
          errorStyle: text.bodySmall?.copyWith(color: colors.error),
          errorMaxLines: 5,
          filled: true,
          fillColor: controlSurface,
          isDense: true,
          constraints: const BoxConstraints(minHeight: 48),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          enabledBorder: outline(controlBorder),
          disabledBorder: outline(colors.outlineVariant),
          focusedBorder: outline(colors.primary, width: 2),
          errorBorder: outline(colors.error),
          focusedErrorBorder: outline(colors.error, width: 2),
        );

    Widget labeled(String label, Widget control) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: text.titleSmall?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 6),
        MergeSemantics(
          child: Semantics(label: label, child: control),
        ),
      ],
    );

    Widget field(
      String name,
      String label,
      String? Function(String?) validator, {
      required String hint,
      int lines = 1,
      String? helper,
      TextInputType? keyboardType,
    }) => labeled(
      label,
      TextFormField(
        key: Key(name),
        controller: _fields[name],
        enabled: !busy,
        minLines: lines,
        maxLines: lines,
        keyboardType: keyboardType,
        validator: validator,
        style: text.bodyLarge,
        decoration: decoration(hint: hint, helper: helper),
      ),
    );

    Widget select(
      String name,
      String label,
      String? value,
      List<String> options,
      ValueChanged<String?> update,
      String error, {
      required String hint,
    }) => labeled(
      label,
      DropdownButtonFormField<String>(
        key: Key(name),
        initialValue: value,
        isExpanded: true,
        isDense: false,
        itemHeight: null,
        alignment: AlignmentDirectional.centerStart,
        style: text.bodyLarge?.copyWith(color: colors.onSurface),
        hint: Text(hint, style: secondary),
        iconEnabledColor: colors.onSurfaceVariant,
        dropdownColor: controlSurface,
        borderRadius: radius,
        decoration: decoration(),
        selectedItemBuilder: (_) => [
          for (final option in options) Text(option),
        ],
        items: [
          for (final option in options)
            DropdownMenuItem(
              value: option,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(option),
                ),
              ),
            ),
        ],
        onChanged: busy ? null : (v) => setState(() => update(v)),
        validator: (v) => v == null ? error : null,
      ),
    );

    Widget section(String title, List<Widget> fields) => Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          for (final field in fields) ...[const SizedBox(height: 16), field],
        ],
      ),
    );

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          section('Detail posisi', [
            field(
              'title',
              'Judul posisi',
              (v) => CreateCompanyJob.textError(v ?? '', 3, 150),
              hint: 'Cth. Magang UI/UX',
            ),
            select(
              'category',
              'Kategori',
              _category,
              jobCategories,
              (v) => _category = v,
              'Pilih kategori resmi',
              hint: 'Pilih kategori',
            ),
            select(
              'work_type',
              'Tipe kerja',
              _workType,
              const ['Remote', 'Onsite', 'Hybrid'],
              (v) => _workType = v,
              'Pilih tipe kerja',
              hint: 'Cth. Hybrid',
            ),
            field(
              'location',
              'Lokasi',
              (v) => CreateCompanyJob.textError(v ?? '', 1, 255),
              hint: 'Cth. Bandung',
            ),
            field(
              'description',
              'Deskripsi posisi',
              (v) => CreateCompanyJob.textError(v ?? '', 20, 10000),
              hint: 'Jelaskan tanggung jawab posisi ini.',
              lines: 5,
            ),
          ]),
          const SizedBox(height: 16),
          section('Keahlian', [
            field(
              'required_skills',
              'Keahlian wajib',
              (_) => CreateCompanyJob.skillsError(
                _skills('required_skills'),
                required: true,
              ),
              hint: 'Cth. Flutter, Dart',
              helper: 'Pisahkan dengan koma.',
            ),
            field(
              'optional_skills',
              'Tambahan (opsional)',
              (_) => CreateCompanyJob.skillsError(
                _skills('optional_skills'),
                required: false,
              ),
              hint: 'Cth. Git',
              helper: 'Pisahkan dengan koma.',
            ),
          ]),
          const SizedBox(height: 16),
          section('Tautan lowongan', [
            field(
              'source_url',
              'URL (opsional)',
              (v) => CreateCompanyJob.urlError(v ?? ''),
              hint: 'https://…',
              keyboardType: TextInputType.url,
            ),
          ]),
          const SizedBox(height: 24),
          if (submission.hasError)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  ErrorMapper.fromObject(submission.error!).message,
                  style: TextStyle(color: colors.error),
                ),
              ),
            ),
          FilledButton(
            onPressed: busy ? null : _submit,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            child: Semantics(
              liveRegion: busy,
              child: Text(
                busy ? 'Menyimpan...' : 'Publikasikan Lowongan',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
