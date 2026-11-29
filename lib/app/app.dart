import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/ui/ui.dart';
import '../features/auth/application/auth_controller.dart';
import '../features/auth/presentation/auth_widgets.dart' show AppMark;
import '../l10n/generated/app_localizations.dart';
import 'router.dart';
import 'warm_up.dart';

/// The splash stays at least this long on a cold start. Without it a returning
/// user goes straight from the phone's launch window to Home, and on phones
/// that draw that window plain (seen on MIUI) no splash is ever visible.
final splashHoldProvider = FutureProvider<void>((ref) async {
  // Counted from when the splash is actually on screen: on a slow start the
  // first frame can take longer than the whole hold.
  await WidgetsBinding.instance.waitUntilFirstFrameRasterized;
  await Future<void>.delayed(const Duration(milliseconds: 1200));
});

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final locale = ref.watch(localeProvider);
    final restoring = ref.watch(authControllerProvider).isLoading;
    // Home's data loads behind the splash (see warmUpProvider).
    final showSplash = ref.watch(splashHoldProvider).isLoading || restoring;
    final textSize = ref.watch(textSizeProvider);
    ref.watch(warmUpProvider);

    return MaterialApp.router(
      onGenerateTitle: (ctx) => AppLocalizations.of(ctx).appName,
      routerConfig: router,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.light(),
      scrollBehavior: const _WeightyScroll(),
      builder: (context, child) {
        // The in-app text size multiplies the phone's own setting.
        final media = MediaQuery.of(context);
        final systemScale = media.textScaler.scale(100) / 100;
        // The status bar gets its own solid band, and everything below starts
        // after it, so no header ever sits under the clock and battery icons.
        final inset = media.padding.top;
        // The splash fills the whole screen, so its mark sits exactly where the
        // native launch screen drew it.
        if (showSplash) return const _Splash();
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
          child: Column(children: [
            Container(height: inset, color: AppColors.primaryDeep),
            Expanded(
              child: MediaQuery(
                data: media.copyWith(
                  textScaler: TextScaler.linear(systemScale * textSize.factor),
                  padding: media.padding.copyWith(top: 0),
                  viewPadding: media.viewPadding.copyWith(top: 0),
                ),
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ]),
        );
      },
    );
  }
}

/// Shown briefly on every cold start, and for as long as the session takes to be
/// restored from the server when nothing is remembered yet. It matches the native launch screen (same colour, same mark
/// in the same place), so the hand-over is invisible, and adds a loading
/// indicator below the mark.
class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    const mark = 150.0; // As drawn on the native launch screen (see pubspec.yaml).
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: AppColors.primaryDeep,
        child: Stack(fit: StackFit.expand, alignment: Alignment.center, children: [
          Center(child: AppMark(size: mark)),
          Positioned(
            top: MediaQuery.sizeOf(context).height / 2 + mark / 2 + 44,
            child: const DotsLoader(color: Colors.white),
          ),
        ]),
      ),
    );
  }
}

/// The same firm, no-bounce scrolling on every screen and phone.
class _WeightyScroll extends MaterialScrollBehavior {
  const _WeightyScroll();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;
}
