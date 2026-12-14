import 'package:flutter/widgets.dart';

const strings = <String, List<String>>{
  'home': ['الرئيسية', 'Home'],
  'documents': ['المستندات', 'Documents'],
  'camera': ['الكاميرا', 'Camera'],
  'tools': ['الأدوات', 'Tools'],
  'settings': ['الإعدادات', 'Settings'],
  'recent': ['المستندات الأخيرة', 'Recent'],
  'favorites': ['المفضلة', 'Favorites'],
  'search': ['ابحث بالاسم', 'Search by name'],
  'empty': ['لا توجد مستندات', 'No documents'],
  'share': ['مشاركة', 'Share'],
  'rename': ['إعادة تسمية', 'Rename'],
  'favorite': ['إضافة أو إزالة من المفضلة', 'Toggle favorite'],
  'delete': ['حذف', 'Delete'],
  'trash': ['سلة المحذوفات', 'Trash'],
  'restore': ['استرجاع', 'Restore'],
  'purge': ['حذف نهائي', 'Delete forever'],
  'purgeAsk': ['حذف المستند نهائياً؟', 'Delete this document forever?'],
  'cancel': ['إلغاء', 'Cancel'],
  'save': ['حفظ', 'Save'],
  'name': ['اسم المستند', 'Document name'],
  'document': ['مستند', 'Document'],
  'pages': ['صفحة', 'pages'],
  'processing': ['جارٍ إنشاء الملف…', 'Creating file…'],
  'error': ['حدث خطأ', 'Something went wrong'],
  'idSheet': ['وجهان في ورقة A4', 'Both sides on one A4'],
  'idHint': [
    'صوّر الوجه الأمامي ثم الخلفي (البطاقة الوطنية، بطاقة السكن)',
    'Scan the front, then the back'
  ],
  'soon': ['قيد التطوير', 'Planned'],
  'soonList': [
    'دمج وتقسيم PDF • قراءة النص العربي OCR • محرر المستندات والتوقيع • الكتب الرسمية • قفل التطبيق • المزامنة السحابية',
    'PDF merge and split • Arabic OCR • Editor and signature • Official letters • App lock • Cloud sync'
  ],
  'language': ['اللغة', 'Language'],
  'theme': ['المظهر', 'Theme'],
  'system': ['حسب الهاتف', 'System'],
  'light': ['نهاري', 'Light'],
  'dark': ['ليلي', 'Dark'],
  'color': ['لون التطبيق', 'App color'],
  'pageSize': ['حجم الورقة', 'Page size'],
  'version': ['الإصدار', 'Version'],
};

extension Tr on BuildContext {
  String tr(String key) {
    final values = strings[key]!;
    return values[Localizations.localeOf(this).languageCode == 'ar' ? 0 : 1];
  }
}
