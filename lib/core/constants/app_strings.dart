/// All user-facing copy lives here so it can be reviewed, reused, and later
/// localized from a single place instead of being hard-coded across widgets.
class AppStrings {
  AppStrings._();

  // Splash
  static const String appNameLine1 = 'Room';
  static const String appNameLine2 = 'Temperature';
  static const String appNameLine3 = 'App';
  static const String appTagline = 'Live. Local. Comfortable.';

  // Room temperature screen
  static const String roomTempTitle = 'Room Temperature Calculator';
  static const String roomSizeLabel = 'Room Size';
  static const String sunlightLabel = 'Sunlight Exposure';
  static const String climateLabel = 'Heating/Cooling';
  static const String calculateButton = 'Calculate Indoor Temp';
  static const String turnedOnPrompt = 'When was it turned on?';
  static const String selectStartTime = 'Select Start Time';

  // Choice options (must match the labels parsed in room_thermal_model.dart).
  static const List<String> roomSizes = ['Small', 'Medium', 'Large'];
  static const List<String> sunlightOptions = ['Direct Sun', 'Shaded', 'Night'];
  static const List<String> climateOptions = [
    'Air Conditioner',
    'Heater',
    'None',
  ];

  // Home screen
  static const String hourlyForecast = 'Hourly Forecast';
  static const String weeklyForecast = 'Weekly Forecast';
  static const String outdoorLabel = 'OUTDOOR';
  static const String indoorLabel = 'INDOOR';
  static const String genericError = 'Oops! Something went wrong.';
  static const String retry = 'Retry';

  // Add-city sheet
  static const String addCityTitle = 'Add New City';
  static const String cityHint = 'Enter city name';
  static const String searchAndSave = 'Search & Save';
  static const String emptyCityError = 'Please enter a city name.';
  static const String invalidCityError = 'Please enter a valid city name.';
  static const String cityNotFoundError = 'City not found. Please try again.';

  // Saved cities screen
  static const String savedCitiesTitle = 'Saved Cities';
  static const String noSavedCities =
      'No saved cities yet.\nTap + on the Home Screen to add one!';

  // Tooltips
  static const String tooltipHome = 'Return to Original Location';
  static const String tooltipSavedCities = 'View Saved Cities';
}
