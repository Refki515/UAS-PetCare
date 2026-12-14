import 'package:flutter/material.dart';

import '../model/care_guide.dart';
import '../viewmodel/guide_viewmodel.dart';

Future<void> openGuideEditor(
  BuildContext context,
  GuideViewModel viewModel, {
  CareGuide? initial,
}) => showDialog<void>(
  context: context,
  builder: (_) => _GuideEditor(viewModel: viewModel, initial: initial),
);

class _GuideEditor extends StatefulWidget {
  const _GuideEditor({required this.viewModel, this.initial});

  final GuideViewModel viewModel;
  final CareGuide? initial;

  @override
  State<_GuideEditor> createState() => _GuideEditorState();
}

class _GuideEditorState extends State<_GuideEditor> {
  final _form = GlobalKey<FormState>();
  late final List<String> _pets;
  late final List<String> _categories;
  late String _pet;
  late String _category;
  late final TextEditingController _title;
  late final TextEditingController _summary;
  late final TextEditingController _materials;
  late final TextEditingController _steps;
  late final TextEditingController _note;
  late final TextEditingController _minutes;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final guide = widget.initial;
    _pets = {
      ...widget.viewModel.allPets,
      if (guide != null) guide.petType,
    }.toList();
    _categories = {
      ...widget.viewModel.availableCategories.where(
        (value) => value != 'Semua',
      ),
      if (guide != null) guide.category,
    }.toList();
    _pet = guide?.petType ?? _pets.first;
    _category = guide?.category ?? _categories.first;
    _title = TextEditingController(text: guide?.title);
    _summary = TextEditingController(text: guide?.summary);
    _materials = TextEditingController(text: guide?.materials.join('\n'));
    _steps = TextEditingController(text: guide?.steps.join('\n'));
    _note = TextEditingController(text: guide?.note);
    _minutes = TextEditingController(text: '${guide?.readingMinutes ?? 4}');
  }

  @override
  void dispose() {
    for (final controller in [
      _title,
      _summary,
      _materials,
      _steps,
      _note,
      _minutes,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  List<String> _lines(TextEditingController controller) => controller.text
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final previous = widget.initial;
    final guide = CareGuide(
      id: previous?.id ?? 'custom-${DateTime.now().microsecondsSinceEpoch}',
      petType: _pet,
      petGroup: widget.viewModel.groupForPet(_pet) ?? previous!.petGroup,
      category: _category,
      title: _title.text.trim(),
      summary: _summary.text.trim(),
      materials: _lines(_materials),
      steps: _lines(_steps),
      note: _note.text.trim(),
      readingMinutes: int.parse(_minutes.text.trim()),
      imagePath: previous != null && previous.petType == _pet
          ? previous.imagePath
          : widget.viewModel.imageForPet(_pet) ?? 'assets/images/cat.jpg',
    );
    final saved = await widget.viewModel.saveGuide(guide);
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _saving = false;
        _error = 'Panduan belum bisa disimpan. Periksa koneksi dan hak akses.';
      });
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      enabled: !_saving,
      decoration: InputDecoration(labelText: label),
      maxLines: lines,
      validator: (value) =>
          (value ?? '').trim().isEmpty ? 'Bagian ini wajib diisi.' : null,
    ),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      title: Text(widget.initial == null ? 'Tambah panduan' : 'Edit panduan'),
      scrollable: true,
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _field(_title, 'Judul'),
            DropdownButtonFormField<String>(
              initialValue: _pet,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Jenis hewan'),
              items: [
                for (final value in _pets)
                  DropdownMenuItem(value: value, child: Text(value)),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _pet = value!),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _category,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Topik'),
              items: [
                for (final value in _categories)
                  DropdownMenuItem(value: value, child: Text(value)),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _category = value!),
            ),
            const SizedBox(height: 12),
            _field(_summary, 'Ringkasan', lines: 2),
            _field(_materials, 'Perlengkapan (satu per baris)', lines: 3),
            _field(_steps, 'Langkah (satu per baris)', lines: 3),
            _field(_note, 'Catatan', lines: 2),
            TextFormField(
              controller: _minutes,
              enabled: !_saving,
              decoration: const InputDecoration(
                labelText: 'Waktu baca (menit)',
              ),
              keyboardType: TextInputType.number,
              validator: (value) => (int.tryParse(value?.trim() ?? '') ?? 0) < 1
                  ? 'Masukkan jumlah menit yang valid.'
                  : null,
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Menyimpan…' : 'Simpan'),
        ),
      ],
    ),
  );
}
