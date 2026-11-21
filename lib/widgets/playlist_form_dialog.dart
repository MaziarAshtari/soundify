import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/validators.dart';
import '../models/playlist.dart';
import 'premium_ui.dart';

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
    barrierColor: Colors.black.withValues(alpha: 0.65),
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
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(26);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.55 : 0.16),
                blurRadius: 32,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: isDark
                        ? const [
                            Color(0xEB172038),
                            Color(0xF50C1120),
                          ]
                        : [
                            Colors.white.withValues(alpha: 0.96),
                            const Color(0xF5F3F7FD),
                          ],
                  ),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.13)
                        : AppColors.lightBorder,
                    width: 1,
                  ),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: isDark
                                      ? const [AppColors.primaryDark, AppColors.accentCyan]
                                      : const [AppColors.primaryLight, AppColors.secondaryLight],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: scheme.primary.withValues(alpha: 0.34),
                                    blurRadius: 14,
                                  ),
                                ],
                              ),
                              child: Icon(
                                isEdit ? Icons.edit_rounded : Icons.playlist_add_rounded,
                                color: isDark ? const Color(0xFF031C13) : Colors.white,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                isEdit ? 'ویرایش پلی‌لیست' : 'ساخت پلی‌لیست جدید',
                                style: TextStyle(
                                  fontSize: 17.5,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () => Navigator.of(context).pop(),
                              icon: Icon(
                                Icons.close_rounded,
                                size: 20,
                                color: scheme.onSurface.withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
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
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.045)
                                : AppColors.lightSurfaceHigh.withValues(alpha: 0.75),
                            border: Border.all(
                              color: _isPublic
                                  ? scheme.primary.withValues(alpha: 0.4)
                                  : (isDark
                                      ? Colors.white.withValues(alpha: 0.08)
                                      : AppColors.lightBorder),
                            ),
                          ),
                          child: SwitchListTile.adaptive(
                            value: _isPublic,
                            contentPadding: EdgeInsets.zero,
                            secondary: Icon(
                              _isPublic ? Icons.public_rounded : Icons.lock_outline_rounded,
                              color: _isPublic
                                  ? scheme.primary
                                  : scheme.onSurface.withValues(alpha: 0.55),
                              size: 21,
                            ),
                            title: const Text(
                              'پلی‌لیست عمومی',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              'امکان مشاهده توسط دیگران',
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurface.withValues(alpha: 0.6),
                              ),
                            ),
                            onChanged: (val) => setState(() => _isPublic = val),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(48),
                                ),
                                onPressed: () => Navigator.of(context).pop(),
                                child: const Text('انصراف'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: GradientButton(
                                height: 48,
                                borderRadius: 15,
                                onPressed: _submit,
                                child: Text(isEdit ? 'ذخیره تغییرات' : 'ایجاد پلی‌لیست'),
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
        ),
      ),
    );
  }
}
