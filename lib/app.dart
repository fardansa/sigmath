import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'services/app_session.dart';
import 'services/http_sigmath_service.dart';
import 'services/sigmath_api_service.dart';
import 'services/simulated_sigmath_service.dart';
import 'screens/home_screen.dart';

class SigmathApp extends StatelessWidget {
  const SigmathApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppSession()),
        Provider<SigmathApiService>(
          create: (_) {
            const base = String.fromEnvironment('SIGMATH_BASE_URL');
            return base.isEmpty
                ? SimulatedSigmathService()
                : HttpSigmathService(base);
          },
          dispose: (_, service) {
            if (service is HttpSigmathService) service.close();
          },
        ),
      ],
      child: MaterialApp(
        title: 'sigmath',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        locale: const Locale('id'),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('id')],
        home: const HomeScreen(),
      ),
    );
  }
}
