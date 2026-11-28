/// Simple bilingual helper for English & Urdu (اردو) support across Visa Assist.
class AppStrings {
  final bool isUrdu;

  const AppStrings(this.isUrdu);

  String text(String en, String ur) => isUrdu ? ur : en;

  String get appTitle => 'Visa Assist';
  String get tagline => text(
        'AI-Powered EU Visa Consultancy',
        'ای یو ویزا کنسلٹنسی اور دستاویزات کی تصدیق',
      );

  String get dashboard => text('Dashboard', 'ڈیش بورڈ');
  String get clients => text('Clients', 'کلائنٹس');
  String get messages => text('Messages', 'پیغامات');
  String get alerts => text('Alerts', 'اطلاعات');
  String get myCase => text('My Case', 'میرا کیس');
  String get documents => text('Documents', 'دستاویزات');
  String get chat => text('Chat', 'چیٹ');
  String get aiHelp => text('AI Help', 'اے آئی مدد');

  String get addClient => text('Add Client', 'نیا کلائنٹ');
  String get uploadDoc => text('Upload Document', 'دستاویز اپ لوڈ کریں');
  String get typeMessageHint => text(
        'Type message in English or Urdu...',
        'اردو یا انگریزی میں پیغام لکھیں...',
      );
  String get apostilleMonitor => text(
        'Apostille 15-Min AI Monitor',
        'اپوسٹیل 15 منٹ اے آئی مانیٹر',
      );
}
