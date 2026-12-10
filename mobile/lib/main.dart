import 'dart:async';

import 'package:flutter/material.dart';
import 'package:beej2bazaar_mobile/l10n/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/router/app_router.dart';
import 'data/repositories/auth_controller.dart';
import 'data/repositories/offline_sync_repository.dart';
import 'data/services/api_client.dart';
import 'data/services/local_notification_helper.dart';
import 'data/services/secure_token_storage.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/features/assistant/assistant_chat_sheet.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final tokenStorage = SecureTokenStorage();
  final apiClient = ApiClient(tokenStorage: tokenStorage);
  final authController =
      AuthController(apiClient: apiClient, tokenStorage: tokenStorage);
  final syncRepo = OfflineSyncRepository(apiClient: apiClient);

  runApp(
    MultiProvider(
      providers: [
        Provider.value(value: tokenStorage),
        Provider.value(value: apiClient),
        ChangeNotifierProvider.value(value: authController),
        ChangeNotifierProvider.value(value: syncRepo),
      ],
      child: AgrinexApp(authController: authController),
    ),
  );

  unawaited(authController.initialize());
  unawaited(LocalNotificationHelper.init());
  syncRepo.startConnectivityListener();
}

class AgrinexApp extends StatefulWidget {
  const AgrinexApp({super.key, required this.authController});
  final AuthController authController;

  @override
  State<AgrinexApp> createState() => _AgrinexAppState();
}

class _AgrinexAppState extends State<AgrinexApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = buildAppRouter(widget.authController);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final localeCode = auth.localeCode;
    final showAssistant =
        auth.user != null && auth.user!.isProfileComplete && !auth.isLoading;

    return MaterialApp.router(
      title: 'Agrinex',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      locale: Locale(localeCode),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'),
        Locale('hi'),
        Locale('mr'),
      ],
      routerConfig: _router,
      builder: (context, child) {
        return AnimatedBuilder(
          animation: _router.routerDelegate,
          builder: (context, _) {
            final currentPath =
                _router.routerDelegate.currentConfiguration.uri.path;
            final hasBottomBar = const {
              '/today',
              '/farm',
              '/crops',
              '/money',
              '/more'
            }.contains(currentPath);
            return Stack(
              children: [
                if (child != null) child,
                if (showAssistant)
                  Positioned(
                    left: 16,
                    bottom: hasBottomBar ? 92 : 20,
                    child: Material(
                      color: Colors.transparent,
                      child: FloatingActionButton.small(
                        heroTag: 'global_ai_assistant_fab',
                        backgroundColor: AppTheme.emerald,
                        foregroundColor: AppTheme.pureWhite,
                        tooltip: 'Agrinex AI Assistant',
                        onPressed: () {
                          final navCtx = _router
                              .routerDelegate.navigatorKey.currentContext;
                          if (navCtx == null) return;
                          showModalBottomSheet<void>(
                            context: navCtx,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (_) => AssistantChatSheet(
                              currentRoute: currentPath,
                              onNavigate: (route) => _router.push(route),
                            ),
                          );
                        },
                        child: const Icon(Icons.smart_toy_outlined),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
