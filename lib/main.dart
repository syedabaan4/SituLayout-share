import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app_model.dart';
import 'ui/study/flow.dart';
import 'ui/app_lifecycle.dart';
import 'ui/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final app = AppModel();
  await app.cfg.load();
  await app.startServices();
  runApp(SituLayoutApp(model: app));
}

class SituLayoutApp extends StatelessWidget {
  const SituLayoutApp({super.key, this.model});
  final AppModel? model;
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider<AppModel>(
    create: (_) => model ?? AppModel(),
    child: MaterialApp(
      title: 'SituLayout',
      builder: (context, child) => AppLifecycle(child: child!),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const StudyHost(),
    ),
  );
}
