import 'package:easy_localization/easy_localization.dart';

/// Central registry of all user-facing string keys for KeepRemind.
/// Keys match the English source strings in `assets/translations/en.json`
/// and are translated at runtime via `easy_localization` (`.tr()`).
class AppStrings {
  AppStrings._();

  // App Identity & Navigation
  static const String appName = 'KeepRemind';
  static const String appTagline = 'Never miss an expiry or bill';
  static const String navHome = 'Home';
  static const String navVault = 'Vault';
  static const String navSettings = 'Settings';
  static const String back = 'Back';
  static const String search = 'Search';
  static const String cancel = 'Cancel';
  static const String close = 'Close';
  static const String delete = 'Delete';
  static const String edit = 'Edit';
  static const String remove = 'Remove';
  static const String add = 'Add';
  static const String share = 'Share';
  static const String confirm = 'Confirm';
  static const String clear = 'Clear';
  static const String options = 'Options';
  static const String saveChanges = 'Save Changes';

  // Language Selection
  static const String language = 'Language';
  static const String selectLanguage = 'Select Language';
  static const String chooseAppLanguage = 'Choose your preferred app language';
  static const String languageUpdated = 'Language updated';
  static const String confirmLanguage = 'Confirm Language';

  // Home Screen & Tabs
  static const String lifePocket = 'LifePocket';
  static const String freshCheck = 'FreshCheck';
  static const String docAlert = 'DocAlert';
  static const String medicineCare = 'MedicineCare';
  static const String lifePocketHeaderSub = 'YOUR PERSONAL ORGANIZER';
  static const String freshCheckHeaderSub = 'FOOD EXPIRIES & PANTRY ORGANIZER';
  static const String docAlertHeaderSub =
      'IDENTITY, VEHICLE & OFFICIAL DOCUMENTS';
  static const String medicineCareHeaderSub =
      'MEDICINE SCHEDULES & FAMILY REMINDERS';

  // Status Counters
  static const String taken = 'Taken';
  static const String pending = 'Pending';
  static const String unconfirmed = 'Unconfirmed';
  static const String skipped = 'Skipped';
  static const String snoozed = 'Snoozed';
  static const String dueToday = 'Due Today';
  static const String dueSoon = 'Due Soon';
  static const String active = 'Active';
  static const String upcoming = 'Upcoming';

  // Home Feature Cards
  static const String billsAndReceipts = 'Bills & Receipts';
  static const String purchaseRecords = 'Purchase records';
  static const String warranties = 'Warranties';
  static const String productProtection = 'Product protection';
  static const String subscriptions = 'Subscriptions';
  static const String recurringPayments = 'Recurring payments';
  static const String payments = 'Payments';
  static const String upcomingDues = 'Upcoming dues';

  static const String dairyAndFridge = 'Dairy & Fridge';
  static const String milkAndPerishables = 'Milk & perishables';
  static const String pantryAndStaples = 'Pantry & Staples';
  static const String grainsAndSnacks = 'Grains & snacks';
  static const String fruitsAndVeggies = 'Fruits & Veggies';
  static const String freshFarmProduce = 'Fresh farm produce';
  static const String medicinesAndCare = 'Medicines & Care';
  static const String tabletsAndSyrups = 'Tablets & syrups';

  static const String drivingLicence = 'Driving Licence';
  static const String dlSmartCardInfo = 'DL smart card & info';
  static const String vehicleRcAndPuc = 'Vehicle RC & PUC';
  static const String registrationAndEmission = 'Registration & emission';
  static const String passportAndVisa = 'Passport & Visa';
  static const String travelAndOfficialIds = 'Travel & official IDs';
  static const String identityAndCards = 'Identity & Cards';
  static const String aadhaarPanCertificates = 'Aadhaar, PAN & certificates';

  static const String todaysDoses = "Today's Doses";
  static const String nextAndPendingPills = 'Next & pending pills';
  static const String addMedicine = 'Add Medicine';
  static const String prescriptionAndTimings = 'Prescription & timings';
  static const String doseHistory = 'Dose History';
  static const String adherenceLogs = 'Adherence logs';
  static const String familyCare = 'Family Care';
  static const String caregiverAlerts = 'Caregiver alerts';

  // Home FABs & Sections
  static const String addBillWarranty = 'Add Bill / Warranty';
  static const String addFoodGrocery = 'Add Food / Grocery';
  static const String addDocument = 'Add Document';
  static const String actionRequiredCount = 'Action Required ({count})';
  static const String categoryItemsCount = '{category} Items ({count})';
  static const String countActive = '{count} active';
  static const String markPaid = 'Mark Paid';
  static const String usedUp = 'Used Up';
  static const String addFirstItem = 'Add First Item';

  // Empty States on Home
  static const String noLifePocketTitle = 'No LifePocket items yet';
  static const String noLifePocketDesc =
      'Tap "Bills & Receipts" or "Warranties" above to track your first bill, appliance warranty, or subscription.';
  static const String noFreshCheckTitle = 'No food items yet';
  static const String noFreshCheckDesc =
      'Tap "Dairy & Fridge" or "Pantry & Staples" above to track milk, fresh veggies, or medicine expiries.';
  static const String noDocAlertTitle = 'No documents saved yet';
  static const String noDocAlertDesc =
      'Tap "Driving Licence" or "Vehicle RC" above to store your document and never miss a renewal deadline.';
  static const String noMedicinesTitle = 'No medicines scheduled';
  static const String noMedicinesDesc =
      'Tap "Add Medicine" above or the button below to set up your prescription schedule and daily reminders.';

  // Home Medicine Section
  static const String upcomingDose = 'UPCOMING DOSE';
  static const String markTaken = 'Mark Taken';
  static const String snooze15m = 'Snooze 15m';
  static const String todaysScheduleCount = "Today's Schedule ({count})";
  static const String viewAll = 'View All';
  static const String takeDose = 'Take Dose';
  static const String skipDose = 'Skip Dose';
  static const String takenTick = '✓ Taken';
  static const String snoozedClock = '⏰ Snoozed';
  static const String skippedCross = '✕ Skipped';

  // Enums: ItemCategory
  static const String catLifePocketDesc = 'Bills, Warranties & Subscriptions';
  static const String catFreshCheckDesc = 'Groceries & Expiries';
  static const String catDocAlertDesc = 'Personal & Vehicle Documents';
  static const String catMedicineCareDesc =
      'Daily Doses, Schedules & Caregiver Alerts';

  // Enums: ItemSubcategory
  static const String subBill = 'Bill';
  static const String subBillDesc = 'Electricity, Gas, WiFi';
  static const String subWarranty = 'Warranty';
  static const String subWarrantyDesc = 'Gadgets & Home Appliances';
  static const String subInsurance = 'Insurance';
  static const String subInsuranceDesc = 'Health, Life & Motor';
  static const String subSubscription = 'Subscription';
  static const String subSubscriptionDesc = 'Streaming & Software';
  static const String subPurchase = 'Purchase / Invoice';
  static const String subPurchaseDesc = 'Receipts & Proof of Buy';
  static const String subGrocery = 'Grocery / Food';
  static const String subGroceryDesc = 'Milk, Bread, Veggies & Medicines';
  static const String subDocument = 'Official Document';
  static const String subDocumentDesc = 'Licence, Passport, RC & PUC';

  // Enums: ItemStatus
  static const String statusActive = 'Safe / Active';
  static const String statusUpcoming = 'Due Soon';
  static const String statusDueToday = 'Due Today!';
  static const String statusExpired = 'Expired / Overdue';
  static const String statusCompleted = 'Paid / Completed';
  static const String statusConsumed = 'Consumed';
  static const String statusDiscarded = 'Discarded';
  static const String statusArchived = 'Archived';

  // Enums: StorageLocation
  static const String storageFridge = 'Fridge ❄️';
  static const String storageFreezer = 'Freezer 🧊';
  static const String storagePantry = 'Pantry / Shelf 🥫';
  static const String storageMedicineBox = 'Medicine Box 💊';
  static const String storageCabinet = 'Kitchen Cabinet 🍽️';
  static const String storageOther = 'Other Place 📦';

  // Enums: MedicineType & MealInstruction & ReminderMode
  static const String medTablet = 'Tablet';
  static const String medCapsule = 'Capsule';
  static const String medSyrup = 'Syrup';
  static const String medDrops = 'Drops';
  static const String medInjection = 'Injection';
  static const String medOintment = 'Ointment / Gel';
  static const String medInhaler = 'Inhaler';
  static const String medOther = 'Other';

  static const String mealBeforeFood = 'Before Food';
  static const String mealAfterFood = 'After Food';
  static const String mealWithFood = 'With Food';
  static const String mealEmptyStomach = 'Empty Stomach';
  static const String mealAnytime = 'Anytime';

  static const String modeNotification = 'Notification';
  static const String modeAlarm = 'Alarm Mode';

  // Relative Time Labels (DateUtils)
  static const String noDate = 'No date';
  static const String noDueDate = 'No due date';
  static const String relDueToday = 'Due today!';
  static const String relTomorrow = 'Tomorrow';
  static const String relInDays = 'In {count} days';
  static const String relInMonths = 'In {count} months';
  static const String relExpiredYesterday = 'Expired yesterday';
  static const String relExpiredDaysAgo = 'Expired {count} days ago';

  // Settings Page
  static const String settingsTitle = 'Settings';
  static const String settingsSubtitle = 'Preferences & Storage';
  static const String everythingSafe = 'Everything is Safe!';
  static const String noBillsExpiring = 'No bills or products expiring soon.';
  static const String itemsNeedAttention = '{count} Items Need Attention';
  static const String dueTodayOrNext7Days =
      'Due today or upcoming in the next 7 days.';
  static const String deviceStorage = 'Device Storage';
  static const String itemsTracked = 'Items Tracked';
  static const String countRecords = '{count} records';
  static const String documentsStored = 'Documents Stored';
  static const String countFiles = '{count} files';
  static const String storageUsed = 'Storage Used';
  static const String cleanDeletedCache = 'Clean Deleted Storage Cache';
  static const String cleanedStorageToast =
      'Cleaned up {kb} KB of orphaned storage!';
  static const String storageOptimizedToast = 'Storage is already optimized!';
  static const String preferences = 'Preferences';
  static const String expiryDueReminders = 'Expiry & Due Reminders';
  static const String receiveAlertsDesc =
      'Receive alerts before bills or documents expire';
  static const String dailyAlertTime = 'Daily Alert Time';
  static const String notificationsArriveAt = 'Notifications arrive at {time}';
  static const String sendTestAlert = 'Send Test Alert';
  static const String testAlertDesc =
      'Fire an instant notification to test heads-up banner & sound';
  static const String testAlertSentToast =
      'Test notification sent! Check your notification bar.';
  static const String testAlarmMode = 'Test Alarm Mode (3s Delay)';
  static const String testAlarmDesc =
      'Triggers native full-screen alarm & continuous ring';
  static const String testAlarmScheduledToast =
      'Alarm scheduled for 3s from now! Lock phone or wait.';
  static const String clearAllAlarmsTitle = 'Stop & Clear Background Alarms';
  static const String clearAllAlarmsDesc =
      'Cancel any lingering background alarms and resync active schedules';
  static const String allBackgroundAlarmsClearedToast =
      'All background alarms cleared & active reminders resynced.';
  static const String appearanceTheme = 'Appearance / Theme';
  static const String themeSystem = 'System';
  static const String themeLight = 'Light';
  static const String themeDark = 'Dark';
  static const String securityAndBackups = 'Security & Backups';
  static const String backupRestoreKmb = 'Backup & Restore (.kmb)';
  static const String lastBackupDate = 'Last backup: {date}';
  static const String noBackupYet = 'No backup created yet';

  // Vault Page
  static const String documentVault = 'Document Vault';
  static const String secureLocalStorage = 'Secure local storage';
  static const String addFileToVault = 'Add File to Vault';
  static const String takeAPhoto = 'Take a Photo';
  static const String captureWithCamera = 'Capture document with camera';
  static const String chooseFromGallery = 'Choose Photo from Gallery';
  static const String pickFromDevice = 'Pick existing image from device';
  static const String selectPdfDoc = 'Select PDF Document';
  static const String uploadPdfDoc = 'Upload PDF document';
  static const String docRemovedVault = 'Document removed from vault';
  static const String fileNotFoundStorage = 'File not found on local storage';
  static const String failedOpenFile = 'Failed to open file: {error}';
  static const String searchFilesVault = 'Search files in vault...';
  static const String countStoredDocs = '{count} stored documents';
  static const String encryptedOnDevice = 'Encrypted On-Device';
  static const String vaultEmpty = 'Vault is empty';
  static const String vaultEmptyDesc =
      'Store insurance policies, receipts, IDs and bills securely on your device.';
  static const String uploadFirstDoc = 'Upload First Document';
  static const String kbStoredLocally = '{kb} KB • Stored Locally';
  static const String viewDocument = 'View Document';

  // Document Preview Dialog
  static const String pdfDocument = 'PDF Document';
  static const String imageLabel = 'Image';
  static const String pdfDocReady = 'PDF Document Ready';
  static const String pdfDocSavedDesc =
      'Saved securely in local storage.\nOpen in external viewer or share with other apps.';
  static const String openShareDoc = 'Open / Share Document';
  static const String unableLoadPreview = 'Unable to load image preview';
  static const String shareSheetError = 'Could not open share sheet: {error}';

  // Search Page
  static const String searchSubtitle =
      'Find bills, warranties, groceries & docs';
  static const String searchHint =
      'Search by item name, provider, or DL/doc number...';
  static const String allItems = 'All Items';
  static const String dueSoonUrgent = 'Due Soon / Urgent';
  static const String filteredItemsCount = '{count} filtered items';
  static const String filteredItemSingle = '{count} filtered item';
  static const String allTrackedItemsCount = 'All Tracked Items ({count})';
  static const String resultsForQuery = '{count} results for "{query}"';
  static const String resultSingleForQuery = '{count} result for "{query}"';
  static const String noMatchesFound = 'No matches found';
  static const String noMatchesDesc =
      'We couldn\'t find anything matching "{query}". Try adjusting your search query or filters.';
  static const String clearSearch = 'Clear Search';
  static const String noItemsFilter = 'No items in this filter';
  static const String noItemsFilterDesc =
      'No tracked records match the current filter selection.';
  static const String resetFilters = 'Reset Filters';

  // Categories & Category Pages
  static const String categories = 'Categories';
  static const String categoriesSubtitle = 'All items organized by type';
  static const String chooseCategory = 'Choose a Category';
  static const String categoriesDesc =
      'Organized neatly so you can find anything instantly.';
  static const String lifePocketCardDesc =
      'Bills, warranties, gadgets & recurring subscriptions';
  static const String freshCheckCardDesc =
      'Milk, vegetables, food expiry batches & pantry storage';
  static const String docAlertCardDesc =
      'Driving licence, vehicle insurance, PUC & passport';
  static const String countItemsLabel = '{count} items';

  static const String lifePocketSub = 'Bills, warranties & subscriptions';
  static const String allCount = 'All ({count})';
  static const String bills = 'Bills';
  static const String insurance = 'Insurance';
  static const String countNeedAttention = '{count} need attention';
  static const String noLifePocketItems = 'No items in LifePocket';
  static const String noLifePocketItemsDesc =
      'Never miss an electricity bill, wifi payment, or appliance warranty expiry again.';

  static const String freshCheckSub = 'Pantry, fridge & food expiry';
  static const String addGroceryFood = 'Add Grocery / Food';
  static const String allPlacesCount = 'All Places ({count})';
  static const String countGroceryItems = '{count} grocery items';
  static const String countExpiringToday = '{count} expiring today';
  static const String noGroceriesTitle = 'No groceries or products added';
  static const String noGroceriesDesc =
      'Track milk, vegetables, medicines & food batches before they expire.';
  static const String addGroceryItem = 'Add Grocery Item';

  static const String docAlertSub = 'Licences, passports & vehicle documents';
  static const String licencesAndVehicle = 'Licences & Vehicle';
  static const String passportsAndIds = 'Passports & IDs';
  static const String countDocuments = '{count} documents';
  static const String countExpiringSoon = '{count} expiring soon';
  static const String noDocsYetTitle = 'No vehicle or identity documents yet';
  static const String noMatchingDocsTitle = 'No matching documents';
  static const String noDocsYetDesc =
      'Save your driving licence, car insurance, PUC, RC book, and passport to avoid sudden penalties.';
  static const String noMatchingDocsDesc =
      'Try selecting another document filter above.';
  static const String addDocumentNow = 'Add Document Now';
  static const String renew = 'Renew';

  // Backup & Restore Page
  static const String backupRestoreTitle = 'Backup & Restore';
  static const String backupRestoreSub = 'Encrypted export & recovery';
  static const String protectBackupTitle = 'Protect Your Backup';
  static const String protectBackupDesc =
      'Enter a password to encrypt your backup file. You will need this password if you ever restore your data on this or a new phone.';
  static const String enterSecretPassword = 'Enter secret password';
  static const String passwordMinChars =
      'Password must be at least 4 characters';
  static const String createKmbBackup = 'Create .kmb Backup';
  static const String unlockBackupTitle = 'Unlock Backup';
  static const String enterPasswordForFile =
      'Enter the password for {filename}:';
  static const String backupPasswordHint = 'Backup password';
  static const String inspectVerify = 'Inspect & Verify';
  static const String restoreConfirmTitle = 'Restore Confirmation';
  static const String restoreConfirmDesc =
      'A valid KeepRemind backup was verified! Restoring will sync all items, files, and reschedule your notifications.';
  static const String itemsToRestore = 'Items to restore';
  static const String documentsLabel = 'Documents';
  static const String createdOn = 'Created on';
  static const String confirmRestore = 'Confirm Restore';
  static const String backupCreatedToast =
      '✅ Backup created! You can now share or save it.';
  static const String restoreCompleteToast =
      '🎉 Restore complete! All records & documents recovered.';
  static const String localFirstPrivacy = 'Local-First Privacy';
  static const String localFirstPrivacyDesc =
      'KeepRemind keeps 100% of your documents and data on your phone. To avoid losing data if you change phones, create an encrypted backup regularly.';
  static const String creatingBackup = 'Creating encrypted .kmb backup...';
  static const String restoringFiles = 'Restoring records and files...';
  static const String inspectingBackup = 'Inspecting backup...';
  static const String createNewBackup = 'Create New Backup';
  static const String createNewBackupDesc =
      'Packs all items, receipts, and photos into a password-protected .kmb file. You can email it to yourself or save to Google Drive.';
  static const String createEncryptedBackup = 'Create Encrypted Backup';
  static const String shareLastBackup = 'Share / Save Last Backup File';
  static const String restoreFromBackup = 'Restore from Backup';
  static const String restoreFromBackupDesc =
      'Select a .kmb file from your device to recover all items and documents.';
  static const String selectKmbFile = 'Select .kmb File to Restore';
  static const String backupHistory = 'Backup History';
  static const String noBackupsRecorded =
      'No backups recorded yet on this device.';
  static const String encryptedBadge = 'Encrypted';

  // Add / Edit Tracked Item Page
  static const String editSubTitle = 'Edit {type}';
  static const String updateDetailsReminders = 'Update details & reminders';
  static const String addBillReceiptTitle = 'Add Bill / Receipt';
  static const String addWarrantyTitle = 'Add Warranty';
  static const String addSubscriptionTitle = 'Add Subscription';
  static const String addInsuranceTitle = 'Add Insurance Policy';
  static const String addPurchaseTitle = 'Add Purchase / Invoice';
  static const String addGroceryTitle = 'Add Food / Grocery';
  static const String addDocumentTitle = 'Add Official Document';

  static const String subBillPrompt = 'Scan bill or enter payment due date';
  static const String subWarrantyPrompt =
      'Scan receipt or enter warranty details';
  static const String subSubscriptionPrompt =
      'Track recurring payments & renewal date';
  static const String subInsurancePrompt =
      'Scan policy or enter coverage expiry';
  static const String subPurchasePrompt = 'Save purchase proof & return deadline';
  static const String subGroceryPrompt =
      'Track food expiry & storage location';
  static const String subDocumentPrompt =
      'Scan official ID or document validity';

  static const String bannerBillTitle = 'Have a bill or receipt?';
  static const String bannerWarrantyTitle = 'Have an invoice or warranty card?';
  static const String bannerSubscriptionTitle = 'Have a subscription invoice?';
  static const String bannerInsuranceTitle =
      'Have a policy document or card?';
  static const String bannerPurchaseTitle = 'Have a store receipt or invoice?';
  static const String bannerGroceryTitle = 'Have a grocery label or receipt?';
  static const String bannerDocumentTitle = 'Have your document or card?';

  static const String bannerBillSub =
      'Snap photo or upload PDF to auto-fill due date & amount';
  static const String bannerWarrantySub =
      'Snap photo or upload invoice to auto-fill warranty dates';
  static const String bannerSubscriptionSub =
      'Snap receipt to auto-fill service & renewal date';
  static const String bannerInsuranceSub =
      'Snap photo or upload PDF to auto-fill policy details';
  static const String bannerPurchaseSub =
      'Snap receipt to auto-fill store & purchase price';
  static const String bannerGrocerySub =
      'Snap package label to read product & expiry date';
  static const String bannerDocumentSub =
      'Snap DL, RC, or Passport to auto-fill ID numbers & dates';

  static const String labelBillName = 'Bill Name *';
  static const String labelProductItemName = 'Product / Item Name *';
  static const String labelServiceName = 'Service / Platform Name *';
  static const String labelPolicyName = 'Policy / Plan Name *';
  static const String labelProductStoreName = 'Product / Store Name *';
  static const String labelFoodItemName = 'Food / Item Name *';
  static const String labelDocumentName = 'Document Name *';

  static const String hintBillName = 'e.g. Electricity Bill, WiFi, Water';
  static const String hintWarrantyName =
      'e.g. MacBook Pro, Samsung TV, Refrigerator';
  static const String hintSubscriptionName =
      'e.g. Netflix, Spotify, Gym Membership';
  static const String hintInsuranceName =
      'e.g. Car Insurance, Family Health Plan';
  static const String hintPurchaseName = 'e.g. Nike Shoes, Wireless Earbuds';
  static const String hintGroceryName =
      'e.g. Fresh Milk, Brown Bread, Tomatoes';
  static const String hintDocumentName =
      'e.g. Driving Licence, Vehicle RC, Passport';

  static const String paymentDueDateReq = 'Payment Due Date *';
  static const String nextPaymentDateReq = 'Next Payment Date *';
  static const String expiryDateReq = 'Expiry Date *';
  static const String presetTomorrow = 'Tomorrow';
  static const String presetIn3Days = 'In 3 Days';
  static const String presetIn1Week = 'In 1 Week';
  static const String presetIn2Weeks = 'In 2 Weeks';
  static const String presetIn15Days = 'In 15 Days';
  static const String presetIn1Month = 'In 1 Month';
  static const String presetIn6Months = 'In 6 Months';
  static const String presetIn1Year = 'In 1 Year';
  static const String presetIn2Years = 'In 2 Years';
  static const String presetIn3Years = 'In 3 Years';
  static const String presetIn5Years = 'In 5 Years';

  static const String attachPhotoOrDoc = 'Attach Photo or Document';
  static const String captureDocBillItem =
      'Capture document, bill, or item with camera';
  static const String choosePhotoGalleryShort = 'Choose from Gallery';
  static const String selectPhotoGallery = 'Select photo from gallery';
  static const String uploadPdfDocument = 'Upload PDF Document';
  static const String selectPdfBillPolicy =
      'Select PDF bill, receipt, or policy';
  static const String readingDocToast =
      'Reading document & extracting details...';
  static const String noReadableTextToast =
      'Document attached. No readable text found — please enter details manually.';
  static const String autoFilledToast = '✨ Auto-filled: {fields}';
  static const String docAttachedReviewToast =
      'Document attached. Please review and fill details.';
  static const String selectExpiryOrDueToast =
      'Please select an expiry or due date';
  static const String itemUpdatedToast = 'Item updated successfully!';
  static const String itemSavedToast = 'Item saved successfully!';
  static const String changeType = 'Change Type';
  static const String scan = 'Scan';
  static const String readingAutoFilling =
      'Reading document and auto-filling form details...';
  static const String pleaseEnterName = 'Please enter a name';
  static const String selectDateFromCalendar = 'Select date from calendar';
  static const String issueRegDate = 'Issue / Registration Date';
  static const String purchaseDate = 'Purchase Date';
  static const String billDate = 'Bill Date';
  static const String selectDateOptional = 'Select date (optional)';
  static const String docRegNumber = 'Document / Registration Number';
  static const String policyNumber = 'Policy Number';
  static const String accountServiceNumber =
      'Account / Service / Consumer Number';
  static const String invoiceSerialNumber = 'Invoice / Serial Number';
  static const String issuingAuthority = 'Issuing Authority / Issuer';
  static const String insuranceProviderLabel = 'Insurance Provider / Company';
  static const String billerProvider = 'Biller / Service Provider';
  static const String platformCompany = 'Platform / Company';
  static const String sellerStoreBrand = 'Seller / Store / Brand';
  static const String vehicleRegNumber = 'Vehicle Registration Number';
  static const String premiumAmountLabel = 'Premium Amount (₹)';
  static const String billAmountLabel = 'Bill Amount (₹)';
  static const String recurringAmountLabel = 'Recurring Amount (₹)';
  static const String amountPriceLabel = 'Amount / Price (₹)';
  static const String quantity = 'Quantity';
  static const String storageLocation = 'Storage Location';
  static const String autoReminderAlerts = 'Automatic Reminder Alerts';
  static const String onDueDate = 'On due date';
  static const String onExpiryDay = 'On expiry day';
  static const String daysBefore = '{days} days before';
  static const String saveAndSetReminder = 'Save & Set Reminder';

  // Item Detail & Renewal Pages
  static const String docNotFoundDevice =
      'Document file not found on device storage';
  static const String errorOpeningFile = 'Error opening file: {error}';
  static const String deleteThisItem = 'Delete this item?';
  static const String deleteItemWarning =
      'This will remove this item and cancel all upcoming reminder alerts. Associated documents will be kept in your vault.';
  static const String itemDeletedToast = 'Item deleted';
  static const String typeDetailsSub = '{type} Details';
  static const String editDetails = 'Edit Details';
  static const String dueDateLabel = 'Due Date';
  static const String expiryDateLabel = 'Expiry Date';
  static const String noDateSet = 'No date set';
  static const String detailsLabel = 'Details';
  static const String providerLabel = 'Provider';
  static const String accountNoLabel = 'Account No';
  static const String amountDueLabel = 'Amount Due';
  static const String paymentStatusLabel = 'Payment Status';
  static const String insuranceCompanyLabel = 'Insurance Company';
  static const String vehicleRegNoLabel = 'Vehicle Reg No';
  static const String quantityRemainingLabel = 'Quantity Remaining';
  static const String batchNumberLabel = 'Batch Number';
  static const String storeSellerLabel = 'Store / Seller';
  static const String purchasePriceLabel = 'Purchase Price';
  static const String billingCycleLabel = 'Billing Cycle';
  static const String priceLabel = 'Price';
  static const String markAsPaid = 'Mark as Paid';
  static const String usedConsumed = 'Used / Consumed';
  static const String discarded = 'Discarded';
  static const String renewPolicyDoc = 'Renew This Policy / Document';
  static const String attachedDocsCount =
      'Attached Documents & Receipts ({count})';
  static const String noFilesAttached =
      'No files attached. You can edit this item to attach invoices or certificates.';

  static const String renewSuccessToast =
      '🎉 Successfully renewed! Previous record safely archived.';
  static const String renewPayTitle = 'Renew / Pay';
  static const String renewInfoDesc =
      'Your old records & documents remain safely saved in history. A fresh active cycle will be created.';
  static const String newExpiryValidityDate = 'New Expiry / Validity Date *';
  static const String selectDate = 'Select date';
  static const String newDocNoLabel =
      'New Policy / Certificate / Document No';
  static const String renewalFeeLabel = 'Renewal Fee / Premium Amount (₹)';
  static const String confirmRenewal = 'Confirm Renewal';

  // Medicine Care Pages
  static const String editMedicine = 'Edit Medicine';
  static const String medicineSubtitle = 'Prescribed timings & reminder setup';
  static const String deleteMedicine = 'Delete Medicine';
  static const String deleteMedicineTitle = 'Delete Medicine?';
  static const String deleteMedicineConfirm =
      'Are you sure you want to delete "{name}"?\n\n'
      '• All upcoming alarms and reminder notifications will be cancelled immediately.\n'
      '• Your past adherence and dose history will be safely preserved.';
  static const String keepMedicine = 'Keep Medicine';
  static const String medicineDeletedToast =
      '{name} deleted and alarms cancelled';
  static const String medicineDisclaimer =
      'Please follow your doctor\'s prescription. KeepRemind records your schedule and does not recommend dosages.';
  static const String medicineNameReq = 'Medicine Name *';
  static const String medicineNameHint =
      'e.g. Paracetamol, Metformin, Shelcal';
  static const String enterMedicineNameError = 'Please enter medicine name';
  static const String medicineType = 'Medicine Type';
  static const String prescribedDosageReq = 'Prescribed Dosage *';
  static const String prescribedDosageHint =
      'e.g. 500 mg, 1 tablet, 5 ml, 2 drops';
  static const String enterDosageError = 'Please enter prescribed dosage';
  static const String mealInstructions = 'Meal Instructions';
  static const String dailyReminderSchedule = 'Daily Reminder Schedule';
  static const String addTime = 'Add Time';
  static const String doseTimeExistsToast =
      'This dose time is already scheduled';
  static const String noReminderTimesPrompt =
      'No reminder times added yet. Tap to pick a time.';
  static const String changeTime = 'Change Time';
  static const String startDate = 'Start Date';
  static const String endDateOptional = 'End Date (Optional)';
  static const String ongoing = 'Ongoing';
  static const String prescribedByDoctor = 'Prescribed By (Doctor)';
  static const String doctorHint = 'e.g. Dr. Ramesh Kumar, Cardiologist';
  static const String prescriptionCopyOptional =
      'Prescription Copy (Optional)';
  static const String takePhotoPrescription = 'Take Photo of Prescription';
  static const String selectPrescriptionPdf = 'Select Prescription PDF';
  static const String attachedFile = 'Attached: {filename}';
  static const String uploadPrescriptionPrompt =
      'Upload Prescription (Camera, Gallery, or PDF)';
  static const String reminderType = 'Reminder Type';
  static const String normalAlertSound = 'Normal alert & sound';
  static const String continuousRingFullScreen =
      'Continuous ring & full-screen';
  static const String alarmModeInfo =
      'Alarm Mode rings continuously on lock-screen with Stop, Snooze & Taken controls.';
  static const String vibrateDuringAlarm = 'Vibrate during alarm';
  static const String rhythmicVibrationPattern = 'Rhythmic vibration pattern';
  static const String snoozeDuration = 'Snooze Duration';
  static const String maxRingingDuration = 'Maximum Ringing Duration';
  static const String minsLabel = '{mins} mins';
  static const String activeCourseReminders = 'Active Course Reminders';
  static const String activeCourseSub =
      'Turn off to stop all alarms without deleting history';
  static const String updateMedicine = 'Update Medicine';
  static const String saveMedicineSchedule = 'Save Medicine Schedule';
  static const String deleteDiscontinueMedicine =
      'Delete / Discontinue Medicine';
  static const String addAtLeastOneTiming = 'Please add at least one dose timing';
  static const String medicineAddedToast = 'Medicine schedule added!';
  static const String medicineUpdatedToast = 'Medicine updated!';

  // Today Schedule Page
  static const String todaysMedicines = "Today's Medicines";
  static const String myPrescriptions = 'My Prescriptions';
  static const String takenPendingSummary =
      '{taken} taken • {pending} pending';
  static const String activePrescriptionsCount =
      '{count} active prescriptions';
  static const String dailyDoses = 'Daily Doses';
  static const String allPrescriptionsCount = 'All Prescriptions ({count})';
  static const String selectDateTooltip = 'Select Date';
  static const String skipDoseReason = 'Skip Dose Reason';
  static const String whySkipped = 'Why is {name} being skipped?';
  static const String enterReasonOrSelect = 'Enter reason or select above';
  static const String doseMarkedSkippedToast = 'Dose marked as skipped';
  static const String skipReasonNauseous = 'Felt nauseous / sick';
  static const String skipReasonDoctor = 'Doctor advised to stop';
  static const String skipReasonAway = 'Forgot / away from home';
  static const String skipReasonFasting = 'Fasting';
  static const String editSchedule = 'Edit Schedule';
  static const String stopPauseReminder = 'Stop / Pause Reminder';
  static const String stopPauseCourse = 'Stop / Pause Course';
  static const String resumeReminder = 'Resume Reminder';
  static const String skipThisDose = 'Skip This Dose';
  static const String medResumedToast = '{name} resumed and alarms scheduled';
  static const String medPausedToast = '{name} stopped and alarms cancelled';
  static const String noMedicinesTodayDesc =
      'No active medicine doses for today. Tap "+ Add Medicine" to set up your prescription schedule.';
  static const String noDosesForDate = 'No scheduled doses for this date.';
  static const String noMedicinesAddedYet = 'No medicines added yet';
  static const String noMedicinesAddedDesc =
      'Add your prescribed medicines with dosage, daily timings, and alarm modes.';
  static const String allScheduledDosesCount = 'All Scheduled Doses ({count})';
  static const String nextDose = 'NEXT DOSE';
  static const String markedTakenToast = '{name} marked as taken!';
  static const String markedAsTakenToast = 'Marked as taken!';
  static const String snoozed15Toast = 'Snoozed for 15 minutes';
  static const String snooze = 'Snooze';
  static const String skip = 'Skip';
  static const String persistentAlarm = 'Persistent Alarm';
  static const String tillDate = 'Till {date}';
  static const String ongoingPrescription = 'Ongoing Prescription';
  static const String pausedStopped = 'Paused / Stopped';
  static const String timingsLabel = 'Timings: ';
  static const String confirmedAt = 'Confirmed at {time}';
  static const String reasonPrefix = 'Reason: {reason}';

  // Medicine History Page
  static const String medicineHistoryTitle = 'Medicine History';
  static const String medicineHistorySub = 'Adherence tracking & dose records';
  static const String noDoseRecordsYet = 'No dose records yet';
  static const String noDoseRecordsDesc =
      'Your logged doses and medication adherence history will appear here once you take or skip scheduled doses.';
  static const String medicationAdherence = 'Medication Adherence';
  static const String dosesTakenSkippedSummary =
      '{taken} doses taken • {skipped} skipped';
  static const String allRecordsCount = 'All Records ({count})';
  static const String takenCountLabel = 'Taken ({count})';
  static const String skippedCountLabel = 'Skipped ({count})';
  static const String dateAtTimeDosage = '{date} at {time} • {dosage}';

  // Caregiver Contacts Page
  static const String familyCaregiverSupport = 'Family & Caregiver Support';
  static const String familyCaregiverSub =
      'Linked contacts & unconfirmed dose alerts';
  static const String linkCaregiver = 'Link Caregiver';
  static const String editCaregiver = 'Edit Caregiver';
  static const String caregiverNameReq = 'Caregiver Name *';
  static const String caregiverNameHint = 'e.g. Rajesh, Anita';
  static const String relationship = 'Relationship';
  static const String phoneOrEmailReq = 'Phone or Email *';
  static const String gracePeriodForAlert = 'Grace Period for Alert';
  static const String gracePeriodDesc =
      'Caregiver will be alerted if dose is unconfirmed after this time.';
  static const String fillNameContactToast = 'Please fill name and contact info';
  static const String caregiverLinkedToast = 'Caregiver linked successfully!';
  static const String saveCaregiver = 'Save Caregiver';
  static const String shareMedicationUpdate = 'Share Medication Update';
  static const String addCaregiver = 'Add Caregiver';
  static const String caregiverPhilosophy =
      'Caregivers receive respectful "Dose not confirmed" notices rather than assuming a dose was missed. Privacy is strictly protected.';
  static const String unconfirmedDosesCount = 'Unconfirmed Doses ({count})';
  static const String unconfirmedDosesDesc =
      'The following doses passed the grace period without confirmation:';
  static const String doseNotConfirmed = 'Dose not confirmed';
  static const String linkedCaregiversCount = 'Linked Caregivers ({count})';
  static const String noCaregiversLinked = 'No caregivers linked';
  static const String noCaregiversDesc =
      'Add a family member, son, daughter, or doctor to receive unconfirmed dose alerts if you ever forget a medicine.';
  static const String alertsAfterGraceMins =
      'Alerts after {mins} mins grace period';
  static const String caregiverRemovedToast = 'Caregiver removed';

  static const String relSon = 'Son';
  static const String relDaughter = 'Daughter';
  static const String relSpouse = 'Spouse';
  static const String relParent = 'Parent';
  static const String relDoctor = 'Doctor';
  static const String relNurseCaregiver = 'Nurse / Caregiver';
  static const String relOther = 'Other';

  // Recovery, Errors, Storage & Backup Exceptions
  static const String cameraPhotoRecoveredToast =
      'Camera photo recovered successfully!';
  static const String backupCreatedSuccess = 'Backup created successfully!';
  static const String backupFailedError = 'Backup failed: {error}';
  static const String cannotOpenBackupError = 'Cannot open backup: {error}';
  static const String backupRestoredSuccess =
      'All records and documents restored successfully!';
  static const String restoreFailedError = 'Restore failed: {error}';
  static const String backupShareSubject = 'KeepRemind Backup (.kmb)';
  static const String backupShareText =
      'KeepRemind password-protected backup file.';
  static const String shareMenuError = 'Could not open share menu: {error}';
  static const String cameraError = 'Camera error: {error}';
  static const String galleryError = 'Gallery error: {error}';
  static const String textRecognitionError = 'Text recognition failed: {error}';
  static const String uploadDocumentError =
      'Failed to upload document: {error}';
  static const String deleteError = 'Failed to delete: {error}';
  static const String addItemError = 'Failed to add item: {error}';
  static const String updateItemError = 'Failed to update item: {error}';
  static const String renewItemError = 'Failed to renew: {error}';
  static const String renewOriginalNotFound =
      'Cannot renew: original item not found';
  static const String backupFileNotFound = 'Selected backup file does not exist';
  static const String missingManifestInBackup =
      'Missing manifest in backup archive';
  static const String missingDatabaseInBackup =
      'Missing database snapshot in backup';
  static const String unsupportedBackupFormatVersion =
      'Unsupported backup format version: {version}';
  static const String unsupportedSchemaVersion =
      'Unsupported SQLite schema version: {version}';
  static const String missingDocumentInBackup =
      'Missing document in backup: {name}';
  static const String checksumMismatchForDocument =
      'Checksum mismatch for document: {name}';
  static const String invalidCorruptedBackupFormat =
      'Invalid or corrupted backup file format';
  static const String notValidKmbBackupFile =
      'Not a valid KeepRemind (.kmb) backup file';
  static const String incorrectPasswordOrCorruptedBackup =
      'Incorrect password or corrupted backup file';
  static const String dangerousPathTraversalError =
      'Dangerous path traversal detected in archive: {path}';
  static const String sourceFileNotFound = 'Source file does not exist';
  static const String checksumFileNotFound =
      'File does not exist for checksum calculation';

  // Time Periods, Prefill Titles, Form Hints, Status & Dose Labels
  static const String amLabel = 'AM';
  static const String pmLabel = 'PM';
  static const String milkDairyTitle = 'Milk / Dairy';
  static const String freshProduceTitle = 'Fresh Produce';
  static const String medicineSyrupTitle = 'Medicine / Syrup';
  static const String vehicleRcTitle = 'Vehicle RC';
  static const String passportTitle = 'Passport';
  static const String identityCardTitle = 'Identity Card';
  static const String docAttachedExtractionNote =
      'Document attached. (Extraction note: {error})';
  static const String defaultInsuranceProvider = 'Insurance Provider';
  static const String hintDocNumberDocument = 'e.g. AP04TE1234, DL-12345678';
  static const String hintDocNumberInsurance = 'e.g. POL-987654321';
  static const String hintDocNumberBill = 'e.g. Unique Service No, CA No';
  static const String hintDocNumberInvoice = 'e.g. INV-100234';
  static const String hintProviderDocument = 'e.g. Transport Department, UIDAI';
  static const String hintProviderInsurance = 'e.g. HDFC Ergo, Star Health';
  static const String hintProviderBill = 'e.g. APCPDCL, BESCOM, Airtel';
  static const String hintProviderSubscription =
      'e.g. Netflix, Spotify, Amazon';
  static const String hintProviderPurchase = 'e.g. Amazon, Croma, Apple';
  static const String hintVehicleRegOptional =
      'e.g. AP04TE1234, KA01AB1234 (optional)';
  static const String hintAmountOptional = 'e.g. 1500 (optional)';
  static const String hintRenewalDocNumber = 'e.g. POL-2027-8910';
  static const String hintRenewalFee = 'e.g. 5200';
  static const String backupItemTitle = 'Backup {id}...';
  static const String unitUnits = 'units';
  static const String paymentStatusPaid = 'Paid';
  static const String billingCycleMonthly = 'Monthly';
  static const String billingCycleYearly = 'Yearly';
  static const String billingCycleWeekly = 'Weekly';
  static const String billingCycleQuarterly = 'Quarterly';
  static const String timeOfDayMorning = 'Morning';
  static const String timeOfDayAfternoon = 'Afternoon';
  static const String timeOfDayEvening = 'Evening';
  static const String timeOfDayNight = 'Night';
  static const String doseNumberLabel = 'Dose {number}';
  static const String doseStatusMissed = 'Missed';

  // Caregiver Sharing & Voice Alerts
  static const String caregiverContactHint =
      '+91 98765 43210 or email@domain.com';
  static const String medicationUpdateSubject = 'Medication Update';
  static const String shareUpdateHeader = '📋 KeepRemind - Medication Update';
  static const String shareUpdateTodaySummary =
      "Today's Summary: {taken} taken, {pending} pending";
  static const String shareUpdateUnconfirmedHeader =
      '⚠️ Unconfirmed Doses (beyond grace period):';
  static const String shareUpdateUnconfirmedLine =
      '• {medicine} ({dosage}) scheduled at {time} - Dose not confirmed yet';
  static const String shareUpdateAllInOrder =
      'All doses up to this time are in order.';
  static const String shareUpdateGentleNote =
      '(Note: A missed notification is not proof of skipping. Please check gently with your family member.)';
  static const String caregiverAlertBody =
      'Medication Update: Dose not confirmed.\n{person} has an unconfirmed dose of {medicine} ({dosage}) scheduled at {time} (past {mins} mins grace period).\nPlease check gently with {person}. (Note: A missed notification is not proof that medicine was not taken).';

  // Notifications & Reminder Channels
  static const String reminderChannelName = 'Important Reminders';
  static const String reminderChannelDescription =
      'Alerts for upcoming expiries, due dates, and document renewals.';
  static const String medicineChannelName = 'Medicine Reminders';
  static const String medicineChannelDescription =
      'Timely notifications for scheduled medication doses';
  static const String caregiverChannelName = 'Caregiver Dose Alerts';
  static const String caregiverChannelDescription =
      'Unconfirmed medicine alerts sent after grace period';
  static const String notifActionSnooze15m = '⏰ Snooze 15m';
  static const String notifActionSkip = '✕ Skip';
  static const String reminderTitleFormat = '⚠️ KeepRemind: {title}';
  static const String reminderDueTodayBody =
      '{title} is due today! Please check and take action.';
  static const String reminderDueTomorrowBody =
      '{title} is due tomorrow! Please check and take action.';
  static const String reminderDueInDaysBody =
      '{title} is due in {days} days! Please check and take action.';
  static const String medicineNotifTitle = 'Time for medicine: {name}';
  static const String medicineNotifBody =
      '{dosage} • {instruction}. Please take according to your prescription.';
  static const String medicineSnoozeTitle = 'Reminder: {name}';
  static const String medicineSnoozeBody =
      '{dosage} • {instruction} (Snoozed {mins} mins ago)';
  static const String testNotifTitle = '🔔 KeepRemind: System Test';
  static const String testNotifBody =
      'Local notifications, exact alarms, and notification channels are working perfectly!';
  static const String sampleMedicineParacetamol = 'Paracetamol';
  static const String sampleDosage650mg = '650 mg';

  // Native Android Alarm UI & Notifications
  static const String alarmHeaderTitle = 'TIME FOR YOUR MEDICINE';
  static const String alarmRingingStatus = '🔔 Alarm is ringing...';
  static const String alarmBtnTaken = '✓ MARK AS TAKEN';
  static const String alarmBtnSnoozeWithMins = '⏰ SNOOZE ({mins} min)';
  static const String alarmBtnStop = 'SILENCE / STOP';
  static const String alarmNotifTitle = '⏰ Alarm: {name}';
  static const String alarmNotifText = '{dosage} • {instruction} (Tap to open)';
  static const String alarmNotifTextNoDosage = '{instruction} (Tap to open)';
  static const String alarmNotifActionTaken = '✓ TAKEN';
  static const String alarmNotifActionSnooze = '⏰ SNOOZE';
  static const String alarmNotifActionStop = '✕ STOP';
  static const String alarmChannelName = 'Medicine Alarms';
  static const String alarmChannelDescription =
      'High-priority alarm notifications that play continuously';
  static const String alarmDefaultMedicine = 'Medicine';

  // OCR Detected Fields & Default Document Titles
  static const String ocrVehicleField = 'Vehicle: {value}';
  static const String ocrDlNumberField = 'DL Number: {value}';
  static const String ocrAmountField = 'Amount: ₹{value}';
  static const String ocrDocServiceNoField = 'Doc/Service No: {value}';
  static const String ocrChassisNoField = 'Chassis No: {value}';
  static const String ocrEngineNoField = 'Engine No: {value}';
  static const String ocrDobField = 'DOB: {date}';
  static const String ocrDueExpiryField = 'Due / Expiry: {date}';
  static const String ocrBillStartField = 'Bill / Start Date: {date}';
  static const String ocrTargetDateField = 'Target Date: {date}';
  static const String ocrDateField = 'Date: {date}';
  static const String ocrTitleField = 'Title: {value}';
  static const String ocrProviderField = 'Provider: {value}';
  static const String ocrDlTitleWithNum = 'Driving Licence ({number})';
  static const String ocrVehicleRcWithNum = 'Vehicle RC ({number})';
  static const String ocrVehicleRcFullTitle =
      'Vehicle Registration Certificate';
  static const String ocrTransportDept = 'Transport Department';
  static const String ocrPanCardTitle = 'PAN Card';
  static const String ocrIncomeTaxDept = 'Income Tax Department';
  static const String ocrAadhaarCardTitle = 'Aadhaar Card';
  static const String ocrElectricityBillTitle = 'Electricity Bill';
  static const String ocrBroadbandBillTitle = 'Broadband Bill';
  static const String ocrLpgGasBillTitle = 'LPG / Gas Bill';
  static const String ocrWaterBillTitle = 'Water Bill';
  static const String ocrInsurancePolicyTitle = 'Insurance Policy';
  static const String ocrWarrantyCardTitle = 'Warranty Card';
  static const String ocrPurchaseInvoiceTitle = 'Purchase Invoice';
  static const String ocrGroceryItemTitle = 'Grocery Item';

  // CallAlert Module (Scheduled Phone Call Reminders)
  static const String callAlert = 'CallAlert';
  static const String callAlertHeaderSub = 'SCHEDULED CALLS & TIMELY FOLLOW-UPS';
  static const String catCallAlertDesc = 'Scheduled Calls & Follow-ups';
  static const String callAlertSub = 'One-time & daily phone call reminders';
  static const String callAlertCardDesc =
      'Daily check-ins, doctor calls & important follow-ups';
  static const String addCallAlert = 'Add Call Alert';
  static const String editCallAlert = 'Edit Call Alert';
  static const String familyCalls = 'Family Calls';
  static const String parentsAndCheckIns = 'Parents & check-ins';
  static const String doctorAndClinic = 'Doctor & Clinic';
  static const String appointmentsAndFollowUps = 'Appointments & follow-ups';
  static const String workAndClients = 'Work & Clients';
  static const String meetingsAndCallbacks = 'Meetings & callbacks';
  static const String oneTimeCallCard = 'One-Time Call';
  static const String specificDateReminder = 'Specific date reminder';
  static const String dailyCallsCount = 'Daily Calls';
  static const String oneTimeCallsCount = 'One-Time';
  static const String countCallsLabel = '{count} calls';
  static const String countDailyCalls = '{count} daily';
  static const String countOneTimeCalls = '{count} one-time';
  static const String noCallAlertsTitle = 'No call reminders yet';
  static const String noCallAlertsDesc =
      'Tap a quick card above or "Add Call Alert" below to schedule a one-time or daily phone call reminder.';
  static const String noMatchingCallsTitle = 'No matching call alerts';
  static const String noMatchingCallsDesc =
      'Try selecting another filter or search term.';
  static const String callAlertSubtitle =
      'Pick contact, phone number, time & alert mode';
  static const String contactNameReq = 'Contact Name *';
  static const String contactNameHint = 'e.g. Mom, Dr. Sharma, Client Raj';
  static const String enterContactNameError = 'Please enter contact name';
  static const String phoneNumberReq = 'Phone Number *';
  static const String phoneNumberHint = 'e.g. +91 98765 43210';
  static const String enterPhoneNumberError = 'Please enter a valid phone number';
  static const String callTimeReq = 'Call Time *';
  static const String pickCallTimePrompt = 'Tap to pick call time';
  static const String selectCallTimeError = 'Please pick a call time';
  static const String callFrequency = 'Call Frequency';
  static const String dailyCall = 'Daily Call';
  static const String dailyCallDesc = 'Repeats every day';
  static const String oneTimeCall = 'One-Time Call';
  static const String oneTimeCallDesc = 'Specific date only';
  static const String callDateReq = 'Call Date *';
  static const String callNoteOptional = 'Note / Reason (Optional)';
  static const String callNoteHint = 'e.g. Ask about lab report, monthly rent call';
  static const String callAlarmModeInfo =
      'Alarm Mode rings full-screen with a Call Now button that opens your phone dialpad directly.';
  static const String saveCallAlert = 'Save Call Alert';
  static const String updateCallAlert = 'Update Call Alert';
  static const String deleteCallTitle = 'Delete Call Alert?';
  static const String deleteCallConfirm =
      'Remove "{name}" ({phone}) and cancel its upcoming call alerts?';
  static const String callDeletedToast = 'Call alert removed and cancelled';
  static const String callSavedToast = 'Call alert scheduled';
  static const String callAlertPaused = 'Paused';
  static const String stopCallReminder = 'Stop Daily Call';
  static const String resumeCallReminder = 'Resume Daily Call';
  static const String stopOneTimeCall = 'Stop Call Alert';
  static const String resumeOneTimeCall = 'Resume Call Alert';
  static const String countCompletedCalls = 'Completed ({count})';
  static const String callNow = 'Call';
  static const String markCalled = 'Mark Called';
  static const String calledBadge = '✓ Called';
  static const String completedBadge = '✓ Completed';
  static const String dialpadOpenError = 'Could not open dialpad for {phone}';
  static const String callChannelName = 'Call Reminders';
  static const String callChannelDescription =
      'Timely reminders with direct dialpad call actions';
  static const String callNotifTitle = 'Call Reminder: {name}';
  static const String callNotifBody = 'Tap Call to dial {phone} • {note}';
  static const String callNotifBodyNoNote =
      'Tap Call to open dialpad for {phone}';
  static const String notifActionCallNow = '📞 Call';
  static const String callAlarmHeaderTitle = 'SCHEDULED CALL REMINDER';
  static const String callAlarmBtnCallNow = '📞 CALL NOW';
  static const String callAlarmNotifTitle = '📞 Call Alarm: {name}';
  static const String callAlarmNotifText = '{phone} • Tap Call Now to dial';
  static const String callAlarmNotifActionCall = '📞 CALL NOW';
  static const String filterAll = 'All';

  // Category Detail Pages
  static const String callDetailsTitle = 'Call Alert Details';
  static const String callDetailsSub = 'Scheduled call details & history';
  static const String medicineDetailsTitle = 'Medicine Details';
  static const String medicineDetailsSub = 'Prescription schedule & dose status';
  static const String docDetailsSub = 'Document validity & renewal details';
  static const String callTimeLabel = 'Call Time';
  static const String phoneNumberLabel = 'Phone Number';
  static const String lastCalledLabel = 'Last Called';
  static const String notCalledYet = 'Not called yet';
  static const String reminderModeLabel = 'Reminder Mode';
  static const String notesLabel = 'Notes';
  static const String holderNameLabel = 'Holder Name';
  static const String documentNumberLabel = 'Document Number';
  static const String scheduledStatusLabel = 'Scheduled';
  static const String noExpiryLifetime = 'No expiry (Lifetime ID)';
  static const String noExpiryToggleTitle = 'Permanent / No Expiry Date';
  static const String noExpiryToggleDesc =
      'Enable for Aadhaar, PAN, Voter ID & lifetime certificates';
  static const String expiryDateOptional = 'Expiry Date (Optional)';
  static const String returnDeadlineOptional =
      'Return / Replacement Deadline (Optional)';
  static const String lifetimeRecordHint =
      'Saved as a permanent record without an expiry alarm.';

  // Help & FAQ Page
  static const String helpAndFaqSection = 'Help & Guide';
  static const String faqTitle = 'FAQ & How KeepRemind Works';
  static const String faqSubtitle =
      'App purpose, categories guide & common questions';
  static const String faqHeaderSubtitle =
      'Everything you can manage with KeepRemind';
  static const String faqHeroTitle = 'What is KeepRemind For?';
  static const String faqHeroDesc =
      'KeepRemind is an offline-first personal organizer that keeps your bills, warranties, official documents, scheduled phone calls, prescriptions, and document scans safely on your phone—and alerts you on time so nothing important slips through.';
  static const String faqCategoriesHeading = 'Categories & How Each One Works';
  static const String faqPurposeLabel = 'Purpose';
  static const String faqHowItWorksLabel = 'How it works';

  static const String faqLifePocketPurpose =
      'Track recurring bills, product warranties, insurance policies, subscriptions, and purchase receipts in one place.';
  static const String faqLifePocketHow =
      'Add due or expiry dates and attach receipts. KeepRemind sends advance alerts (e.g. 30, 7, and 1 day before), lets you mark bills paid, and archives old cycles when renewed.';

  static const String faqCallAlertPurpose =
      'Remember important personal, family, doctor, or client phone calls at the exact time.';
  static const String faqCallAlertHow =
      'Save a contact name, phone number, and time as a One-Time or Daily Call in Notification or Alarm Mode. Tapping Call on the card, notification, or alarm screen opens your phone dialpad directly with that number.';

  static const String faqDocAlertPurpose =
      'Never let Driving Licences, Vehicle RC/PUC, Passports, Visas, Aadhaar, or PAN certificates expire unnoticed.';
  static const String faqDocAlertHow =
      'Scan or add official IDs to auto-fill numbers and dates, receive early renewal reminders to avoid penalties, and renew in one tap while keeping your past document history.';

  static const String faqMedicineCarePurpose =
      'Manage daily prescriptions, dose timings, and family caregiver safety alerts.';
  static const String faqMedicineCareHow =
      'Add medicines with dosage, meal instructions, and optional course end dates. Choose Notification Mode or continuous Alarm Mode with lock-screen Take, Snooze, and Stop controls—and share unconfirmed dose updates with caregivers.';

  static const String faqVaultPurpose =
      'Store private offline copies of bills, prescriptions, PDFs, and official ID scans.';
  static const String faqVaultHow =
      'Capture with Camera, pick from Gallery, or upload PDFs anytime. Files stay encrypted in local backups and their count & size update live under Device Storage in Settings.';

  static const String faqCommonQuestionsHeading = 'Frequently Asked Questions';
  static const String faqQ1 =
      'What is the difference between Notification Mode and Alarm Mode?';
  static const String faqA1 =
      'Notification Mode sends a high-priority heads-up banner with quick actions (such as Call or Mark Taken). Alarm Mode triggers a continuous ringing full-screen lock-screen alarm with Snooze, Stop, and direct action buttons.';
  static const String faqQ2 =
      'Why do completed items disappear from the Home screen?';
  static const String faqA2 =
      'The Home screen stays focused on active and upcoming tasks so you only see what needs attention next. Paid bills, completed calls, renewed/archived documents, and finished doses remain accessible anytime in each category’s "View All" screen.';
  static const String faqQ3 =
      'Is my personal data or Document Vault uploaded to any server?';
  static const String faqA3 =
      'No. All tracked items, medicine schedules, call reminders, and Vault files stay strictly on your device in local SQLite & app-private storage. You can export an optional password-encrypted .kmb backup file whenever you want.';
  static const String faqQ4 =
      'How do I stop lingering alarms or switch the app language?';
  static const String faqA4 =
      'Every alarm stops automatically when completed, paused, deleted, or past its end date. You can also tap "Stop & Clear Background Alarms" in Settings anytime, or switch among 6 languages under Settings → Language.';
}

extension AppStringTr on String {
  /// Translates via easy_localization and guarantees `{arg}` substitution
  /// even when a widget test mounts a page without an EasyLocalization wrapper.
  String trSafe([Map<String, String>? namedArgs]) {
    var result = tr(this, namedArgs: namedArgs);
    if (namedArgs != null) {
      namedArgs.forEach((key, value) {
        result = result.replaceAll('{$key}', value);
      });
    }
    return result;
  }
}
