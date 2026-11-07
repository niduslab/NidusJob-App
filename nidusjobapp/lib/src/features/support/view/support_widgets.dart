import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/support/model/support_ticket_model.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:url_launcher/url_launcher.dart';

// Same limits as the web form.
const _maxFiles = 5;
const _maxBytes = 5 * 1024 * 1024;
const _allowedExtensions = [
  'jpg', 'jpeg', 'png', 'gif', 'webp', 'pdf', 'doc', 'docx', 'txt',
];
const supportAttachHint = 'Up to 5 files, 5 MB each · images, PDF, DOC, TXT';

/// Opens the file picker and returns [current] plus the valid new picks.
/// Shows a snackbar when the count or size limit is hit.
Future<List<PlatformFile>> pickSupportFiles(
  BuildContext context,
  List<PlatformFile> current,
) async {
  final result = await FilePicker.platform.pickFiles(
    allowMultiple: true,
    type: FileType.custom,
    allowedExtensions: _allowedExtensions,
  );
  if (result == null || !context.mounted) return current;
  if (current.length + result.files.length > _maxFiles) {
    context.showErrorSnackBar('You can attach at most $_maxFiles files.');
    return current;
  }
  final tooBig = result.files.where((f) => f.size > _maxBytes);
  if (tooBig.isNotEmpty) {
    context.showErrorSnackBar('"${tooBig.first.name}" is larger than 5 MB.');
    return current;
  }
  return [...current, ...result.files];
}

String supportTimeAgo(DateTime dt) {
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays == 1) return 'Yesterday';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return DateFormat('MMM d, y').format(dt);
}

String formatFileSize(int bytes) {
  if (bytes <= 0) return '';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

IconData supportCategoryIcon(String category) => switch (category) {
      'subscription' || 'payment' => Icons.credit_card_rounded,
      'bug_report' => Icons.bug_report_outlined,
      'feature_request' => Icons.lightbulb_outline_rounded,
      'account_issue' => Icons.manage_accounts_outlined,
      'technical_issue' => Icons.settings_outlined,
      'general_inquiry' => Icons.help_outline_rounded,
      _ => Icons.auto_awesome_outlined,
    };

IconData _fileIcon(String nameOrType) {
  final s = nameOrType.toLowerCase();
  if (s.startsWith('image/') ||
      RegExp(r'\.(jpe?g|png|gif|webp)$').hasMatch(s)) {
    return Icons.image_outlined;
  }
  if (s.contains('pdf')) return Icons.picture_as_pdf_outlined;
  return Icons.description_outlined;
}

class SupportStatusBadge extends StatelessWidget {
  final String status;
  final String label;

  const SupportStatusBadge({
    super.key,
    required this.status,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final (Color fg, Color bg) = switch (status) {
      'open' => (const Color(0xFF1D4ED8), const Color(0xFFDBEAFE)),
      'in_progress' => (const Color(0xFFB45309), const Color(0xFFFEF3C7)),
      'resolved' => (AppColors.primaryDark, const Color(0xFFDCFCE7)),
      _ => (AppColors.grey600, AppColors.grey100),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label.isNotEmpty ? label : status,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class SupportCategoryIcon extends StatelessWidget {
  final String category;
  final double size;

  const SupportCategoryIcon({
    super.key,
    required this.category,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(size * 0.27),
      ),
      child: Icon(
        supportCategoryIcon(category),
        size: size * 0.48,
        color: AppColors.primaryDark,
      ),
    );
  }
}

/// A file picked locally (before upload) — removable chip.
class PickedFileChip extends StatelessWidget {
  final PlatformFile file;
  final VoidCallback? onRemove;

  const PickedFileChip({super.key, required this.file, this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(_fileIcon(file.name), size: 16, color: AppColors.grey600),
      label: Text(
        '${file.name}  ${formatFileSize(file.size)}',
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12),
      ),
      onDeleted: onRemove,
      deleteIconColor: AppColors.grey500,
      backgroundColor: const Color(0xFFF4F6F9),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      visualDensity: VisualDensity.compact,
    );
  }
}

/// An uploaded attachment — tap opens it in the browser / viewer.
class AttachmentTile extends StatelessWidget {
  final TicketAttachment attachment;
  final bool onDark;

  const AttachmentTile({
    super.key,
    required this.attachment,
    this.onDark = false,
  });

  Future<void> _open(BuildContext context) async {
    final uri = Uri.tryParse(attachment.url ?? '');
    if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) context.showErrorSnackBar('Could not open the file');
    }
  }

  @override
  Widget build(BuildContext context) {
    final fg = onDark ? Colors.white : AppColors.black87;
    return InkWell(
      onTap: attachment.url == null ? null : () => _open(context),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: onDark
              ? Colors.white.withValues(alpha: 0.12)
              : const Color(0xFFF4F6F9),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _fileIcon(attachment.contentType.isNotEmpty
                  ? attachment.contentType
                  : attachment.name),
              size: 16,
              color: fg.withValues(alpha: 0.8),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                attachment.name,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ),
            if (attachment.sizeBytes > 0) ...[
              const SizedBox(width: 6),
              Text(
                formatFileSize(attachment.sizeBytes),
                style: TextStyle(fontSize: 11, color: fg.withValues(alpha: 0.6)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
