import 'package:flutter/material.dart';

import '../core/utils/validators.dart';
import '../models/playlist.dart';

class PlaylistFormResult {
  const PlaylistFormResult({
    required this.name,
    required this.description,
    required this.isPublic,
  });

  final String name;
  final String description;
  final bool isPublic;
}

Future<PlaylistFormResult?> showPlaylistFormDialog(BuildContext context, {Playlist? initial}) {
  return showDialog<PlaylistFormResult>(
    context: context,
    builder: (context) => _PlaylistFormDialog(initial: initial),
  );
}

class _PlaylistFormDialog extends StatefulWidget {
  const _PlaylistFormDialog({this.initial});

  final Playlist? initial;

  @override
  State<_PlaylistFormDialog> createState() => _PlaylistFormDialogState();
}

class _PlaylistFormDialogState extends State<_PlaylistFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late bool _isPublic;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initial?.name ?? '');
    _descriptionController = TextEditingController(text: widget.initial?.description ?? '');
    _isPublic = widget.initial?.isPublic ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      PlaylistFormResult(
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        isPublic: _isPublic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initial != null;
    return AlertDialog(
      title: Text(isEdit ? 'ویرایش پلی‌لیست' : 'ساخت پلی‌لیست جدید'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                validator: (v) => Validators.requiredField(v, 'نام پلی‌لیست'),
                decoration: const InputDecoration(
                  labelText: 'نام پلی‌لیست',
                  hintText: 'مثلاً آهنگ‌های جاده',
                  prefixIcon: Icon(Icons.queue_music_rounded),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                minLines: 2,
                decoration: const InputDecoration(
                  labelText: 'توضیحات (اختیاری)',
                  hintText: 'توضیح کوتاهی درباره این پلی‌لیست بنویسید',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 10),
              SwitchListTile.adaptive(
                value: _isPublic,
                contentPadding: EdgeInsets.zero,
                title: const Text('پلی‌لیست عمومی', style: TextStyle(fontSize: 14)),
                subtitle: const Text('امکان مشاهده توسط دیگران', style: TextStyle(fontSize: 12)),
                onChanged: (val) => setState(() => _isPublic = val),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('انصراف'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
          onPressed: _submit,
          child: Text(isEdit ? 'ذخیره' : 'ایجاد'),
        ),
      ],
    );
  }
}
