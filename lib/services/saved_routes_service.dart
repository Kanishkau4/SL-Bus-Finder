import '../models/bus_route.dart';
import 'preferences_service.dart';

class SavedRoutesService {
  final _prefs = PreferencesService();

  Future<bool> saveRoute(BusRoute route) async {
    return await _prefs.saveRoute(route);
  }

  Future<bool> removeRoute(BusRoute route) async {
    return await _prefs.removeRouteByDetails(route);
  }

  Future<bool> isRouteSaved(BusRoute route) async {
    return await _prefs.isRouteSaved(route);
  }

  Future<List<BusRoute>> getSavedRoutes() async {
    return await _prefs.getSavedRoutes();
  }
}
