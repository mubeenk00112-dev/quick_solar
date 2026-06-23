class AppConstants {
  AppConstants._();

  // Collections
  static const String usersCollection = 'users';
  static const String productsCollection = 'products';
  static const String quotationsCollection = 'quotations';
  static const String requestsCollection = 'requests';

  // Storage Paths
  static const String profileImagesPath = 'profile_images';
  static const String productImagesPath = 'product_images';

  // Cloudinary Settings
  static const String cloudinaryCloudName = 'db3yb18rj';
  static const String cloudinaryUploadPreset = 'quick_solar';

  // User Roles
  static const String roleClient = 'client';
  static const String roleVendor = 'vendor';

  // Solar Constants
  static const double solarPeakHoursDefault = 5.0;
  static const double systemLossDefault = 0.2; // 20% system losses
  static const double panelEfficiencyDefault = 0.20; // 20% efficiency
  static const double batteryDodDefault = 0.8; // 80% Depth of Discharge

  // Pakistan Average Sun Hours by Region
  static const Map<String, double> regionSunHours = {
    'Karachi': 6.5,
    'Lahore': 5.5,
    'Islamabad': 5.0,
    'Peshawar': 5.5,
    'Quetta': 7.0,
    'Multan': 6.0,
    'Faisalabad': 5.5,
    'Hyderabad': 6.5,
    'Default': 5.5,
  };

  // Appliances (Watt)
  static const Map<String, double> commonAppliances = {
    'LED Bulb': 10,
    'Fan': 75,
    'Air Conditioner (1 Ton)': 1200,
    'Air Conditioner (1.5 Ton)': 1800,
    'Refrigerator': 150,
    'Washing Machine': 500,
    'Iron': 1000,
    'Microwave': 800,
    'TV (LED 32")': 60,
    'TV (LED 55")': 100,
    'Computer': 200,
    'Laptop': 65,
    'Water Pump (0.5 HP)': 375,
    'Water Pump (1 HP)': 750,
  };

  // Pagination
  static const int pageSize = 10;

  // Timeouts
  static const Duration connectionTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);

  // Animation Durations
  static const Duration shortAnimation = Duration(milliseconds: 200);
  static const Duration mediumAnimation = Duration(milliseconds: 400);
  static const Duration longAnimation = Duration(milliseconds: 600);
}
