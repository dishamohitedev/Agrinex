class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://beej2-bazaar.vercel.app/api',
  );

  static const String appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'dev',
  );

  static const String sentryDsn = String.fromEnvironment(
    'SENTRY_DSN',
    defaultValue: '',
  );

  static const String nominatimReverseBaseUrl =
      'https://nominatim.openstreetmap.org/reverse';

  static const String defaultTutorialVideoUrl = 'https://www.youtube.com';

  static const List<String> soilTypes = [
    'Black',
    'Alluvial',
    'Red',
    'Loamy',
    'Clayey',
    'Sandy',
  ];

  static const List<String> areaUnits = ['acre', 'hectare', 'bigha', 'guntha'];

  static const List<String> waterSources = [
    'Borewell',
    'Open Well',
    'Canal',
    'Farm Pond',
    'Rain-fed',
  ];

  static const List<String> irrigationMethods = [
    'Drip',
    'Sprinkler',
    'Flood',
    'Rain-fed',
  ];
}
