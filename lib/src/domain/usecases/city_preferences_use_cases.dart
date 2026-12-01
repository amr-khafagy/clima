import '../models/weather.dart';

class ToggleFavorite {
  const ToggleFavorite();

  bool contains(List<City> favorites, City city) =>
      favorites.any((item) => _sameCity(item, city));

  List<City> call(List<City> favorites, City city) {
    final updated = [...favorites];
    final existingIndex = updated.indexWhere((item) => _sameCity(item, city));
    if (existingIndex >= 0) {
      updated.removeAt(existingIndex);
    } else {
      updated.add(city);
    }
    return updated;
  }

  bool _sameCity(City a, City b) =>
      a.latitude == b.latitude && a.longitude == b.longitude;
}
