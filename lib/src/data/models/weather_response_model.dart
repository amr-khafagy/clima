import '../../domain/models/weather.dart';

/// Open-Meteo forecast response after validating its JSON structure.
class WeatherResponseModel {
  const WeatherResponseModel({
    required this.temperature,
    required this.feelsLike,
    required this.humidity,
    required this.windSpeed,
    required this.code,
    required this.updatedAt,
    required this.forecast,
    required this.hourlyForecast,
  });

  final double temperature;
  final double feelsLike;
  final int humidity;
  final double windSpeed;
  final int code;
  final DateTime updatedAt;
  final List<ForecastDayModel> forecast;
  final List<HourlyForecastModel> hourlyForecast;

  factory WeatherResponseModel.fromJson(Object? json) {
    final body = _readObject(json, 'weather response');
    final current = _readObject(body['current'], 'current weather');
    final daily = _readObject(body['daily'], 'daily forecast');
    final dates = _readList(daily['time'], 'forecast dates');
    final codes = _readList(daily['weather_code'], 'forecast codes');
    final highs = _readList(daily['temperature_2m_max'], 'forecast highs');
    final lows = _readList(daily['temperature_2m_min'], 'forecast lows');
    final rain = _readList(
      daily['precipitation_probability_max'],
      'precipitation probabilities',
    );
    final hourly = _readObject(body['hourly'], 'hourly forecast');
    final hourlyTimes = _readList(hourly['time'], 'hourly forecast times');
    final hourlyTemperatures = _readList(
      hourly['temperature_2m'],
      'hourly temperatures',
    );
    final hourlyCodes = _readList(
      hourly['weather_code'],
      'hourly weather codes',
    );
    final hourlyPrecipitation = _readList(
      hourly['precipitation_probability'],
      'hourly precipitation probabilities',
    );
    if (hourlyTimes.isEmpty ||
        hourlyTimes.length > 48 ||
        hourlyTemperatures.length != hourlyTimes.length ||
        hourlyCodes.length != hourlyTimes.length ||
        hourlyPrecipitation.length != hourlyTimes.length) {
      _invalid('hourly forecast arrays');
    }
    if (dates.isEmpty ||
        dates.length > 7 ||
        codes.length != dates.length ||
        highs.length != dates.length ||
        lows.length != dates.length ||
        rain.length != dates.length) {
      _invalid('forecast arrays');
    }

    return WeatherResponseModel(
      temperature: _readNumber(current['temperature_2m'], 'temperature'),
      feelsLike: _readNumber(
        current['apparent_temperature'],
        'feels-like temperature',
      ),
      humidity: _readBoundedInt(
        current['relative_humidity_2m'],
        'humidity',
        min: 0,
        max: 100,
      ),
      windSpeed: _readNonNegativeNumber(
        current['wind_speed_10m'],
        'wind speed',
      ),
      code: _readBoundedInt(
        current['weather_code'],
        'weather code',
        min: 0,
        max: 99,
      ),
      updatedAt: _readDateTime(current['time'], 'observation time'),
      forecast: List<ForecastDayModel>.generate(dates.length, (index) {
        final max = _readNumber(highs[index], 'daily high');
        final min = _readNumber(lows[index], 'daily low');
        if (max < min) _invalid('daily temperatures');
        return ForecastDayModel(
          date: _readDateTime(dates[index], 'forecast date'),
          code: _readBoundedInt(
            codes[index],
            'forecast weather code',
            min: 0,
            max: 99,
          ),
          max: max,
          min: min,
          precipitation: _readBoundedInt(
            rain[index],
            'precipitation probability',
            min: 0,
            max: 100,
          ),
        );
      }, growable: false),
      hourlyForecast: List<HourlyForecastModel>.generate(
        hourlyTimes.length,
        (index) => HourlyForecastModel(
          time: _readDateTime(hourlyTimes[index], 'hourly forecast time'),
          temperature: _readNumber(
            hourlyTemperatures[index],
            'hourly temperature',
          ),
          code: _readBoundedInt(
            hourlyCodes[index],
            'hourly weather code',
            min: 0,
            max: 99,
          ),
          precipitationProbability: _readBoundedInt(
            hourlyPrecipitation[index],
            'hourly precipitation probability',
            min: 0,
            max: 100,
          ),
        ),
        growable: false,
      ),
    );
  }

  WeatherSnapshot toDomain(City city) => WeatherSnapshot(
    city: city,
    temperature: temperature,
    feelsLike: feelsLike,
    humidity: humidity,
    windSpeed: windSpeed,
    code: code,
    updatedAt: updatedAt,
    forecast: forecast.map((day) => day.toDomain()).toList(growable: false),
    hourlyForecast: hourlyForecast
        .map((hour) => hour.toDomain())
        .toList(growable: false),
  );
}

class ForecastDayModel {
  const ForecastDayModel({
    required this.date,
    required this.code,
    required this.max,
    required this.min,
    required this.precipitation,
  });

  final DateTime date;
  final int code;
  final double max;
  final double min;
  final int precipitation;

  ForecastDay toDomain() => ForecastDay(
    date: date,
    code: code,
    max: max,
    min: min,
    precipitation: precipitation,
  );
}

class HourlyForecastModel {
  const HourlyForecastModel({
    required this.time,
    required this.temperature,
    required this.code,
    required this.precipitationProbability,
  });

  final DateTime time;
  final double temperature;
  final int code;
  final int precipitationProbability;

  HourlyForecast toDomain() => HourlyForecast(
    time: time,
    temperature: temperature,
    code: code,
    precipitationProbability: precipitationProbability,
  );
}

Map<String, dynamic> _readObject(Object? value, String field) {
  if (value is! Map || value.keys.any((key) => key is! String)) {
    _invalid(field);
  }
  return Map<String, dynamic>.from(value);
}

List<Object?> _readList(Object? value, String field) {
  if (value is! List) _invalid(field);
  return List<Object?>.from(value);
}

double _readNumber(Object? value, String field) {
  if (value is! num || !value.isFinite) _invalid(field);
  return value.toDouble();
}

double _readNonNegativeNumber(Object? value, String field) {
  final number = _readNumber(value, field);
  if (number < 0) _invalid(field);
  return number;
}

int _readBoundedInt(
  Object? value,
  String field, {
  required int min,
  required int max,
}) {
  final number = _readNumber(value, field);
  if (number != number.roundToDouble() || number < min || number > max) {
    _invalid(field);
  }
  return number.toInt();
}

DateTime _readDateTime(Object? value, String field) {
  if (value is! String || value.trim().isEmpty) _invalid(field);
  try {
    return DateTime.parse(value);
  } on FormatException {
    _invalid(field);
  }
}

Never _invalid(String field) =>
    throw FormatException('Invalid or missing API field: $field.');
