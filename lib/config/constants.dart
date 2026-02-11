class AppConstants {
  static const String appName = 'SL Bus Finder';
  static const String appNameSinhala = 'ලංකා බස් සොයන්නා';

  // NTC Fare Rates (2024 - update accordingly)
  static const double normalBaseFare = 40.0;
  static const double normalPerKm = 2.50;
  static const double semiLuxuryBaseFare = 60.0;
  static const double semiLuxuryPerKm = 3.80;
  static const double luxuryBaseFare = 80.0;
  static const double luxuryPerKm = 5.50;
  static const double expresswayBaseFare = 100.0;
  static const double expresswayPerKm = 7.00;

  // Emergency Numbers
  static const String policeEmergency = '119';
  static const String ambulance = '1990';
  static const String ntcHotline = '1955';

  // Bus Types
  static const Map<String, String> busTypes = {
    'normal': 'සාමාන්‍ය / Normal',
    'semi_luxury': 'අර්ධ සුපිරි / Semi Luxury',
    'luxury': 'සුපිරි / Luxury',
    'expressway': 'අධිවේගී / Expressway',
  };
}
