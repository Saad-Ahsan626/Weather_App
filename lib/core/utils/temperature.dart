/// Temperature unit the UI displays values in. All weather/model values are
/// stored in Celsius internally and converted only at display time.
enum TempUnit {
  celsius('°C'),
  fahrenheit('°F');

  const TempUnit(this.label);

  /// Short label for toggles, e.g. "°C".
  final String label;
}

/// Converts a Celsius value to Fahrenheit.
double celsiusToFahrenheit(double celsius) => celsius * 9 / 5 + 32;

/// Converts a Celsius value into [unit].
double convertFromCelsius(double celsius, TempUnit unit) =>
    unit == TempUnit.fahrenheit ? celsiusToFahrenheit(celsius) : celsius;

/// Formats a Celsius value in [unit] as a rounded string. By default it appends
/// the degree symbol (e.g. "24°"); pass [degreeSymbol] = false for a bare number.
String formatTemp(double celsius, TempUnit unit, {bool degreeSymbol = true}) {
  final rounded = convertFromCelsius(celsius, unit).round();
  return degreeSymbol ? '$rounded°' : '$rounded';
}
