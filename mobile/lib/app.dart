import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'core/widgets/notification_banner.dart';
import 'screens/auth/splash_screen.dart';
import 'services/app_state.dart';

class VisaAssistApp extends StatelessWidget {
  const VisaAssistApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState(),
      child: MaterialApp(
        title: 'Visa Assist',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme(),
        builder: (context, child) {
          return RealTimeNotificationOverlay(
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: const SplashScreen(),
      ),
    );
  }
}
