import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/constants/app_theme.dart';
import 'core/router/app_router.dart';
import 'firebase_options.dart';

// Ye hamari app ka starting point (Main Function) hai
void main() async {
  // Flutter engine ko initialize karne ke liye zaroori hai is se pehle ke hum koi platform channel use karein
  WidgetsFlutterBinding.ensureInitialized();
  
  // Firebase backend ko app ke sath connect / initialize kar raha hai
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  
  // App ko sirf portrait (seedha) mode mein chalne ke liye fix kar diya hai (landscape mode band hai)
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  
  // Mobile ke upar wali bar (status bar jahan battery, time hota hai) ko transparent (baghair color) kar diya aur icons dark kar diye
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  
  // App ko run karna, 'ProviderScope' is liye use kiya taake hum poori app mein Riverpod (state management) use kar sakein
  runApp(const ProviderScope(child: SolarPlannerApp()));
}

// Ye hamari main app ki widget hai
class SolarPlannerApp extends ConsumerWidget {
  const SolarPlannerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // App ki screens kahan navigate hongi, uska router yahan se fetch kar rahe hain
    final router = ref.watch(appRouterProvider);
    
    // MaterialApp.router is liye use hota hai kyunke hum navigation ke liye 'GoRouter' ka istemal kar rahe hain
    return MaterialApp.router(
      title: 'Solar Planner',
      debugShowCheckedModeBanner: false, // App ke upper right corner se 'Debug' ka banner hatane ke liye
      
      // App ke colors aur theme yahan apply ho rahe hain
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light, // Abhi app hamesha light mode mein open hogi
      
      routerConfig: router, // Screens ki aapas mein linking (Router) assign kar diya
    );
  }
}
