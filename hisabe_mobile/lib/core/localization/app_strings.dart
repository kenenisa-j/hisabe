import '../../features/settings/presentation/providers/regional_provider.dart';

/// Lightweight multi-language dictionary for English, Amharic (አማርኛ), and Afaan Oromoo.
class AppStrings {
  final AppLanguage language;
  const AppStrings(this.language);

  static AppStrings of(AppLanguage language) => AppStrings(language);

  String _pick(String en, String am, String om) {
    switch (language) {
      case AppLanguage.amharic:
        return am;
      case AppLanguage.afaanOromoo:
        return om;
      case AppLanguage.english:
        return en;
    }
  }

  // Bottom Navigation
  String get navHome => _pick('Home', 'መነሻ', 'Mana');
  String get navTransactions => _pick('Transactions', 'ግብይቶች', 'Bittaawwan');
  String get navBankSms => _pick('Bank SMS', 'የባንክ SMS', 'SMS Baankii');
  String get navInsights => _pick('Insights', 'ትንታኔ', 'Xiinxala');
  String get navMore => _pick('More', 'ተጨማሪ', 'Dabalata');

  // Dashboard
  String get manageMoneyEasily =>
      _pick('Manage Money Easily', 'ገንዘብዎን በቀላሉ ያስተዳድሩ', 'Maallaqa keessan salphaatti bulchaa');
  String get financialOverview =>
      _pick('Here is your financial overview', 'የፋይናንስ አጠቃላይ እይታዎ ይህ ነው', 'Cuunfaan faayinaansii keessanii kunoo');
  String get yourMoneyLeft =>
      _pick('Your Money Left', 'ቀሪ ገንዘብዎ', 'Maallaqa Hafe');
  String get addAccount => _pick('Add\nAccount', 'አካውንት\nጨምር', 'Herrega\nDabali');
  String get newTransaction => _pick('New\nTransaction', 'አዲስ\nግብይት', 'Bittaa\nHaaraa');
  String get bankSms => _pick('Bank\nSMS', 'የባንክ\nSMS', 'SMS\nBaankii');
  String get more => _pick('More\n', 'ተጨማሪ\n', 'Dabalata\n');
  String get todaysOverview => _pick("Today's Overview", 'የዛሬ አጠቃላይ እይታ', 'Haala Har\'aa');
  String get viewAll => _pick('View All', 'ሁሉንም ይመልከቱ', 'Hunda Ilaali');
  String get moneyIn => _pick('Money In', 'ገቢ', 'Galii');
  String get moneyOut => _pick('Money Out', 'ወጪ', 'Baasii');
  String get balanceLeft => _pick('Balance Left', 'ቀሪ ሂሳብ', 'Haftee');
  String get recentTransactions => _pick('Recent Transactions', 'የቅርብ ጊዜ ግብይቶች', 'Bittaawwan Dhiyoo');
  String get noTransactionsYet => _pick('No transactions yet', 'ገና ምንም ግብይት የለም', 'Hamma ammaatti bittaan hin jiru');
  String get today => _pick('Today', 'ዛሬ', 'Har\'a');
  String get yesterday => _pick('Yesterday', 'ትናንት', 'Kaleessa');

  // Settings & Preferences
  String get settingsAndProfile => _pick('Settings & Profile', 'ቅንብሮች እና መገለጫ', 'Qindaa\'ina fi Eenyummaa');
  String get preferences => _pick('Preferences', 'ምርጫዎች', 'Filannoowwan');
  String get appearance => _pick('Appearance', 'ገጽታ', 'Mul\'ata');
  String get appearancePrefs => _pick('Appearance Preferences', 'የገጽታ ምርጫዎች', 'Filannoo Mul\'ataa');
  String get languageAndRegional => _pick('Language & Regional', 'ቋንቋ እና ክልላዊ', 'Afaanii fi Naannoo');
  String get regionalAndLanguage => _pick('Regional & Language', 'ክልላዊ እና ቋንቋ', 'Naannoo fi Afaan');
  String get languageSection => _pick('Language & Bilingual Branding', 'ቋንቋ', 'Afaan');
  String get baseCurrency => _pick('Base Currency', 'ዋና ምንዛሬ', 'Maallaqa Bu\'uuraa');
  String get dateFormat => _pick('Date Format', 'የቀን አጻጻፍ', 'Haala Guyyaa');
  String get calendarSystem => _pick('Calendar System', 'የቀን መቁጠሪያ', 'Kaaleendarii');
  String get signOut => _pick('Sign Out of HISABE', 'ከሂሳቤ ይውጡ', 'HISABE keessaa bahi');
  String get deleteAccountData => _pick('Delete Account & Data', 'መለያ እና ውሂብ ሰርዝ', 'Herregaa fi Daataa Haqi');
}
