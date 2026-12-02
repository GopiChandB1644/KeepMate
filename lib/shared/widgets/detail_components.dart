import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../core/database/app_database.dart';
import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_text.dart';
import '../../core/localization/app_strings.dart';
import '../../core/storage/file_path_resolver.dart';
import '../../features/tracked_items/cubit/items_cubit.dart';
import '../../features/tracked_items/domain/entities/tracked_item_entity.dart';
import 'app_toast.dart';
import 'document_preview_dialog.dart';

/// Resolves the freshest [TrackedItemEntity] from [ItemsCubit] if available.
TrackedItemEntity resolveLiveTrackedItem(
  BuildContext context,
  TrackedItemEntity fallback,
) {
  try {
    final items = context.watch<ItemsCubit>().state.items;
    for (final i in items) {
      if (i.id == fallback.id) return i;
    }
  } catch (_) {}
  return fallback;
}

/// Shared delete confirmation dialog for LifePocket & DocAlert items.
Future<void> confirmDeleteTrackedItem(
  BuildContext context,
  TrackedItemEntity item, {
  bool popOnDelete = false,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(AppStrings.deleteThisItem.trSafe()),
      content: Text(AppStrings.deleteItemWarning.trSafe()),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(AppStrings.cancel.trSafe()),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(
            AppStrings.delete.trSafe(),
            style: const TextStyle(color: AppColors.dangerRed),
          ),
        ),
      ],
    ),
  );
  if (confirmed == true && context.mounted) {
    await context.read<ItemsCubit>().deleteItem(item.id);
    if (context.mounted) {
      showToast(
        context,
        AppStrings.itemDeletedToast.trSafe(),
        icon: Icons.delete_sweep_rounded,
        type: ToastType.info,
      );
      if (popOnDelete) {
        context.pop();
      }
    }
  }
}

/// Uniform label-value row used across category detail screens.
class DetailInfoRow extends StatelessWidget {
  final String label;
  final String value;

  const DetailInfoRow({
    super.key,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: AppText.bodyMedium.copyWith(
                color: context.textSecondaryColor,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              style: AppText.h3.copyWith(
                fontSize: 15,
                color: context.textPrimaryColor,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared attached documents list & preview handler for LifePocket & DocAlert detail screens.
class TrackedItemAttachmentsSection extends StatelessWidget {
  final List<ItemDocument> documents;

  const TrackedItemAttachmentsSection({
    super.key,
    required this.documents,
  });

  Future<void> _openDocument(BuildContext context, ItemDocument doc) async {
    try {
      final file = await FilePathResolver.resolveRelativePath(doc.relativePath);
      if (await file.exists()) {
        if (!context.mounted) return;
        await DocumentPreviewDialog.show(
          context: context,
          file: file,
          document: doc,
        );
      } else {
        if (!context.mounted) return;
        showToast(
          context,
          AppStrings.docNotFoundDevice.trSafe(),
          icon: Icons.error_outline_rounded,
          type: ToastType.error,
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      showToast(
        context,
        AppStrings.errorOpeningFile.trSafe({'error': '$e'}),
        icon: Icons.error_outline_rounded,
        type: ToastType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.attachedDocsCount.trSafe({'count': '${documents.length}'}),
          style: AppText.label,
        ),
        const SizedBox(height: 10),
        if (documents.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.surfaceRaisedColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.cardBorderColor),
            ),
            child: Text(
              AppStrings.noFilesAttached.trSafe(),
              style: AppText.bodyMedium.copyWith(
                color: context.textSecondaryColor,
              ),
            ),
          )
        else
          ...documents.map((doc) {
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.cardBorderColor),
              ),
              child: ListTile(
                leading: Icon(
                  doc.fileName.toLowerCase().endsWith('.pdf')
                      ? Icons.picture_as_pdf_rounded
                      : Icons.image_rounded,
                  color: AppColors.primary,
                ),
                title: Text(
                  doc.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text('${(doc.fileSize / 1024).toStringAsFixed(1)} KB'),
                trailing: const Icon(Icons.visibility_rounded),
                onTap: () => _openDocument(context, doc),
              ),
            );
          }),
      ],
    );
  }
}
