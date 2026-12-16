import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/core/utils/responsive.dart';
import 'package:food_user_application/core/widgets/app_toast.dart';
import 'package:food_user_application/features/bulk_menu/data/bulk_menu_repository.dart';
import 'package:food_user_application/features/bulk_menu/domain/bulk_menu_models.dart';
import 'package:food_user_application/features/bulk_menu/presentation/controllers/bulk_menu_controller.dart';
import 'package:food_user_application/features/bulk_menu/presentation/widgets/bulk_menu_widgets.dart';

const _xlsxMime =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

const _approvalNote =
    'Items you import are sent to Fudron for approval. They show on your '
    'menu as pending and reach customers once approved.';

enum _RowFilter { all, problems, duplicates, valid }

/// Bulk menu upload: one Excel file (.xlsx) with image links in it (web:
/// BulkMenuImportWizard).
class BulkMenuUploadScreen extends ConsumerStatefulWidget {
  const BulkMenuUploadScreen({super.key});

  @override
  ConsumerState<BulkMenuUploadScreen> createState() =>
      _BulkMenuUploadScreenState();
}

class _BulkMenuUploadScreenState extends ConsumerState<BulkMenuUploadScreen> {
  bool _fullTemplate = false;
  bool _templateBusy = false;
  bool _picking = false;
  _RowFilter _filter = _RowFilter.all;

  BulkMenuController get _ctrl => ref.read(bulkMenuControllerProvider.notifier);

  // template

  Future<void> _downloadTemplate() async {
    if (_templateBusy) return;
    setState(() => _templateBusy = true);
    final entity = ref.read(bulkMenuControllerProvider).entity;
    try {
      final bytes = await _ctrl.downloadTemplate(full: _fullTemplate);
      if (!mounted) return;
      await _showTemplateActions(
        bytes,
        'fudron-menu-${entity.value}${_fullTemplate ? '-full' : ''}-template.xlsx',
      );
    } catch (e) {
      if (!mounted) return;
      AppToast.show(
        context,
        BulkMenuException.from(
          e,
          'The template could not be downloaded.',
        ).message,
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _templateBusy = false);
    }
  }

  Future<void> _showTemplateActions(Uint8List bytes, String fileName) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        // Scrolls on short (landscape) screens / large font scales.
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Template ready ($fileName)',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.save_alt, color: AppColors.primary),
                title: const Text('Save to phone'),
                subtitle: const Text('Choose a folder, e.g. Downloads'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _saveTemplate(bytes, fileName);
                },
              ),
              Builder(
                builder: (tileContext) => ListTile(
                  leading: const Icon(
                    Icons.ios_share_rounded,
                    color: AppColors.primary,
                  ),
                  title: const Text('Open or share'),
                  subtitle: const Text(
                    'Open in Excel / Google Sheets, or send it to your computer',
                  ),
                  onTap: () {
                    final box = tileContext.findRenderObject() as RenderBox?;
                    final origin = box == null
                        ? null
                        : box.localToGlobal(Offset.zero) & box.size;
                    Navigator.of(sheetContext).pop();
                    _shareTemplate(bytes, fileName, origin);
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveTemplate(Uint8List bytes, String fileName) async {
    try {
      final uri = await FilePicker.saveFile(
        fileName: fileName,
        bytes: bytes,
        mimeType: _xlsxMime,
        dialogTitle: 'Save template',
        allowedExtensions: const ['xlsx'],
      );
      if (!mounted || uri == null) return;
      AppToast.show(context, 'Template saved', isSuccess: true);
    } catch (_) {
      if (!mounted) return;
      AppToast.show(
        context,
        'Could not save the file. Try "Open or share" instead.',
        isError: true,
      );
    }
  }

  Future<void> _shareTemplate(
    Uint8List bytes,
    String fileName,
    Rect? origin,
  ) async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}${Platform.pathSeparator}$fileName');
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: _xlsxMime, name: fileName)],
          subject: 'Fudron menu template',
          sharePositionOrigin: origin,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      AppToast.show(context, 'Could not open the share menu.', isError: true);
    }
  }

  // pick file

  Future<void> _pickFile() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: 'Choose the Excel file',
        type: FileType.custom,
        allowedExtensions: const ['xlsx'],
      );
      if (picked == null || !mounted) return;
      final known = picked.lengthSync();
      final early = known == null ? null : checkPickedFile(picked.name, known);
      if (early != null) {
        // Don't read a file the server would refuse anyway.
        _ctrl.rejectFile(early);
        return;
      }
      // Read it NOW: the picker's copy is not guaranteed to stay around.
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      _ctrl.setFile(picked.name, bytes);
    } on PlatformException catch (e) {
      if (!mounted) return;
      AppToast.show(
        context,
        e.message ?? 'Could not open the file picker.',
        isError: true,
      );
    } catch (_) {
      if (!mounted) return;
      AppToast.show(
        context,
        'Could not read the selected file.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  // build

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(bulkMenuControllerProvider);
    final secondary = bulkSecondaryText(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          onPressed: () {
            if (context.canPop()) context.pop();
          },
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bulk menu upload',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            Text(
              'Excel file with image links',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: secondary, fontSize: 13),
            ),
          ],
        ),
        centerTitle: false,
      ),
      body: SafeArea(top: false, child: _body(context, state)),
      bottomNavigationBar: _bottomBar(context, state),
    );
  }

  EdgeInsets _pad(BuildContext context) {
    final h =
        ((MediaQuery.sizeOf(context).width - Breakpoints.formMaxWidth) / 2)
            .clamp(16.0, double.infinity);
    return EdgeInsets.symmetric(horizontal: h);
  }

  Widget _body(BuildContext context, BulkMenuState state) {
    return switch (state.step) {
      BulkStep.pick => _pickStep(context, state),
      BulkStep.uploading => _uploadingStep(context, state),
      BulkStep.preview => _rowsStep(
        context,
        state,
        rows: state.validation?.rows ?? const [],
        header: _previewHeader(context, state),
      ),
      BulkStep.importing => _importingStep(context, state),
      BulkStep.result => _rowsStep(
        context,
        state,
        rows: (state.status?.rows ?? const <BulkRow>[])
            .where((r) => r.notImported)
            .toList(),
        header: _resultHeader(context, state),
        filterable: false,
      ),
    };
  }

  Widget? _bottomBar(BuildContext context, BulkMenuState state) {
    Widget bar(List<Widget> children) => SafeArea(
      child: Padding(
        padding: _pad(context).copyWith(top: 8, bottom: 12),
        child: Row(children: children),
      ),
    );

    switch (state.step) {
      case BulkStep.pick:
        return bar([
          Expanded(
            child: _primaryButton(
              label: 'Upload & check',
              icon: Icons.cloud_upload_outlined,
              onPressed: state.hasFile ? _ctrl.validate : null,
            ),
          ),
        ]);
      case BulkStep.preview:
        final summary = state.validation?.summary ?? const BulkSummary();
        final count = summary.validTotal;
        return bar([
          OutlinedButton(
            onPressed: state.starting ? null : _ctrl.backToPick,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('Another file'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _primaryButton(
              label: count > 0
                  ? 'Import $count ${count == 1 ? 'row' : 'rows'}'
                  : 'Nothing to import',
              icon: Icons.playlist_add_check_rounded,
              busy: state.starting,
              onPressed: summary.canImport && !state.starting
                  ? _ctrl.startImport
                  : null,
            ),
          ),
        ]);
      case BulkStep.result:
        return bar([
          OutlinedButton(
            onPressed: _ctrl.backToPick,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('Upload another'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _primaryButton(
              label: 'Done',
              icon: Icons.check_rounded,
              onPressed: () {
                if (context.canPop()) context.pop();
              },
            ),
          ),
        ]);
      case BulkStep.uploading:
      case BulkStep.importing:
        return null;
    }
  }

  Widget _primaryButton({
    required String label,
    required IconData icon,
    VoidCallback? onPressed,
    bool busy = false,
  }) {
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      icon: busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Icon(icon),
      label: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
      ),
    );
  }

  // step: pick

  Widget _pickStep(BuildContext context, BulkMenuState state) {
    final secondary = bulkSecondaryText(context);
    return ListView(
      padding: _pad(context).copyWith(top: 8, bottom: 24),
      children: [
        if (state.error != null) ...[
          BulkBanner.error(state.error!, onClose: _ctrl.clearError),
          const SizedBox(height: 12),
        ],
        BulkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BulkSectionTitle('How it works'),
              const SizedBox(height: 8),
              for (final (i, line) in const [
                'Pick what you are uploading and download the template.',
                'Fill one row per item. For images paste a full link '
                    '(https://...jpg / png / webp) — the server downloads it.',
                'Choose the filled .xlsx file. It is checked first; nothing '
                    'is added until you tap Import.',
              ].indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 10,
                        backgroundColor: AppColors.primary,
                        child: Text(
                          '${i + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          line,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.35,
                            color: secondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 4),
              const BulkBanner.info(_approvalNote),
            ],
          ),
        ),
        const SizedBox(height: 12),
        BulkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BulkSectionTitle('1. What are you uploading?'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final e in BulkEntity.values)
                    ChoiceChip(
                      label: Text(e.label),
                      selected: state.entity == e,
                      selectedColor: AppColors.primaryTintStrong,
                      onSelected: (_) => _ctrl.setEntity(e),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _fullTemplate,
                activeTrackColor: AppColors.primary,
                onChanged: (v) => setState(() => _fullTemplate = v),
                title: const Text(
                  'Include all optional columns',
                  style: TextStyle(fontSize: 14),
                ),
                subtitle: Text(
                  'Tags, discounts, timings, variants and more',
                  style: TextStyle(fontSize: 12, color: secondary),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _templateBusy ? null : _downloadTemplate,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: _templateBusy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download_rounded),
                  label: Text(
                    'Download ${state.entity.label.toLowerCase()} template',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        BulkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BulkSectionTitle('2. Choose the filled Excel file'),
              const SizedBox(height: 4),
              Text(
                '.xlsx only, up to 10 MB and '
                '$kBulkMaxRowsPerSheet rows per sheet.',
                style: TextStyle(fontSize: 12, color: secondary),
              ),
              const SizedBox(height: 12),
              if (state.hasFile)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.successDeep.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.table_chart_rounded,
                        color: AppColors.successDeep,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              state.fileName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              _formatBytes(state.fileBytes!.length),
                              style: TextStyle(fontSize: 12, color: secondary),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove',
                        onPressed: _ctrl.clearFile,
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _picking ? null : _pickFile,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: _picking
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.attach_file_rounded),
                    label: const Text('Choose .xlsx file'),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
  }

  // step: uploading

  Widget _uploadingStep(BuildContext context, BulkMenuState state) {
    final f = state.uploadFraction;
    return ListView(
      padding: _pad(context).copyWith(top: 24, bottom: 24),
      children: [
        BulkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BulkSectionTitle(
                f != null
                    ? 'Uploading… ${(f * 100).floor()}%'
                    : 'Checking your rows…',
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: f,
                  minHeight: 8,
                  color: AppColors.primary,
                  backgroundColor: AppColors.primaryTint,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${state.fileName ?? ''}\nBig files can take a few minutes. '
                'Please keep this screen open.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: bulkSecondaryText(context),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // step: preview / result

  static bool _matches(_RowFilter filter, BulkRow r) => switch (filter) {
    _RowFilter.all => true,
    _RowFilter.problems => r.isInvalid,
    _RowFilter.duplicates => r.isDuplicate,
    _RowFilter.valid => !r.isInvalid,
  };

  Widget _rowsStep(
    BuildContext context,
    BulkMenuState state, {
    required List<BulkRow> rows,
    required Widget header,
    bool filterable = true,
  }) {
    final shown = filterable
        ? rows.where((r) => _matches(_filter, r)).toList()
        : rows;
    final pad = _pad(context);
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: pad.copyWith(top: 8),
          sliver: SliverToBoxAdapter(child: header),
        ),
        if (filterable)
          SliverPadding(
            padding: pad.copyWith(top: 12, bottom: 8),
            sliver: SliverToBoxAdapter(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final (f, label) in const [
                      (_RowFilter.all, 'All'),
                      (_RowFilter.problems, 'Invalid'),
                      (_RowFilter.duplicates, 'Duplicates'),
                      (_RowFilter.valid, 'Valid'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                            '$label (${rows.where((r) => _matches(f, r)).length})',
                          ),
                          selected: _filter == f,
                          selectedColor: AppColors.primaryTintStrong,
                          onSelected: (_) => setState(() => _filter = f),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        if (!filterable && rows.isNotEmpty)
          SliverPadding(
            padding: pad.copyWith(top: 16, bottom: 8),
            sliver: const SliverToBoxAdapter(
              child: BulkSectionTitle('Rows not imported'),
            ),
          ),
        SliverPadding(
          padding: pad.copyWith(bottom: 24),
          sliver: shown.isEmpty
              ? SliverToBoxAdapter(
                  child: filterable
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'No rows here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: bulkSecondaryText(context)),
                          ),
                        )
                      : const SizedBox.shrink(),
                )
              : SliverList.builder(
                  itemCount: shown.length,
                  itemBuilder: (_, i) => BulkRowTile(row: shown[i]),
                ),
        ),
      ],
    );
  }

  Widget _previewHeader(BuildContext context, BulkMenuState state) {
    final v = state.validation!;
    final s = v.summary;
    final showFood = v.entity != BulkEntity.addon;
    final showAddon = v.entity != BulkEntity.food;
    final secondary = bulkSecondaryText(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (state.error != null) ...[
          BulkBanner.error(state.error!, onClose: _ctrl.clearError),
          const SizedBox(height: 12),
        ],
        BulkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BulkSectionTitle(
                'File checked',
                trailing: Text(
                  v.jobCode,
                  style: TextStyle(fontSize: 12, color: secondary),
                ),
              ),
              if (s.fileName.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    s.fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: secondary),
                  ),
                ),
              if (showFood) ...[
                const SizedBox(height: 12),
                const Text(
                  'Foods',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                BulkStatRow(
                  tiles: [
                    BulkStatTile(label: 'Rows', value: s.food.total),
                    BulkStatTile(
                      label: 'Valid',
                      value: s.food.valid,
                      color: AppColors.successDeep,
                    ),
                    BulkStatTile(
                      label: 'Invalid',
                      value: s.food.invalid,
                      color: AppColors.errorDeep,
                    ),
                    BulkStatTile(
                      label: 'Duplicates',
                      value: s.food.duplicates,
                      color: AppColors.warning,
                    ),
                  ],
                ),
              ],
              if (showAddon) ...[
                const SizedBox(height: 12),
                const Text(
                  'Add-ons',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                BulkStatRow(
                  tiles: [
                    BulkStatTile(label: 'Rows', value: s.addon.total),
                    BulkStatTile(
                      label: 'Valid',
                      value: s.addon.valid,
                      color: AppColors.successDeep,
                    ),
                    BulkStatTile(
                      label: 'Invalid',
                      value: s.addon.invalid,
                      color: AppColors.errorDeep,
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Text(
                '${s.imagesReferenced} image '
                '${s.imagesReferenced == 1 ? 'link' : 'links'} will be '
                'downloaded during the import.',
                style: TextStyle(fontSize: 12, color: secondary),
              ),
            ],
          ),
        ),
        if (s.food.duplicates > 0) ...[
          const SizedBox(height: 12),
          BulkCard(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
            child: RadioGroup<DuplicateMode>(
              groupValue: state.duplicateMode,
              onChanged: (m) {
                if (m != null && !state.starting) _ctrl.setDuplicateMode(m);
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: BulkSectionTitle(
                      '${s.food.duplicates} possible '
                      '${s.food.duplicates == 1 ? 'duplicate' : 'duplicates'}',
                    ),
                  ),
                  const RadioListTile<DuplicateMode>(
                    value: DuplicateMode.skip,
                    activeColor: AppColors.primary,
                    title: Text('Skip duplicates'),
                    subtitle: Text(
                      'Foods with the same name and category are not added again',
                    ),
                  ),
                  const RadioListTile<DuplicateMode>(
                    value: DuplicateMode.createAnyway,
                    activeColor: AppColors.primary,
                    title: Text('Create anyway'),
                    subtitle: Text('Add them as new items'),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (!s.canImport) ...[
          const SizedBox(height: 12),
          const BulkBanner.warning(
            'No row is valid. Fix the errors below in Excel and upload the '
            'file again.',
          ),
        ] else ...[
          const SizedBox(height: 12),
          const BulkBanner.info(_approvalNote),
        ],
      ],
    );
  }

  // step: importing

  Widget _importingStep(BuildContext context, BulkMenuState state) {
    final status = state.status;
    final progress =
        status?.progress ??
        BulkProgress(
          food: BulkProgressPart(
            total: state.validation?.summary.food.valid ?? 0,
          ),
          addon: BulkProgressPart(
            total: state.validation?.summary.addon.valid ?? 0,
          ),
        );
    final counters = status?.counters ?? const BulkCounters();
    final queued = status == null || status.status == 'queued';
    return ListView(
      padding: _pad(context).copyWith(top: 24, bottom: 24),
      children: [
        BulkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BulkSectionTitle(
                queued
                    ? 'Starting the import…'
                    : 'Importing… ${progress.percent}%',
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: queued && progress.done == 0
                      ? null
                      : progress.fraction,
                  minHeight: 8,
                  color: AppColors.primary,
                  backgroundColor: AppColors.primaryTint,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${progress.done} of ${progress.total} rows done',
                style: TextStyle(
                  fontSize: 13,
                  color: bulkSecondaryText(context),
                ),
              ),
              const SizedBox(height: 12),
              BulkStatRow(
                tiles: [
                  BulkStatTile(
                    label: 'Imported',
                    value: counters.imported,
                    color: AppColors.successDeep,
                  ),
                  BulkStatTile(
                    label: 'Skipped',
                    value: counters.skipped,
                    color: AppColors.warning,
                  ),
                  BulkStatTile(
                    label: 'Failed',
                    value: counters.failed,
                    color: AppColors.errorDeep,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Images are downloaded from your links, so this can take a '
                'while. The import keeps running on the server even if you '
                'leave this screen.',
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: bulkSecondaryText(context),
                ),
              ),
            ],
          ),
        ),
        if (state.pollWarning != null) ...[
          const SizedBox(height: 12),
          BulkBanner.warning(
            state.pollStopped
                ? '${state.pollWarning!} Progress checks are paused.'
                : '${state.pollWarning!} Retrying…',
          ),
        ],
        if (state.pollStopped) ...[
          const SizedBox(height: 12),
          _primaryButton(
            label: 'Check again',
            icon: Icons.refresh_rounded,
            onPressed: _ctrl.resumePolling,
          ),
        ],
      ],
    );
  }

  // step: result

  Widget _resultHeader(BuildContext context, BulkMenuState state) {
    final status = state.status!;
    final c = status.counters;
    final invalid = (status.rows ?? const <BulkRow>[])
        .where((r) => r.isInvalid)
        .length;
    final failed = status.isFailed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BulkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    failed
                        ? Icons.error_outline_rounded
                        : Icons.check_circle_rounded,
                    color: failed ? AppColors.errorDeep : AppColors.successDeep,
                    size: 28,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      failed ? 'Import stopped' : 'Import finished',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                  ),
                  // Capped so a long job code can't push the row off screen.
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.35,
                    ),
                    child: Text(
                      status.jobCode,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: bulkSecondaryText(context),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              BulkStatRow(
                tiles: [
                  BulkStatTile(
                    label: 'Imported',
                    value: c.imported,
                    color: AppColors.successDeep,
                  ),
                  BulkStatTile(
                    label: 'Skipped',
                    value: c.skipped,
                    color: AppColors.warning,
                  ),
                  BulkStatTile(
                    label: 'Failed',
                    value: c.failed,
                    color: AppColors.errorDeep,
                  ),
                  BulkStatTile(
                    label: 'Invalid',
                    value: invalid,
                    color: AppColors.errorDeep,
                  ),
                ],
              ),
            ],
          ),
        ),
        if (failed) ...[
          const SizedBox(height: 12),
          BulkBanner.error(
            status.error.isNotEmpty
                ? status.error
                : 'The import stopped on the server. Rows already imported '
                      'are kept.',
          ),
        ],
        if (c.imported > 0) ...[
          const SizedBox(height: 12),
          const BulkBanner.info(_approvalNote),
        ],
      ],
    );
  }
}
