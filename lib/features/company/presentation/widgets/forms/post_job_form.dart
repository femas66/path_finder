import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/errors/error_mapper.dart';
import '../../../domain/models/company_job.dart';
import '../../providers/company_jobs_provider.dart';

class PostJobForm extends ConsumerStatefulWidget {
  const PostJobForm({
    super.key,
    required this.onSubmitSuccess,
    this.original,
    this.onUpdate,
  });
  final ValueChanged<CompanyJob> onSubmitSuccess;
  final CompanyJob? original;
  final Future<CompanyJob?> Function(CreateCompanyJob)? onUpdate;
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
  bool _saving = false;
  Object? _editError;

  List<String> _skills(String name) {
    final text = _fields[name]!.text;
    final original = widget.original;
    if (original != null) {
      final skills = name == 'required_skills'
          ? original.requiredSkills
          : original.optionalSkills;
      if (text == skills.join('\n')) return skills;
    }
    return text.trim().isEmpty
        ? []
        : text
              .split(original == null ? ',' : '\n')
              .map((s) => s.trim())
              .toList();
  }

  @override
  void initState() {
    super.initState();
    final job = widget.original;
    if (job == null) return;
    _category = jobCategories.contains(job.category) ? job.category : null;
    _fields['title']!.text = job.title;
    _fields['description']!.text = job.description;
    _fields['location']!.text = job.location;
    _fields['work_type'] = TextEditingController(text: job.workType);
    _fields['required_skills']!.text = job.requiredSkills.join('\n');
    _fields['optional_skills']!.text = job.optionalSkills.join('\n');
    _fields['source_url']!.text = job.sourceUrl;
  }

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final input = CreateCompanyJob(
      title: _fields['title']!.text,
      category: _category!,
      description: _fields['description']!.text,
      location: _fields['location']!.text,
      workType: _fields['work_type']?.text ?? _workType!,
      requiredSkills: _skills('required_skills'),
      optionalSkills: _skills('optional_skills'),
      sourceUrl: _fields['source_url']!.text,
    );
    final update = widget.onUpdate;
    if (update != null) {
      setState(() {
        _saving = true;
        _editError = null;
      });
      CompanyJob? job;
      try {
        job = await update(input);
      } catch (error) {
        if (mounted) _editError = error;
      } finally {
        if (mounted) setState(() => _saving = false);
      }
      if (mounted && job != null) widget.onSubmitSuccess(job);
      return;
    }
    final job = await ref.read(createJobProvider.notifier).submit(input);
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
    final editing = widget.original != null;
    final submission = editing ? null : ref.watch(createJobProvider);
    final busy = _saving || submission?.isLoading == true;
    final error = editing ? _editError : submission?.error;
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

    final form = Form(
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
            if (editing)
              field(
                'work_type',
                'Tipe kerja',
                (v) => CreateCompanyJob.textError(v ?? '', 1, 50),
                hint: 'Cth. Hybrid',
              )
            else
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
              hint: editing ? 'Cth. Flutter' : 'Cth. Flutter, Dart',
              helper: editing
                  ? 'Satu keahlian per baris.'
                  : 'Pisahkan dengan koma.',
              lines: editing ? 2 : 1,
            ),
            field(
              'optional_skills',
              'Tambahan (opsional)',
              (_) => CreateCompanyJob.skillsError(
                _skills('optional_skills'),
                required: false,
              ),
              hint: 'Cth. Git',
              helper: editing
                  ? 'Satu keahlian per baris.'
                  : 'Pisahkan dengan koma.',
              lines: editing ? 2 : 1,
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
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  ErrorMapper.fromObject(error).message,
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
                busy
                    ? 'Menyimpan...'
                    : editing
                    ? 'Simpan Perubahan'
                    : 'Publikasikan Lowongan',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
    return editing ? PopScope(canPop: !_saving, child: form) : form;
  }
}
