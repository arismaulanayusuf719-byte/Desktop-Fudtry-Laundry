import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/api.dart';
import 'core/theme.dart';
import 'data/app_state.dart';
import 'router.dart';
import '../widgets/common.dart';
import '../pages/halaman_data.dart';

void main() {
  runApp(ChangeNotifierProvider(create: (_) => AppState(), child: const FudtryApp()));
}

class FudtryApp extends StatefulWidget {
  const FudtryApp({super.key});
  @override
  State<FudtryApp> createState() => _FudtryAppState();
}

class _FudtryAppState extends State<FudtryApp> {
  late final _router = buildRouter(context.read<AppState>());

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'Fudtry Laundry',
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: messengerKey,
        theme: buildTheme(),
        routerConfig: _router,
      );
}
