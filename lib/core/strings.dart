import 'package:flutter/widgets.dart';

/// Minimal AR/EN string table. Direction flips automatically with the locale.
class S {
  S._();
  static String of(BuildContext c, String key) {
    final lang = Localizations.localeOf(c).languageCode;
    return (_t[lang] ?? _t['en']!)[key] ?? _t['en']![key] ?? key;
  }

  static const _t = <String, Map<String, String>>{
    'ar': {
      'title': 'توصيل الظل',
      'play': 'العب',
      'levels': 'المراحل',
      'settings': 'الإعدادات',
      'language': 'اللغة',
      'ads': 'الإعلانات',
      'adsHint': 'تعطيل الإعلانات (للاختبار)',
      'privacy': 'خيارات الخصوصية',
      'reset': 'مسح التقدم',
      'resetConfirm': 'سيتم حذف كل النجوم والمراحل المفتوحة. متأكد؟',
      'cancel': 'إلغاء',
      'ok': 'تأكيد',
      'level': 'المرحلة',
      'boss': 'مرحلة الذروة',
      'paused': 'إيقاف مؤقت',
      'resume': 'متابعة',
      'restart': 'إعادة',
      'next': 'التالية',
      'complete': 'تم التسليم!',
      'failed': 'فشلت المهمة',
      'timeout': 'انتهى الوقت',
      'noLives': 'انتهت المحاولات',
      'score': 'النقاط',
      'timeBonus': 'مكافأة الوقت',
      'continueAd': 'استمر (+12ث) بمشاهدة إعلان',
      'adNotReady': 'الإعلان غير جاهز الآن',
      'best': 'الأفضل',
      'loadError': 'تعذر تحميل المراحل',
      'tutorial': 'اضغط للقفز • اندفاع يسار • انزلاق يمين',
      'bonusStars': 'النجوم',
    },
    'en': {
      'title': 'Shadow Delivery',
      'play': 'Play',
      'levels': 'Levels',
      'settings': 'Settings',
      'language': 'Language',
      'ads': 'Ads',
      'adsHint': 'Disable ads (testing)',
      'privacy': 'Privacy options',
      'reset': 'Reset progress',
      'resetConfirm': 'All stars and unlocked levels will be erased. Sure?',
      'cancel': 'Cancel',
      'ok': 'Confirm',
      'level': 'Level',
      'boss': 'Boss level',
      'paused': 'Paused',
      'resume': 'Resume',
      'restart': 'Restart',
      'next': 'Next',
      'complete': 'Delivered!',
      'failed': 'Mission failed',
      'timeout': 'Time is up',
      'noLives': 'Out of attempts',
      'score': 'Score',
      'timeBonus': 'Time bonus',
      'continueAd': 'Continue (+12s) – watch an ad',
      'adNotReady': 'Ad is not ready yet',
      'best': 'Best',
      'loadError': 'Could not load levels',
      'tutorial': 'Tap to jump • Dash left • Slide right',
      'bonusStars': 'Stars',
    },
  };
}
