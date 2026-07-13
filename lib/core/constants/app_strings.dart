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
  static const String roomTempIntro =
      'Tell us about the space and we\'ll estimate its indoor temperature.';
  static const String outdoorNowLabel = 'OUTDOOR RIGHT NOW';
  static const String roomSizeLabel = 'Room Size';
  static const String roomSizeHint = 'How large is the space?';
  static const String sunlightLabel = 'Sunlight Exposure';
  static const String sunlightHint = 'How much sun reaches it?';
  static const String climateLabel = 'Heating / Cooling';
  static const String climateHint = 'Anything heating or cooling it?';
  static const String targetTempLabel = 'Target temperature';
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

  // Onboarding
  static const String onboardingSkip = 'Skip';
  static const String onboardingNext = 'Next';
  static const String onboardingGetStarted = 'Get Started';
  static const String appName = 'Room Temp';
  static const String onboardHeroHeadline =
      'Everything about the weather\noutside — and the comfort inside.';

  static const String onboard1Title = 'Welcome to\nRoom Temperature';
  static const String onboard1Body =
      'Live, local weather and a smart estimate of how warm it actually feels '
      'inside your room.';

  static const String onboard2Title = 'Weather Where You Are';
  static const String onboard2Body =
      'Automatic conditions for your exact location, with hour-by-hour and '
      '7-day forecasts.';

  static const String onboard3Title = 'Estimate Your Indoor Temp';
  static const String onboard3Body =
      'Set your room size, sunlight and heating or cooling — we model the '
      'temperature inside, not just outside.';

  static const String onboard4Title = 'Details, Cities & Units';
  static const String onboard4Body =
      'Air quality, UV, wind and sunrise graphics. Search and save cities, and '
      'switch between °C and °F anytime.';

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
      'No saved cities yet.\nSearch above to add one!';

  // Search screen
  static const String searchTitle = 'Weather';
  static const String searchHint = 'Search for a city or airport';
  static const String unitCelsius = 'Celsius (°C)';
  static const String unitFahrenheit = 'Fahrenheit (°F)';

  // Tooltips
  static const String tooltipHome = 'Return to Original Location';
  static const String tooltipSavedCities = 'View Saved Cities';
  static const String tooltipAddCity = 'Search and add a city';

  // Error states (titles + messages surfaced by AppException)
  static const String errNetworkTitle = 'No Internet Connection';
  static const String errNetworkMessage =
      'Check your connection and try again.';

  static const String errServerTitle = 'Weather Service Unavailable';
  static const String errServerMessage =
      'The weather service is having trouble right now. Please try again in a moment.';

  static const String errConfigTitle = 'App Not Configured';
  static const String errConfigMessage =
      'The weather service key is missing. Please contact support.';

  static const String errCityNotFoundTitle = 'City Not Found';
  static const String errCityNotFoundMessage =
      "We couldn't find that city. Check the spelling and try again.";

  static const String errLocationOffTitle = 'Location Is Turned Off';
  static const String errLocationOffMessage =
      'Turn on location services to see weather for where you are, or search for a city.';

  static const String errLocationDeniedTitle = 'Location Permission Needed';
  static const String errLocationDeniedMessage =
      'Allow location access to see local weather, or search for a city instead.';

  static const String errLocationBlockedTitle = 'Location Access Blocked';
  static const String errLocationBlockedMessage =
      'Location permission is blocked. Enable it in Settings, or search for a city.';

  static const String errLocationUnavailableTitle = 'Location Unavailable';
  static const String errLocationUnavailableMessage =
      "We couldn't determine your location. Try again, or search for a city.";

  static const String errUnknownTitle = 'Something Went Wrong';
  static const String errUnknownMessage =
      'An unexpected error occurred. Please try again.';

  // Error-state action buttons
  static const String actionRetry = 'Try Again';
  static const String actionOpenSettings = 'Open Settings';
  static const String actionOpenLocationSettings = 'Open Location Settings';
}
