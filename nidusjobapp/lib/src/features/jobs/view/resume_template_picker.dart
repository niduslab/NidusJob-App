import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/resume_template.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';

/// "Template · Minimal ATS · Change", plus the photo control for templates
/// that take one (web: ResumePreview's TemplateBar).
class ResumeTemplateBar extends StatelessWidget {
  final ResumeTemplate template;

  /// Base64 data URL, or null.
  final String? photo;

  /// True while the PDF is being rebuilt.
  final bool busy;
  final VoidCallback onChange;
  final VoidCallback onPickPhoto;
  final VoidCallback onRemovePhoto;

  const ResumeTemplateBar({
    super.key,
    required this.template,
    required this.photo,
    required this.busy,
    required this.onChange,
    required this.onPickPhoto,
    required this.onRemovePhoto,
  });

  @override
  Widget build(BuildContext context) {
    final photoBytes = _photoBytes(photo);
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s8, AppSpacing.s8, AppSpacing.s8),
      child: Column(
        children: [
          Row(
            children: [
              _Swatch(color: template.accent),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('TEMPLATE',
                        style: AppText.micro.copyWith(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.6)),
                    Text(template.label,
                        style: AppText.label.copyWith(
                            color: AppColors.title,
                            fontWeight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: busy ? null : onChange,
                icon: const Icon(Icons.style_outlined, size: 18),
                label: const Text('Change'),
              ),
            ],
          ),
          if (template.photo)
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.sunken,
                  backgroundImage:
                      photoBytes != null ? MemoryImage(photoBytes) : null,
                  child: photoBytes == null
                      ? const Icon(Icons.person_outline_rounded,
                          size: 18, color: AppColors.muted)
                      : null,
                ),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                  child: Text(
                    photo == null
                        ? 'Profile photo (optional)'
                        : 'Photo added',
                    style: AppText.caption.copyWith(color: AppColors.body),
                  ),
                ),
                TextButton(
                  onPressed: busy ? null : onPickPhoto,
                  child: Text(photo == null ? 'Add photo' : 'Change'),
                ),
                if (photo != null)
                  TextButton(
                    onPressed: busy ? null : onRemovePhoto,
                    style: TextButton.styleFrom(
                        foregroundColor: AppColors.errorText),
                    child: const Text('Remove'),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  static Uint8List? _photoBytes(String? dataUrl) {
    if (dataUrl == null) return null;
    final comma = dataUrl.indexOf(',');
    if (comma < 0) return null;
    try {
      return base64Decode(dataUrl.substring(comma + 1));
    } catch (_) {
      return null;
    }
  }
}

/// The 14 templates, General then Field-specific; returns the one picked.
Future<ResumeTemplate?> showResumeTemplatePicker(
    BuildContext context, ResumeTemplate current) {
  return showModalBottomSheet<ResumeTemplate>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.92,
      minChildSize: 0.4,
      builder: (ctx, scroll) {
        Widget group(String title) => Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, AppSpacing.s4),
              child: Text(title.toUpperCase(),
                  style: AppText.micro.copyWith(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6)),
            );
        Widget tile(ResumeTemplate t) {
          final selected = t == current;
          return Semantics(
            selected: selected,
            button: true,
            child: ListTile(
              onTap: () => Navigator.pop(ctx, t),
              leading: _Swatch(color: t.accent, size: 32),
              title: Row(
                children: [
                  Flexible(
                    child: Text(t.label,
                        style: AppText.label.copyWith(
                            color: AppColors.title,
                            fontWeight: FontWeight.w600)),
                  ),
                  if (t.photo) ...[
                    const SizedBox(width: AppSpacing.s8),
                    const AppStatusChip(label: 'Photo', tone: AppTone.neutral),
                  ],
                ],
              ),
              subtitle: Text(t.description,
                  style: AppText.caption.copyWith(color: AppColors.muted)),
              trailing: selected
                  ? const Icon(Icons.check_circle_rounded,
                      color: AppColors.brand700)
                  : null,
              selected: selected,
              selectedTileColor: AppColors.brand50,
            ),
          );
        }

        return ListView(
          controller: scroll,
          padding: EdgeInsets.only(
              bottom: AppSpacing.s24 + MediaQuery.paddingOf(ctx).bottom),
          children: [
            const AppSheetHandle(),
            const Padding(
              padding: EdgeInsets.fromLTRB(
                  AppSpacing.s16, AppSpacing.s8, AppSpacing.s16, 0),
              child: Text('Choose a template', style: AppText.title),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s16, AppSpacing.s4, AppSpacing.s16, 0),
              child: Text(
                  'Same content, different look. Switching is free — it '
                  "doesn't use an AI credit.",
                  style: AppText.caption.copyWith(color: AppColors.body)),
            ),
            group('General'),
            for (final t in ResumeTemplate.values)
              if (!t.fieldSpecific) tile(t),
            group('Field-specific'),
            for (final t in ResumeTemplate.values)
              if (t.fieldSpecific) tile(t),
          ],
        );
      },
    ),
  );
}

/// Picks a photo and shrinks it (longest side 480 px, PNG) into a data URL
/// for the photo templates. Null if cancelled or unreadable.
Future<String?> pickResumePhoto() async {
  final result =
      await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
  final bytes = result?.files.single.bytes;
  if (bytes == null) return null;
  try {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    const maxSide = 480;
    final w = descriptor.width, h = descriptor.height;
    final scale = (w > h ? w : h) > maxSide ? maxSide / (w > h ? w : h) : 1.0;
    final codec = await descriptor.instantiateCodec(
      targetWidth: (w * scale).round(),
      targetHeight: (h * scale).round(),
    );
    final frame = await codec.getNextFrame();
    final png = await frame.image.toByteData(format: ui.ImageByteFormat.png);
    frame.image.dispose();
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
    if (png == null) return null;
    return 'data:image/png;base64,${base64Encode(png.buffer.asUint8List())}';
  } catch (_) {
    return null;
  }
}

class _Swatch extends StatelessWidget {
  final Color color;
  final double size;
  const _Swatch({required this.color, this.size = 24});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: AppRadius.smAll,
        border: Border.all(color: AppColors.border),
      ),
    );
  }
}
