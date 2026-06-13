import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/route_provider.dart';
import 'screens/home_screen.dart';
import 'utils/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  
  runApp(
    ChangeNotifierProvider(
      create: (context) => RouteProvider(),
      child: const RouteWiseApp(),
    ),
  );
}

class RouteWiseApp extends StatelessWidget {
  const RouteWiseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<RouteProvider>(
      builder: (context, provider, child) {
        return MaterialApp(
          title: 'RouteWise',
          debugShowCheckedModeBanner: false,
          
          // Material 3 Custom Themes
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: provider.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          
          home: const HomeScreen(),
        );
      },
    );
  }
}
