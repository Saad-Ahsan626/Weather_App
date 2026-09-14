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

  static const String onboard2Title = 'Weather Where You Are';
  static const String onboard2Body =
      'Automatic conditions for your exact location, with hour-by-hour and '
      '3-day forecasts.';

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
  static const String weeklyForecast = '3-Day Forecast';
  static const String outdoorLabel = 'OUTDOOR';
  static const String indoorLabel = 'INDOOR';
  static const String indoorEstimateLabel = 'ESTIMATED INDOOR';
  static const String genericError = 'Oops! Something went wrong.';
  static const String weatherUnavailable = 'Weather unavailable';
  // Shown on the sheet when the weather is the offline cache, e.g.
  // "Updated 3h ago".
  static String updatedAgo(String age) => 'Updated $age';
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
      'No saved cities yet.\nTap + on the home screen to add one.';
  static const String savedCityLoadFailed = 'Couldn\'t load. Tap to retry.';
  static const String undoAction = 'Undo';
  static String savedCityRemoved(String city) => 'Removed $city';

  // Search screen
  static const String searchTitle = 'Weather';
  static const String searchHint = 'Search for a city or airport';
  static const String searchEmptyHint =
      'Search for a city to add it\nto your saved cities.';
  static const String searchNoResults = 'No matching cities found.';

  // Add-city mode toggle + map picker
  static const String pickModeSearch = 'Search';
  static const String pickModeMap = 'Map';
  static const String mapSearchHint = 'Search for a place';
  static const String mapPinHint = 'Move the map to position the pin';
  static const String mapUseLocation = 'Use this location';
  static const String mapUnavailable =
      'The map isn\'t available right now.\nUse Search to add a city instead.';

  // Location gate (between splash/onboarding and the room screen)
  static const String gateLoading = 'Getting your local weather…';

  // Location-permission prompt dialog shown by the gate. It re-asks instead of
  // stranding the user on an error screen, and proceeds once access is granted.
  static const String gatePermissionTitle = 'Location Permission Required';
  static const String gatePermissionMessage =
      'You have to enable location permission to get your room temperature and '
      'weather details. Please grant access to continue.';
  static const String gateBlockedTitle = 'Enable Location in Settings';
  static const String gateBlockedMessage =
      'Location permission is now blocked, so the system prompt can no longer '
      'appear. Please open the app settings and allow location permission to '
      'continue.';
  static const String gateServicesTitle = 'Location Is Off';
  static const String gateServicesMessage =
      'Turn on location services to continue.';
  static const String actionGrantAccess = 'Grant Access';
  static const String actionOpenLocationServices = 'Open Location Settings';
  static const String unitCelsius = 'Celsius (°C)';
  static const String unitFahrenheit = 'Fahrenheit (°F)';

  // Tooltips
  static const String tooltipHome = 'Return to Original Location';
  static const String tooltipSavedCities = 'View Saved Cities';
  static const String tooltipAddCity = 'Search and add a city';
  static const String tooltipSettings = 'Settings';

  // Settings drawer
  static const String settingsTitle = 'Settings';
  static const String drawerSectionPreferences = 'PREFERENCES';
  static const String drawerSectionGeneral = 'GENERAL';
  static const String drawerTemperatureUnit = 'Temperature Unit';
  static const String drawerRecalculate = 'Recalculate Indoor Temp';
  static const String drawerRecalculateSubtitle =
      'Estimate again for the current city';
  static const String drawerRateApp = 'Rate App';
  static const String drawerRateAppSubtitle = 'Enjoying it? Leave a rating';
  static const String drawerShareApp = 'Share App';
  static const String drawerShareAppSubtitle = 'Tell a friend about Room Temp';
  static const String drawerAbout = 'About';
  static const String drawerAboutSubtitle = 'Version, credits and info';
  static const String drawerAppIcon = 'App Icon';
  static const String drawerAppIconSubtitle = 'Change the home-screen icon';

  // App-icon picker
  static const String appIconSheetTitle = 'Choose App Icon';
  static const String appIconSheetSubtitle =
      'Pick the icon shown on your home screen.';
  static const String appIconDefaultBadge = 'Default';
  static const String appIconConfirmTitle = 'Change app icon?';
  static const String appIconConfirmMessage =
      'Room Temp will briefly close and reopen so the app icon can update.';
  static const String appIconActionChange = 'Change';
  static const String appIconFailed = 'Couldn\'t change the app icon.';
  static const String drawerPrivacy = 'Privacy Policy';
  static const String drawerPrivacySubtitle = 'What data the app uses';
  static const String privacyLoadFailed =
      'The privacy policy couldn\'t be loaded.';

  static const String shareAppMessage =
      'Check out Room Temp — live local weather plus a smart estimate of the '
      'temperature inside any room. Give it a try!';
  static const String weatherNotReady =
      'Weather isn\'t ready yet. Please try again in a moment.';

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
  static const String actionRefresh = 'Refresh';
  static const String actionRetry = 'Try Again';
  static const String actionCancel = 'Cancel';
  static const String actionOpenSettings = 'Open Settings';
  static const String actionOpenLocationSettings = 'Open Location Settings';
}
