import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:weather_app/core/theme/app_theme.dart';
import 'package:weather_app/core/utils/routes.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Draw behind the status and navigation bars so the app's full-bleed
  // backgrounds reach the very edges of the screen.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  try {
    await dotenv.load(fileName: ".env");
  } catch (_) {}
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      initialRoute: RoutesName.initial,
      onGenerateRoute: Routes.generateRoute,
    );
  }
}
