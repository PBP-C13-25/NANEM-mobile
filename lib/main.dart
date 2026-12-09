import 'package:material_ui/material_ui.dart';

import 'app/routes.dart';
import 'core/theme/app_theme.dart';

void main() {
  runApp(const NanemApp());
}

class NanemApp extends StatelessWidget {
  const NanemApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NANEM',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        overscroll: false,
      ),
      initialRoute: Routes.splash,
      onGenerateRoute: Routes.onGenerateRoute,
      // Di Chrome, tombol refresh membuka ulang alamat terakhir (mis.
      // /#/history/detail) TANPA arguments. Selalu mulai dari splash saja.
      onGenerateInitialRoutes: Routes.onGenerateInitialRoutes,
    );
  }
}
