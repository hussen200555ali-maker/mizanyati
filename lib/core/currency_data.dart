/// بيانات العملات المدعومة.
class CurrencyInfo {
  final String code;
  final String symbol;
  final String nameAr;
  final String nameEn;

  const CurrencyInfo(this.code, this.symbol, this.nameAr, this.nameEn);
}

class CurrencyData {
  static const List<CurrencyInfo> all = [
    CurrencyInfo('SAR', 'ر.س', 'ريال سعودي', 'Saudi Riyal'),
    CurrencyInfo('AED', 'د.إ', 'درهم إماراتي', 'UAE Dirham'),
    CurrencyInfo('EGP', 'ج.م', 'جنيه مصري', 'Egyptian Pound'),
    CurrencyInfo('KWD', 'د.ك', 'دينار كويتي', 'Kuwaiti Dinar'),
    CurrencyInfo('QAR', 'ر.ق', 'ريال قطري', 'Qatari Riyal'),
    CurrencyInfo('BHD', 'د.ب', 'دينار بحريني', 'Bahraini Dinar'),
    CurrencyInfo('OMR', 'ر.ع', 'ريال عماني', 'Omani Riyal'),
    CurrencyInfo('JOD', 'د.أ', 'دينار أردني', 'Jordanian Dinar'),
    CurrencyInfo('IQD', 'د.ع', 'دينار عراقي', 'Iraqi Dinar'),
    CurrencyInfo('USD', r'$', 'دولار أمريكي', 'US Dollar'),
    CurrencyInfo('EUR', '€', 'يورو', 'Euro'),
    CurrencyInfo('TRY', '₺', 'ليرة تركية', 'Turkish Lira'),
  ];

  static CurrencyInfo of(String code) {
    for (final c in all) {
      if (c.code == code) return c;
    }
    return all.first;
  }
}
