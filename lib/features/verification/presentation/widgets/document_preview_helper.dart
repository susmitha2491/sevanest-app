import 'package:flutter/material.dart';
import 'package:sevanest_worker_app/core/constants/app_colors.dart';
import 'package:sevanest_worker_app/core/utils/document_validation_utils.dart';
import 'package:sevanest_worker_app/features/verification/data/models/verification_status_model.dart';
import 'package:url_launcher/url_launcher.dart';

/// Shared helper to summarize and preview/open backend-uploaded verification documents.
abstract final class DocumentPreviewHelper {
  static String formatSummary(DocumentViewModel doc) {
    final name = (doc.fileName != null && doc.fileName!.trim().isNotEmpty)
        ? doc.fileName!.trim()
        : (doc.contentType?.toLowerCase().contains('pdf') == true
            ? 'Submitted Document (PDF)'
            : 'Submitted Document');
    final parts = <String>[name];
    if (doc.sizeBytes != null && doc.sizeBytes! > 0) {
      parts.add(DocumentValidationUtils.formatBytesToMb(doc.sizeBytes!));
    }
    if (doc.status.trim().isNotEmpty) {
      parts.add(doc.status.toUpperCase());
    }
    return parts.join(' • ');
  }

  static Future<void> openPreview(
    BuildContext context, {
    required String title,
    required DocumentViewModel doc,
  }) async {
    final url = doc.fileUrl?.trim();
    if (url == null || url.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Document download URL is not available from server.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final uri = Uri.tryParse(url);
    final isImage = doc.contentType?.toLowerCase().startsWith('image/') == true ||
        RegExp(r'\.(jpe?g|png|webp)(\?|$)', caseSensitive: false).hasMatch(url);

    if (isImage) {
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textHeadline,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 380),
                    child: Image.network(
                      url,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Could not load document image preview.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      return;
    }

    if (uri != null && await canLaunchUrl(uri)) {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (launched) return;
    }

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not open document on this device.'),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
