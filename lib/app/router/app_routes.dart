import '../../core/enums/item_enums.dart';
import '../../features/tracked_items/domain/entities/tracked_item_entity.dart';

class AppRoutes {
  AppRoutes._();

  static const String splash = '/splash';
  static const String home = '/';
  static const String categories = '/categories';
  static const String vault = '/vault';
  static const String settings = '/settings';
  static const String language = '/settings/language';
  static const String faq = '/settings/faq';

  static const String lifePocket = '/life-pocket';
  static const String callAlert = '/call-alert';
  static const String callAdd = '/call-alert/add';
  static const String callDetail = '/call-alert/detail';
  static const String docAlert = '/doc-alert';
  static const String docDetail = '/doc-alert/detail';
  static const String medicineCare = '/medicine-care';
  static const String medicineAdd = '/medicine-care/add';
  static const String medicineDetail = '/medicine-care/detail';
  static const String medicineToday = '/medicine-care/today';
  static const String medicineHistory = '/medicine-care/history';
  static const String medicineFamily = '/medicine-care/family';
  static const String backupRestore = '/backup-restore';
  static const String search = '/search';
  static const String addItem = '/add-item';
  static const String itemDetail = '/item-detail';
  static const String renewal = '/renewal';

  /// Returns the category-specific details route for a tracked item.
  static String detailForItem(TrackedItemEntity item) {
    return item.category == ItemCategory.docAlert ? docDetail : itemDetail;
  }
}
