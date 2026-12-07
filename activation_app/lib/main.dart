import 'package:material_ui/material_ui.dart';

import 'src/activation_screen.dart';
import 'src/key_vault.dart';
import 'src/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ActivationApp());
}

/// برنامج صاحب بسيط: بيحوّل كود الجهاز لكود تفعيل، أوفلاين على الموبايل.
class ActivationApp extends StatelessWidget {
  const ActivationApp({super.key, this.vault});

  /// بتتحدد في التستات بمفتاح معروف. في البرنامج بتفضل فاضية.
  final KeyVault? vault;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'أكواد التفعيل',
      debugShowCheckedModeBanner: false,
      theme: buildActivationTheme(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: ActivationScreen(vault: vault ?? SecureKeyVault()),
    );
  }
}
