import 'dart:io';
import 'package:drift/drift.dart' as drift;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/design_system/app_colors.dart';
import '../../../../core/design_system/app_text.dart';
import '../../../../core/enums/item_enums.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/notifications/reminder_scheduler.dart';
import '../../../../core/storage/local_file_storage.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/image_compressor.dart';
import '../../../../core/services/lost_data_service.dart';
import '../../document_scanner/services/ocr_parser_service.dart';
import '../../../shared/widgets/widgets.dart';
import '../cubit/items_cubit.dart';
import '../domain/entities/tracked_item_entity.dart';

class AddEditItemPage extends StatefulWidget {
  final TrackedItemEntity? existingItem;
  final ItemSubcategory? initialSubcategory;
  final String? initialTitle;
  final StorageLocation? initialStorageLocation;
  final bool initialNoExpiry;

  const AddEditItemPage({
    super.key,
    this.existingItem,
    this.initialSubcategory,
    this.initialTitle,
    this.initialStorageLocation,
    this.initialNoExpiry = false,
  });

  @override
  State<AddEditItemPage> createState() => _AddEditItemPageState();
}

class _AddEditItemPageState extends State<AddEditItemPage> {
  final _formKey = GlobalKey<FormState>();

  late ItemSubcategory _selectedSubcategory;
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _providerOrSellerController;
  late final TextEditingController _docNumberController;
  late final TextEditingController _vehicleNumberController;
  late final TextEditingController _amountController;
  late final TextEditingController _quantityController;

  DateTime? _selectedTargetDate;
  DateTime? _selectedStartDate;
  StorageLocation _selectedStorage = StorageLocation.pantry;
  String _quantityUnit = 'units';
  String _billingCycle = 'monthly';
  late bool _noExpiryDate;

  final List<int> _reminderOffsets = [7, 1];
  final List<File> _attachedFiles = [];
  bool _isSaving = false;
  bool _isExtractingText = false;

  @override
  void initState() {
    super.initState();
    final item = widget.existingItem;
    _selectedSubcategory =
        item?.subcategory ?? widget.initialSubcategory ?? ItemSubcategory.bill;

    if (widget.initialStorageLocation != null) {
      _selectedStorage = widget.initialStorageLocation!;
    }

    _titleController =
        TextEditingController(text: item?.title ?? widget.initialTitle ?? '');
    _descriptionController =
        TextEditingController(text: item?.description ?? '');
    _providerOrSellerController = TextEditingController(
      text: item?.billDetails?.providerName ??
          item?.warrantyDetails?.seller ??
          item?.insuranceDetails?.provider ??
          item?.purchaseDetails?.seller ??
          item?.subscriptionDetails?.serviceName ??
          '',
    );
    _docNumberController = TextEditingController(
      text: item?.insuranceDetails?.policyNumber ??
          item?.documentDetails?.documentNumber ??
          item?.billDetails?.accountNumber ??
          item?.groceryDetails?.batchNumber ??
          '',
    );
    _vehicleNumberController = TextEditingController(
      text: item?.insuranceDetails?.vehicleNumber ?? '',
    );
    _amountController = TextEditingController(
      text: item?.billDetails?.amount?.toString() ??
          item?.warrantyDetails?.purchaseAmount?.toString() ??
          item?.insuranceDetails?.premiumAmount?.toString() ??
          item?.subscriptionDetails?.amount?.toString() ??
          item?.purchaseDetails?.purchaseAmount?.toString() ??
          '',
    );
    _quantityController = TextEditingController(
      text: item?.groceryDetails?.quantityRemaining.toString() ?? '1',
    );

    _selectedTargetDate = item?.targetDate;
    _selectedStartDate = item?.startDate;
    _billingCycle = item?.subscriptionDetails?.billingCycle ?? 'monthly';
    _noExpiryDate = item != null
        ? (item.subcategory == ItemSubcategory.document &&
            item.targetDate == null)
        : (widget.initialNoExpiry ||
            (_selectedSubcategory == ItemSubcategory.document &&
                _looksLikeNoExpiryTitle(_titleController.text)));

    if (item?.groceryDetails != null) {
      _selectedStorage =
          StorageLocation.fromCode(item!.groceryDetails!.storageLocation);
      _quantityUnit = item.groceryDetails!.quantityUnit;
    }

    if (item == null) {
      _reminderOffsets.clear();
      _reminderOffsets
          .addAll(ReminderScheduler.getDefaultOffsets(_selectedSubcategory));
    } else {
      _reminderOffsets.clear();
      _reminderOffsets.addAll(item.reminderRules.map((r) => r.offsetDays));
      if (_reminderOffsets.isEmpty) {
        _reminderOffsets
            .addAll(ReminderScheduler.getDefaultOffsets(_selectedSubcategory));
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkLostData();
      LostDataService.instance.recoveredFileNotifier
          .addListener(_onRecoveredFileChanged);
    });
  }

  void _onRecoveredFileChanged() {
    final file = LostDataService.instance.recoveredFileNotifier.value;
    if (file != null && mounted) {
      LostDataService.instance.clearRecoveredFile();
      _processAttachedFile(file);
    }
  }

  Future<void> _checkLostData() async {
    try {
      final response = await ImagePicker().retrieveLostData();
      if (response.isEmpty) return;
      final file = response.file;
      if (file != null && mounted) {
        final compressed = await ImageCompressor.compress(file.path,
            purpose: ImagePurpose.document);
        await _processAttachedFile(File(compressed));
      }
    } catch (e) {
      debugPrint('retrieveLostData error: $e');
    }
  }

  @override
  void dispose() {
    LostDataService.instance.recoveredFileNotifier
        .removeListener(_onRecoveredFileChanged);
    _titleController.dispose();
    _descriptionController.dispose();
    _providerOrSellerController.dispose();
    _docNumberController.dispose();
    _vehicleNumberController.dispose();
    _amountController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  ItemCategory get _categoryForSubcategory {
    switch (_selectedSubcategory) {
      case ItemSubcategory.bill:
      case ItemSubcategory.warranty:
      case ItemSubcategory.insurance:
      case ItemSubcategory.subscription:
      case ItemSubcategory.purchase:
        return ItemCategory.lifePocket;
      case ItemSubcategory.grocery:
        return ItemCategory.lifePocket;
      case ItemSubcategory.document:
        return ItemCategory.docAlert;
    }
  }

  Color get _categoryThemeColor {
    switch (_categoryForSubcategory) {
      case ItemCategory.lifePocket:
        return AppColors.lifePocketColor;
      case ItemCategory.callAlert:
        return AppColors.callAlertColor;
      case ItemCategory.docAlert:
        return AppColors.docAlertColor;
      case ItemCategory.medicineCare:
        return AppColors.medicineCareColor;
    }
  }

  IconData get _categoryIcon {
    switch (_selectedSubcategory) {
      case ItemSubcategory.bill:
        return Icons.receipt_long_rounded;
      case ItemSubcategory.warranty:
        return Icons.verified_user_rounded;
      case ItemSubcategory.insurance:
        return Icons.health_and_safety_rounded;
      case ItemSubcategory.subscription:
        return Icons.subscriptions_rounded;
      case ItemSubcategory.purchase:
        return Icons.shopping_bag_rounded;
      case ItemSubcategory.grocery:
        return Icons.apple_rounded;
      case ItemSubcategory.document:
        return Icons.badge_rounded;
    }
  }

  String get _appBarTitle {
    if (widget.existingItem != null) {
      return AppStrings.editSubTitle
          .trSafe({'type': _selectedSubcategory.localizedName});
    }
    switch (_selectedSubcategory) {
      case ItemSubcategory.bill:
        return AppStrings.addBillReceiptTitle.trSafe();
      case ItemSubcategory.warranty:
        return AppStrings.addWarrantyTitle.trSafe();
      case ItemSubcategory.subscription:
        return AppStrings.addSubscriptionTitle.trSafe();
      case ItemSubcategory.insurance:
        return AppStrings.addInsuranceTitle.trSafe();
      case ItemSubcategory.purchase:
        return AppStrings.addPurchaseTitle.trSafe();
      case ItemSubcategory.grocery:
        return AppStrings.addGroceryTitle.trSafe();
      case ItemSubcategory.document:
        return AppStrings.addDocumentTitle.trSafe();
    }
  }

  String get _appBarSubtitle {
    if (widget.existingItem != null) {
      return AppStrings.updateDetailsReminders.trSafe();
    }
    switch (_selectedSubcategory) {
      case ItemSubcategory.bill:
        return AppStrings.subBillPrompt.trSafe();
      case ItemSubcategory.warranty:
        return AppStrings.subWarrantyPrompt.trSafe();
      case ItemSubcategory.subscription:
        return AppStrings.subSubscriptionPrompt.trSafe();
      case ItemSubcategory.insurance:
        return AppStrings.subInsurancePrompt.trSafe();
      case ItemSubcategory.purchase:
        return AppStrings.subPurchasePrompt.trSafe();
      case ItemSubcategory.grocery:
        return AppStrings.subGroceryPrompt.trSafe();
      case ItemSubcategory.document:
        return AppStrings.subDocumentPrompt.trSafe();
    }
  }

  String get _scanBannerTitle {
    switch (_selectedSubcategory) {
      case ItemSubcategory.bill:
        return AppStrings.bannerBillTitle.trSafe();
      case ItemSubcategory.warranty:
        return AppStrings.bannerWarrantyTitle.trSafe();
      case ItemSubcategory.subscription:
        return AppStrings.bannerSubscriptionTitle.trSafe();
      case ItemSubcategory.insurance:
        return AppStrings.bannerInsuranceTitle.trSafe();
      case ItemSubcategory.purchase:
        return AppStrings.bannerPurchaseTitle.trSafe();
      case ItemSubcategory.grocery:
        return AppStrings.bannerGroceryTitle.trSafe();
      case ItemSubcategory.document:
        return AppStrings.bannerDocumentTitle.trSafe();
    }
  }

  String get _scanBannerSubtitle {
    switch (_selectedSubcategory) {
      case ItemSubcategory.bill:
        return AppStrings.bannerBillSub.trSafe();
      case ItemSubcategory.warranty:
        return AppStrings.bannerWarrantySub.trSafe();
      case ItemSubcategory.subscription:
        return AppStrings.bannerSubscriptionSub.trSafe();
      case ItemSubcategory.insurance:
        return AppStrings.bannerInsuranceSub.trSafe();
      case ItemSubcategory.purchase:
        return AppStrings.bannerPurchaseSub.trSafe();
      case ItemSubcategory.grocery:
        return AppStrings.bannerGrocerySub.trSafe();
      case ItemSubcategory.document:
        return AppStrings.bannerDocumentSub.trSafe();
    }
  }

  String get _titleFieldLabel {
    switch (_selectedSubcategory) {
      case ItemSubcategory.bill:
        return AppStrings.labelBillName.trSafe();
      case ItemSubcategory.warranty:
        return AppStrings.labelProductItemName.trSafe();
      case ItemSubcategory.subscription:
        return AppStrings.labelServiceName.trSafe();
      case ItemSubcategory.insurance:
        return AppStrings.labelPolicyName.trSafe();
      case ItemSubcategory.purchase:
        return AppStrings.labelProductStoreName.trSafe();
      case ItemSubcategory.grocery:
        return AppStrings.labelFoodItemName.trSafe();
      case ItemSubcategory.document:
        return AppStrings.labelDocumentName.trSafe();
    }
  }

  String get _titleFieldHint {
    switch (_selectedSubcategory) {
      case ItemSubcategory.bill:
        return AppStrings.hintBillName.trSafe();
      case ItemSubcategory.warranty:
        return AppStrings.hintWarrantyName.trSafe();
      case ItemSubcategory.subscription:
        return AppStrings.hintSubscriptionName.trSafe();
      case ItemSubcategory.insurance:
        return AppStrings.hintInsuranceName.trSafe();
      case ItemSubcategory.purchase:
        return AppStrings.hintPurchaseName.trSafe();
      case ItemSubcategory.grocery:
        return AppStrings.hintGroceryName.trSafe();
      case ItemSubcategory.document:
        return AppStrings.hintDocumentName.trSafe();
    }
  }

  bool _looksLikeNoExpiryTitle(String title) {
    final lower = title.toLowerCase();
    return lower.contains('aadhaar') ||
        lower.contains('aadhar') ||
        lower.contains('pan') ||
        lower.contains('identity') ||
        lower.contains('voter') ||
        lower.contains('ration') ||
        lower.contains('certificate');
  }

  bool get _isDateOptional =>
      (_selectedSubcategory == ItemSubcategory.document && _noExpiryDate) ||
      _selectedSubcategory == ItemSubcategory.purchase;

  bool get _shouldShowVehicleField {
    if (_selectedSubcategory == ItemSubcategory.insurance) return true;
    if (_selectedSubcategory != ItemSubcategory.document) return false;
    if (_vehicleNumberController.text.trim().isNotEmpty) return true;
    if (_noExpiryDate) return false;
    final t = _titleController.text.toLowerCase();
    final isExplicitVehicleDoc = t.contains('vehicle') ||
        t.contains('rc') ||
        t.contains('puc') ||
        t.contains('car') ||
        t.contains('bike') ||
        t.contains('motor');
    if (isExplicitVehicleDoc) return true;
    final isNonVehicleDoc = t.contains('driving licen') ||
        t.contains('driver licen') ||
        RegExp(r'\bdl\b').hasMatch(t) ||
        t.contains('passport') ||
        t.contains('visa') ||
        _looksLikeNoExpiryTitle(t);
    return !isNonVehicleDoc;
  }

  String get _targetDateFieldLabel {
    switch (_selectedSubcategory) {
      case ItemSubcategory.bill:
        return AppStrings.paymentDueDateReq.trSafe();
      case ItemSubcategory.subscription:
        return AppStrings.nextPaymentDateReq.trSafe();
      case ItemSubcategory.purchase:
        return AppStrings.returnDeadlineOptional.trSafe();
      case ItemSubcategory.document:
        return _noExpiryDate
            ? AppStrings.expiryDateOptional.trSafe()
            : AppStrings.expiryDateReq.trSafe();
      default:
        return AppStrings.expiryDateReq.trSafe();
    }
  }

  List<Map<String, dynamic>> get _quickDatePresets {
    switch (_selectedSubcategory) {
      case ItemSubcategory.grocery:
        return [
          {'label': AppStrings.presetTomorrow.trSafe(), 'days': 1},
          {'label': AppStrings.presetIn3Days.trSafe(), 'days': 3},
          {'label': AppStrings.presetIn1Week.trSafe(), 'days': 7},
          {'label': AppStrings.presetIn2Weeks.trSafe(), 'days': 14},
          {'label': AppStrings.presetIn1Month.trSafe(), 'days': 30},
        ];
      case ItemSubcategory.bill:
      case ItemSubcategory.subscription:
        return [
          {'label': AppStrings.presetTomorrow.trSafe(), 'days': 1},
          {'label': AppStrings.presetIn3Days.trSafe(), 'days': 3},
          {'label': AppStrings.presetIn1Week.trSafe(), 'days': 7},
          {'label': AppStrings.presetIn15Days.trSafe(), 'days': 15},
          {'label': AppStrings.presetIn1Month.trSafe(), 'days': 30},
        ];
      case ItemSubcategory.warranty:
      case ItemSubcategory.insurance:
      case ItemSubcategory.document:
      case ItemSubcategory.purchase:
        return [
          {'label': AppStrings.presetIn6Months.trSafe(), 'days': 180},
          {'label': AppStrings.presetIn1Year.trSafe(), 'days': 365},
          {'label': AppStrings.presetIn2Years.trSafe(), 'days': 730},
          {'label': AppStrings.presetIn3Years.trSafe(), 'days': 1095},
          {'label': AppStrings.presetIn5Years.trSafe(), 'days': 1825},
        ];
    }
  }

  List<int> get _availableReminderOffsets {
    switch (_selectedSubcategory) {
      case ItemSubcategory.grocery:
        return [7, 3, 2, 1, 0];
      case ItemSubcategory.bill:
      case ItemSubcategory.subscription:
        return [15, 7, 3, 1, 0];
      case ItemSubcategory.warranty:
      case ItemSubcategory.insurance:
      case ItemSubcategory.document:
      case ItemSubcategory.purchase:
        return [60, 30, 15, 7, 1];
    }
  }

  void _onSubcategoryChanged(ItemSubcategory sub) {
    setState(() {
      _selectedSubcategory = sub;
      _noExpiryDate = sub == ItemSubcategory.document &&
          _looksLikeNoExpiryTitle(_titleController.text);
      if (widget.existingItem == null) {
        _reminderOffsets.clear();
        _reminderOffsets.addAll(ReminderScheduler.getDefaultOffsets(sub));
      }
    });
  }

  Future<void> _pickAttachment() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.surfaceColor,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(AppStrings.attachPhotoOrDoc.trSafe(), style: AppText.h3),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded,
                    color: AppColors.primary),
                title: Text(AppStrings.takeAPhoto.trSafe()),
                subtitle: Text(AppStrings.captureDocBillItem.trSafe()),
                onTap: () async {
                  Navigator.pop(ctx);
                  final picker = ImagePicker();
                  final picked = await picker.pickImage(
                    source: ImageSource.camera,
                    maxWidth: 2000,
                    imageQuality: 85,
                  );
                  if (picked != null) {
                    final compressed = await ImageCompressor.compress(
                        picked.path,
                        purpose: ImagePurpose.document);
                    await _processAttachedFile(File(compressed));
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded,
                    color: AppColors.secondary),
                title: Text(AppStrings.choosePhotoGalleryShort.trSafe()),
                subtitle: Text(AppStrings.selectPhotoGallery.trSafe()),
                onTap: () async {
                  Navigator.pop(ctx);
                  final picker = ImagePicker();
                  final picked = await picker.pickImage(
                    source: ImageSource.gallery,
                    maxWidth: 2000,
                    imageQuality: 85,
                  );
                  if (picked != null) {
                    final compressed = await ImageCompressor.compress(
                        picked.path,
                        purpose: ImagePurpose.document);
                    await _processAttachedFile(File(compressed));
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_rounded,
                    color: AppColors.dangerRed),
                title: Text(AppStrings.uploadPdfDocument.trSafe()),
                subtitle: Text(AppStrings.selectPdfBillPolicy.trSafe()),
                onTap: () async {
                  Navigator.pop(ctx);
                  final result = await FilePicker.platform.pickFiles(
                    type: FileType.custom,
                    allowedExtensions: ['pdf', 'PDF'],
                    withData: true,
                  );
                  if (result != null && result.files.isNotEmpty) {
                    final pickedFile = result.files.single;
                    File? fileToProcess;
                    if (pickedFile.path != null &&
                        File(pickedFile.path!).existsSync()) {
                      fileToProcess = File(pickedFile.path!);
                    } else if (pickedFile.bytes != null) {
                      final tempDir = await getTemporaryDirectory();
                      final safeName = pickedFile.name
                          .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
                      final tempFile = File('${tempDir.path}/$safeName');
                      await tempFile.writeAsBytes(pickedFile.bytes!);
                      fileToProcess = tempFile;
                    }
                    if (fileToProcess != null) {
                      await _processAttachedFile(fileToProcess);
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _isGenericTitle(String text) {
    final lower = text.trim().toLowerCase();
    return lower.isEmpty ||
        lower == 'bill' ||
        lower == 'item' ||
        lower == 'new item' ||
        lower == 'document' ||
        lower == 'receipt';
  }

  Future<void> _processAttachedFile(File file) async {
    setState(() {
      _attachedFiles.add(file);
      _isExtractingText = true;
    });

    showToast(
      context,
      AppStrings.readingDocToast.trSafe(),
      icon: Icons.document_scanner_rounded,
      type: ToastType.info,
      duration: const Duration(seconds: 4),
    );

    try {
      final rawText = await OcrParserService.extractText(file);
      debugPrint('AddEditItemPage: Extracted text length: ${rawText.length}');
      if (!mounted) return;

      if (rawText.trim().isEmpty) {
        setState(() {
          _isExtractingText = false;
        });
        showToast(
          context,
          AppStrings.noReadableTextToast.trSafe(),
          icon: Icons.info_outline_rounded,
          type: ToastType.warning,
        );
        return;
      }

      final parser = const OcrParserService();
      final parsed = parser.parse(
          text: rawText, expectedSubcategory: _selectedSubcategory);

      setState(() {
        if (parsed.title != null &&
            (_titleController.text.trim().isEmpty ||
                _isGenericTitle(_titleController.text))) {
          _titleController.text = parsed.title!;
        }
        if (parsed.providerOrSeller != null) {
          _providerOrSellerController.text = parsed.providerOrSeller!;
        }
        if (parsed.documentOrPolicyNumber != null) {
          _docNumberController.text = parsed.documentOrPolicyNumber!;
        }
        if (parsed.vehicleNumber != null) {
          _vehicleNumberController.text = parsed.vehicleNumber!;
          if (_docNumberController.text.trim().isEmpty) {
            _docNumberController.text = parsed.vehicleNumber!;
          }
        }
        if (parsed.amount != null) {
          _amountController.text =
              parsed.amount!.toStringAsFixed(parsed.amount! % 1 == 0 ? 0 : 2);
        }
        if (parsed.detectedSubcategory != null) {
          _selectedSubcategory = parsed.detectedSubcategory!;
        }
        if (parsed.noExpiryDocument) {
          _noExpiryDate = true;
          _selectedTargetDate = parsed.expiryDate;
        } else if (parsed.expiryDate != null) {
          _noExpiryDate = false;
          _selectedTargetDate = parsed.expiryDate;
        }
        if (parsed.startDate != null) {
          _selectedStartDate = parsed.startDate;
        }
        _isExtractingText = false;
      });

      if (parsed.detectedFields.isNotEmpty) {
        showToast(
          context,
          AppStrings.autoFilledToast
              .trSafe({'fields': parsed.detectedFields.join(', ')}),
          icon: Icons.auto_awesome_rounded,
          type: ToastType.success,
          duration: const Duration(seconds: 5),
        );
      } else {
        showToast(
          context,
          AppStrings.docAttachedReviewToast.trSafe(),
          icon: Icons.check_circle_outline_rounded,
          type: ToastType.info,
        );
      }
    } catch (e) {
      debugPrint('Text extraction failed: $e');
      if (mounted) {
        setState(() {
          _isExtractingText = false;
        });
        showToast(
          context,
          AppStrings.docAttachedExtractionNote.trSafe({'error': '$e'}),
          icon: Icons.error_outline_rounded,
          type: ToastType.warning,
        );
      }
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedTargetDate ?? now.add(const Duration(days: 7)),
      firstDate: DateTime(1990),
      lastDate: DateTime(2055),
    );
    if (picked != null) {
      setState(() {
        _selectedTargetDate = picked;
      });
    }
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedStartDate ?? now,
      firstDate: DateTime(1990),
      lastDate: DateTime(2055),
    );
    if (picked != null) {
      setState(() {
        _selectedStartDate = picked;
      });
    }
  }

  void _applyQuickDatePreset(int days) {
    setState(() {
      _selectedTargetDate = DateTime.now().add(Duration(days: days));
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedTargetDate == null && !_isDateOptional) {
      showToast(
        context,
        AppStrings.selectExpiryOrDueToast.trSafe(),
        icon: Icons.event_busy_rounded,
        type: ToastType.warning,
      );
      return;
    }

    setState(() => _isSaving = true);
    final cubit = context.read<ItemsCubit>();
    final fileStorage = context.read<LocalFileStorage>();
    final uuid = const Uuid();

    final nowIso = DateTime.now().toUtc().toIso8601String();
    final itemId = widget.existingItem?.id ?? uuid.v4();
    final targetDateStr = _selectedTargetDate != null
        ? AppDateUtils.formatDateOnly(_selectedTargetDate!)
        : null;
    final offsetsToSave =
        _selectedTargetDate != null ? _reminderOffsets : <int>[];
    final startDateStr = _selectedStartDate != null
        ? AppDateUtils.formatDateOnly(_selectedStartDate!)
        : null;

    final baseItem = TrackedItemsCompanion(
      id: drift.Value(itemId),
      category: drift.Value(_categoryForSubcategory.code),
      subcategory: drift.Value(_selectedSubcategory.code),
      title: drift.Value(_titleController.text.trim()),
      description: drift.Value(_descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim()),
      purchaseDate: drift.Value(startDateStr),
      issueDate: drift.Value(startDateStr),
      startDate: drift.Value(startDateStr),
      dueDate: drift.Value(targetDateStr),
      expiryDate: drift.Value(targetDateStr),
      status: const drift.Value('active'),
      createdAt: drift.Value(widget.existingItem?.baseItem.createdAt ?? nowIso),
      updatedAt: drift.Value(nowIso),
    );

    // Prepare Category Details
    BillDetailsCompanion? bill;
    WarrantyDetailsCompanion? warranty;
    InsuranceDetailsCompanion? insurance;
    SubscriptionDetailsCompanion? subscription;
    PurchaseDetailsCompanion? purchase;
    GroceryDetailsCompanion? grocery;
    DocumentDetailsCompanion? document;

    final parsedAmount = double.tryParse(_amountController.text.trim());

    switch (_selectedSubcategory) {
      case ItemSubcategory.bill:
        bill = BillDetailsCompanion(
          itemId: drift.Value(itemId),
          providerName: drift.Value(
              _providerOrSellerController.text.trim().isEmpty
                  ? _titleController.text.trim()
                  : _providerOrSellerController.text.trim()),
          accountNumber: drift.Value(_docNumberController.text.trim().isEmpty
              ? null
              : _docNumberController.text.trim()),
          amount: drift.Value(parsedAmount),
          paymentStatus: const drift.Value('pending'),
        );
        break;
      case ItemSubcategory.warranty:
        warranty = WarrantyDetailsCompanion(
          itemId: drift.Value(itemId),
          productName: drift.Value(_titleController.text.trim()),
          seller: drift.Value(_providerOrSellerController.text.trim().isEmpty
              ? null
              : _providerOrSellerController.text.trim()),
          purchaseAmount: drift.Value(parsedAmount),
        );
        break;
      case ItemSubcategory.insurance:
        insurance = InsuranceDetailsCompanion(
          itemId: drift.Value(itemId),
          provider: drift.Value(_providerOrSellerController.text.trim().isEmpty
              ? AppStrings.defaultInsuranceProvider.trSafe()
              : _providerOrSellerController.text.trim()),
          policyNumber: drift.Value(_docNumberController.text.trim().isEmpty
              ? null
              : _docNumberController.text.trim()),
          vehicleNumber: drift.Value(
              _vehicleNumberController.text.trim().isEmpty
                  ? null
                  : _vehicleNumberController.text.trim()),
          premiumAmount: drift.Value(parsedAmount),
        );
        break;
      case ItemSubcategory.subscription:
        subscription = SubscriptionDetailsCompanion(
          itemId: drift.Value(itemId),
          serviceName: drift.Value(_titleController.text.trim()),
          billingCycle: drift.Value(_billingCycle),
          amount: drift.Value(parsedAmount),
        );
        break;
      case ItemSubcategory.purchase:
        purchase = PurchaseDetailsCompanion(
          itemId: drift.Value(itemId),
          productName: drift.Value(_titleController.text.trim()),
          seller: drift.Value(_providerOrSellerController.text.trim().isEmpty
              ? null
              : _providerOrSellerController.text.trim()),
          purchaseAmount: drift.Value(parsedAmount),
        );
        break;
      case ItemSubcategory.grocery:
        grocery = GroceryDetailsCompanion(
          itemId: drift.Value(itemId),
          productName: drift.Value(_titleController.text.trim()),
          batchNumber: drift.Value(_docNumberController.text.trim().isEmpty
              ? null
              : _docNumberController.text.trim()),
          storageLocation: drift.Value(_selectedStorage.code),
          quantityRemaining: drift.Value(
              double.tryParse(_quantityController.text.trim()) ?? 1.0),
          quantityUnit: drift.Value(_quantityUnit),
        );
        break;
      case ItemSubcategory.document:
        final docNum = _docNumberController.text.trim().isNotEmpty
            ? _docNumberController.text.trim()
            : (_vehicleNumberController.text.trim().isNotEmpty
                ? _vehicleNumberController.text.trim()
                : null);
        document = DocumentDetailsCompanion(
          itemId: drift.Value(itemId),
          documentNumber: drift.Value(docNum),
          issuingAuthority: drift.Value(
              _providerOrSellerController.text.trim().isEmpty
                  ? null
                  : _providerOrSellerController.text.trim()),
          documentType: drift.Value(_selectedSubcategory.displayName),
        );
        break;
    }

    // Save attached files
    final docCompanions = <ItemDocumentsCompanion>[];
    for (final file in _attachedFiles) {
      try {
        final stored = await fileStorage.saveFile(sourceFile: file);
        docCompanions.add(ItemDocumentsCompanion.insert(
          id: uuid.v4(),
          itemId: drift.Value(itemId),
          fileName: stored.fileName,
          relativePath: stored.relativePath,
          mimeType: stored.fileName.toLowerCase().endsWith('.pdf')
              ? 'application/pdf'
              : 'image/jpeg',
          fileSize: stored.fileSize,
          checksumSha256: stored.checksum,
          source: 'user_attachment',
          createdAt: nowIso,
        ));
      } catch (_) {}
    }

    if (widget.existingItem != null) {
      await cubit.updateItem(
        item: baseItem,
        bill: bill,
        warranty: warranty,
        insurance: insurance,
        subscription: subscription,
        purchase: purchase,
        grocery: grocery,
        document: document,
        newDocuments: docCompanions,
        reminderOffsets: offsetsToSave,
      );
    } else {
      await cubit.addItem(
        item: baseItem,
        bill: bill,
        warranty: warranty,
        insurance: insurance,
        subscription: subscription,
        purchase: purchase,
        grocery: grocery,
        document: document,
        documents: docCompanions,
        reminderOffsets: offsetsToSave,
      );
    }

    setState(() => _isSaving = false);
    if (mounted) {
      showToast(
        context,
        widget.existingItem != null
            ? AppStrings.itemUpdatedToast.trSafe()
            : AppStrings.itemSavedToast.trSafe(),
        icon: Icons.check_circle_rounded,
        type: ToastType.success,
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingItem != null;

    return AppScaffold(
      category: _selectedSubcategory.category,
      appBar: KeepRemindAppBar(
        title: _appBarTitle,
        subtitle: _appBarSubtitle,
        showBack: true,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // 1. Focused Category & Selected Type Badge (No unrelated clutter!)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: _categoryThemeColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: _categoryThemeColor.withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _categoryThemeColor.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(_categoryIcon,
                          color: _categoryThemeColor, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _categoryForSubcategory.localizedName.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: _categoryThemeColor,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _selectedSubcategory.localizedName,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isEditing)
                      PopupMenuButton<ItemSubcategory>(
                        tooltip: AppStrings.changeType.trSafe(),
                        icon: Icon(Icons.swap_horiz_rounded,
                            color: _categoryThemeColor),
                        onSelected: _onSubcategoryChanged,
                        itemBuilder: (context) {
                          return ItemSubcategory.values.map((sub) {
                            return PopupMenuItem(
                              value: sub,
                              child: Row(
                                children: [
                                  if (sub == _selectedSubcategory)
                                    const Icon(Icons.check_rounded,
                                        size: 16, color: AppColors.primary)
                                  else
                                    const SizedBox(width: 16),
                                  const SizedBox(width: 8),
                                  Flexible(child: Text(sub.localizedName)),
                                ],
                              ),
                            );
                          }).toList();
                        },
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 2. Scan / Attach Document Banner (Tailored to selected type!)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _categoryThemeColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: _categoryThemeColor.withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _categoryThemeColor,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.document_scanner_rounded,
                          color: Colors.white, size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_scanBannerTitle, style: AppText.h3),
                          const SizedBox(height: 2),
                          Text(_scanBannerSubtitle, style: AppText.bodySmall),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: _isExtractingText ? null : _pickAttachment,
                      icon: const Icon(Icons.camera_alt_rounded,
                          size: 16, color: Colors.white),
                      label: _isExtractingText
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : Text(
                              AppStrings.scan.trSafe(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _categoryThemeColor,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        minimumSize: Size.zero,
                      ),
                    ),
                  ],
                ),
              ),

              if (_isExtractingText) ...[
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          AppStrings.readingAutoFilling.trSafe(),
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (_attachedFiles.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: _attachedFiles.map((f) {
                    return Chip(
                      avatar: const Icon(Icons.attachment_rounded, size: 16),
                      label: Text(f.uri.pathSegments.last,
                          style: const TextStyle(fontSize: 12)),
                      onDeleted: () {
                        setState(() {
                          _attachedFiles.remove(f);
                        });
                      },
                    );
                  }).toList(),
                ),
              ],

              const SizedBox(height: 24),

              // 3. Name / Title
              Text(_titleFieldLabel, style: AppText.label),
              const SizedBox(height: 6),
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  hintText: _titleFieldHint,
                ),
                validator: (val) => val == null || val.trim().isEmpty
                    ? AppStrings.pleaseEnterName.trSafe()
                    : null,
              ),

              const SizedBox(height: 20),

              if (_selectedSubcategory == ItemSubcategory.document) ...[
                Material(
                  color: context.surfaceRaisedColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: context.cardBorderColor),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SwitchListTile(
                    key: const Key('no_expiry_switch'),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                    title: Text(
                      AppStrings.noExpiryToggleTitle.trSafe(),
                      style: AppText.label,
                    ),
                    subtitle: Text(
                      AppStrings.noExpiryToggleDesc.trSafe(),
                      style: AppText.bodySmall,
                    ),
                    activeTrackColor: _categoryThemeColor,
                    value: _noExpiryDate,
                    onChanged: (val) {
                      setState(() {
                        _noExpiryDate = val;
                        if (val) {
                          _selectedTargetDate = null;
                        }
                      });
                    },
                  ),
                ),
                const SizedBox(height: 14),
              ],

              if (_selectedSubcategory == ItemSubcategory.document &&
                  _noExpiryDate) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.safeGreen.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.safeGreen.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.verified_outlined,
                        color: AppColors.safeGreen,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          AppStrings.lifetimeRecordHint.trSafe(),
                          style: AppText.bodySmall.copyWith(
                            color: AppColors.safeGreen,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ] else ...[
                // 4. Target Date (Due Date or Expiry Date)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        _targetDateFieldLabel,
                        style: AppText.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (_isDateOptional && _selectedTargetDate != null)
                      TextButton(
                        onPressed: () =>
                            setState(() => _selectedTargetDate = null),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                        ),
                        child: Text(
                          AppStrings.clear.trSafe(),
                          style: TextStyle(
                              fontSize: 12, color: AppColors.textMuted),
                        ),
                      )
                    else if (_selectedTargetDate != null) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          AppDateUtils.getRelativeTimeLabel(_selectedTargetDate),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: _categoryThemeColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 13),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 15),
                    decoration: BoxDecoration(
                      color: context.surfaceRaisedColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: context.cardBorderColor),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_month_rounded,
                            color: _categoryThemeColor),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _selectedTargetDate != null
                                ? AppDateUtils.formatDisplay(
                                    _selectedTargetDate)
                                : (_isDateOptional
                                    ? AppStrings.selectDateOptional.trSafe()
                                    : AppStrings.selectDateFromCalendar
                                        .trSafe()),
                            style: AppText.bodyLarge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_drop_down_rounded),
                      ],
                    ),
                  ),
                ),

                // Quick preset chips tailored to this subcategory
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _quickDatePresets.map((preset) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ActionChip(
                          label: Text(preset['label'] as String),
                          onPressed: () =>
                              _applyQuickDatePreset(preset['days'] as int),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 20),
              ],

              // 5. Category-Specific Fields (Only relevant fields!)
              // Start / Purchase / Issue Date (NOT for grocery or subscription)
              if (_selectedSubcategory != ItemSubcategory.grocery &&
                  _selectedSubcategory != ItemSubcategory.subscription) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        _selectedSubcategory == ItemSubcategory.document
                            ? AppStrings.issueRegDate.trSafe()
                            : _selectedSubcategory == ItemSubcategory.warranty ||
                                    _selectedSubcategory ==
                                        ItemSubcategory.purchase
                                ? AppStrings.purchaseDate.trSafe()
                                : AppStrings.billDate.trSafe(),
                        style: AppText.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (_selectedStartDate != null)
                      TextButton(
                        onPressed: () =>
                            setState(() => _selectedStartDate = null),
                        style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero),
                        child: Text(AppStrings.clear.trSafe(),
                            style: TextStyle(
                                fontSize: 12, color: AppColors.textMuted)),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: _pickStartDate,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: context.surfaceRaisedColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: context.cardBorderColor),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.event_available_rounded,
                            color: _categoryThemeColor, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _selectedStartDate != null
                                ? AppDateUtils.formatDisplay(_selectedStartDate)
                                : AppStrings.selectDateOptional.trSafe(),
                            style: _selectedStartDate != null
                                ? AppText.bodyLarge
                                : AppText.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_drop_down_rounded),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Identifier / Document / Policy Number (NOT for grocery or subscription)
              if (_selectedSubcategory != ItemSubcategory.grocery &&
                  _selectedSubcategory != ItemSubcategory.subscription) ...[
                Text(
                  _selectedSubcategory == ItemSubcategory.document
                      ? AppStrings.docRegNumber.trSafe()
                      : _selectedSubcategory == ItemSubcategory.insurance
                          ? AppStrings.policyNumber.trSafe()
                          : _selectedSubcategory == ItemSubcategory.bill
                              ? AppStrings.accountServiceNumber.trSafe()
                              : AppStrings.invoiceSerialNumber.trSafe(),
                  style: AppText.label,
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _docNumberController,
                  decoration: InputDecoration(
                    hintText: _selectedSubcategory == ItemSubcategory.document
                        ? AppStrings.hintDocNumberDocument.trSafe()
                        : _selectedSubcategory == ItemSubcategory.insurance
                            ? AppStrings.hintDocNumberInsurance.trSafe()
                            : _selectedSubcategory == ItemSubcategory.bill
                                ? AppStrings.hintDocNumberBill.trSafe()
                                : AppStrings.hintDocNumberInvoice.trSafe(),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Provider / Seller / Authority (NOT for grocery)
              if (_selectedSubcategory != ItemSubcategory.grocery) ...[
                Text(
                  _selectedSubcategory == ItemSubcategory.document
                      ? AppStrings.issuingAuthority.trSafe()
                      : _selectedSubcategory == ItemSubcategory.insurance
                          ? AppStrings.insuranceProviderLabel.trSafe()
                          : _selectedSubcategory == ItemSubcategory.bill
                              ? AppStrings.billerProvider.trSafe()
                              : _selectedSubcategory ==
                                      ItemSubcategory.subscription
                                  ? AppStrings.platformCompany.trSafe()
                                  : AppStrings.sellerStoreBrand.trSafe(),
                  style: AppText.label,
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _providerOrSellerController,
                  decoration: InputDecoration(
                    hintText: _selectedSubcategory == ItemSubcategory.document
                        ? AppStrings.hintProviderDocument.trSafe()
                        : _selectedSubcategory == ItemSubcategory.insurance
                            ? AppStrings.hintProviderInsurance.trSafe()
                            : _selectedSubcategory == ItemSubcategory.bill
                                ? AppStrings.hintProviderBill.trSafe()
                                : _selectedSubcategory ==
                                        ItemSubcategory.subscription
                                    ? AppStrings.hintProviderSubscription.trSafe()
                                    : AppStrings.hintProviderPurchase.trSafe(),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Vehicle Registration Number (ONLY for Insurance & Vehicle Documents)
              if (_shouldShowVehicleField) ...[
                Text(AppStrings.vehicleRegNumber.trSafe(), style: AppText.label),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _vehicleNumberController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    hintText: AppStrings.hintVehicleRegOptional.trSafe(),
                  ),
                  onChanged: (val) {
                    if (_selectedSubcategory == ItemSubcategory.document &&
                        _docNumberController.text.trim().isEmpty) {
                      _docNumberController.text = val;
                    }
                  },
                ),
                const SizedBox(height: 16),
              ],

              // Amount (₹) (For Bills, Warranties, Subscriptions, Insurance, Purchases)
              if (_selectedSubcategory == ItemSubcategory.bill ||
                  _selectedSubcategory == ItemSubcategory.insurance ||
                  _selectedSubcategory == ItemSubcategory.subscription ||
                  _selectedSubcategory == ItemSubcategory.warranty ||
                  _selectedSubcategory == ItemSubcategory.purchase) ...[
                Text(
                  _selectedSubcategory == ItemSubcategory.insurance
                      ? AppStrings.premiumAmountLabel.trSafe()
                      : _selectedSubcategory == ItemSubcategory.bill
                          ? AppStrings.billAmountLabel.trSafe()
                          : _selectedSubcategory == ItemSubcategory.subscription
                              ? AppStrings.recurringAmountLabel.trSafe()
                              : AppStrings.amountPriceLabel.trSafe(),
                  style: AppText.label,
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    hintText: AppStrings.hintAmountOptional.trSafe(),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Billing Cycle selector for Subscriptions
              if (_selectedSubcategory == ItemSubcategory.subscription) ...[
                Text(AppStrings.billingCycleLabel.trSafe(),
                    style: AppText.label),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ('monthly', AppStrings.billingCycleMonthly.trSafe()),
                    ('yearly', AppStrings.billingCycleYearly.trSafe()),
                    ('quarterly', AppStrings.billingCycleQuarterly.trSafe()),
                    ('weekly', AppStrings.billingCycleWeekly.trSafe()),
                  ].map((entry) {
                    final isSelected = _billingCycle == entry.$1;
                    return ChoiceChip(
                      label: Text(entry.$2),
                      selected: isSelected,
                      selectedColor:
                          _categoryThemeColor.withValues(alpha: 0.16),
                      onSelected: (_) =>
                          setState(() => _billingCycle = entry.$1),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
              ],

              // Grocery-Specific: Quantity & Storage Location
              if (_selectedSubcategory == ItemSubcategory.grocery) ...[
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(AppStrings.quantity.trSafe(),
                              style: AppText.label),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _quantityController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(hintText: '1'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(AppStrings.storageLocation.trSafe(),
                              style: AppText.label),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<StorageLocation>(
                            isExpanded: true,
                            initialValue: _selectedStorage,
                            decoration: const InputDecoration(
                                contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 12)),
                            items: StorageLocation.values.map((loc) {
                              return DropdownMenuItem(
                                value: loc,
                                child: Text(
                                  loc.localizedLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedStorage = val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],

              // 6. Automatic Reminder Preferences (only when a target/expiry date is used)
              if (_selectedTargetDate != null || !_isDateOptional) ...[
                Text(AppStrings.autoReminderAlerts.trSafe(),
                    style: AppText.label),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: _availableReminderOffsets.map((days) {
                    final isChecked = _reminderOffsets.contains(days);
                    final label = days == 0
                        ? (_selectedSubcategory == ItemSubcategory.bill
                            ? AppStrings.onDueDate.trSafe()
                            : AppStrings.onExpiryDay.trSafe())
                        : AppStrings.daysBefore.trSafe({'days': '$days'});
                    return FilterChip(
                      label: Text(label),
                      selected: isChecked,
                      selectedColor:
                          _categoryThemeColor.withValues(alpha: 0.15),
                      labelStyle: TextStyle(
                        color: isChecked
                            ? _categoryThemeColor
                            : AppColors.textPrimary,
                        fontWeight:
                            isChecked ? FontWeight.w700 : FontWeight.w500,
                      ),
                      onSelected: (val) {
                        setState(() {
                          if (val) {
                            _reminderOffsets.add(days);
                          } else {
                            _reminderOffsets.remove(days);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ],

              const SizedBox(height: 32),

              // 7. Save Action
              ElevatedButton.icon(
                onPressed: _isSaving ? null : _save,
                icon: _isSaving
                    ? const SizedBox.shrink()
                    : const Icon(Icons.check_circle_rounded,
                        color: Colors.white),
                label: _isSaving
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2.5),
                      )
                    : Text(
                        isEditing
                            ? AppStrings.saveChanges.trSafe()
                            : AppStrings.saveAndSetReminder.trSafe(),
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white),
                      ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.safeGreen,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
