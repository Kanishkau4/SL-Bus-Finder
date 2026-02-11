import '../config/constants.dart';

class FareCalculatorService {
  // Distance එක සහ bus type එක දුන්නම fare ගණන් කරන එක
  static double calculateFare(double distanceKm, String busType) {
    double baseFare;
    double perKmRate;

    switch (busType) {
      case 'normal':
        baseFare = AppConstants.normalBaseFare;
        perKmRate = AppConstants.normalPerKm;
        break;
      case 'semi_luxury':
        baseFare = AppConstants.semiLuxuryBaseFare;
        perKmRate = AppConstants.semiLuxuryPerKm;
        break;
      case 'luxury':
        baseFare = AppConstants.luxuryBaseFare;
        perKmRate = AppConstants.luxuryPerKm;
        break;
      case 'expressway':
        baseFare = AppConstants.expresswayBaseFare;
        perKmRate = AppConstants.expresswayPerKm;
        break;
      default:
        baseFare = AppConstants.normalBaseFare;
        perKmRate = AppConstants.normalPerKm;
    }

    double totalFare = baseFare + (distanceKm * perKmRate);
    // NTC uses rounded values
    return (totalFare / 5).round() * 5.0;
  }

  static String formatFare(double fare) {
    return 'Rs. ${fare.toStringAsFixed(2)}';
  }
}
