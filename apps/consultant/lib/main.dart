import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/services/local_storage.dart';
import 'core/network/api_client.dart';
import 'core/theme/consultant_theme.dart';
import 'features/auth/state/auth_notifier.dart';
import 'features/triage/state/triage_notifier.dart';
import 'features/auth/screens/language_selection_screen.dart';
import 'features/home/main_navigation_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storage = await LocalStorage.create();
  final apiClient = ConsultantApiClient(storage);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthNotifier(apiClient: apiClient, storage: storage)),
        ChangeNotifierProvider(create: (_) => TriageNotifier(apiClient: apiClient)),
      ],
      child: BajbaLkarConsultantApp(storage: storage),
    ),
  );
}

class BajbaLkarConsultantApp extends StatelessWidget {
  final LocalStorage storage;
  const BajbaLkarConsultantApp({super.key, required this.storage});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'बजबळकर रोपवाटिका & कन्सल्टन्सी',
      debugShowCheckedModeBanner: false,
      theme: ConsultantTheme.lightTheme,
      darkTheme: ConsultantTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: storage.isAuthenticated
          ? const MainNavigationScreen()
          : const LanguageSelectionScreen(),
    );
  }
}
