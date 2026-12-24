import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_model.dart';
import '../screens/menu_screen.dart';
import '../screens/item_screen.dart';
import '../screens/cart_screen.dart';
import '../screens/confirmation_screen.dart';
import 'mode_feedback.dart';
import 'primary_action.dart';
import 'system_scaler.dart';
import '../app_theme.dart';

class AdaptiveScreen extends StatelessWidget {
  const AdaptiveScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final a = context.watch<AppModel>(), t = a.tokens;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final base = Theme.of(context);
    final body = [
      const MenuScreen(),
      const ItemScreen(),
      const CartScreen(),
      const ConfirmationScreen(),
    ][a.page.index];
    return Theme(
      data: t.highContrast ? AppTheme.light(highContrast: true) : base,
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: SystemScaler(
            MediaQuery.textScalerOf(context),
            t.fontScale,
          ),
        ),
        child: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop &&
                a.page != AppPage.menu &&
                a.page != AppPage.confirmation) {
              a.enter(AppPage.menu);
            }
          },
          child: Scaffold(
            // Scaffold positions snackbars above this footer automatically.
            bottomNavigationBar: keyboardOpen
                ? null
                : const SafeArea(top: false, child: PrimaryAction()),
            body: SafeArea(
              child: Stack(
                children: [
                  Column(
                    children: [
                      if (!keyboardOpen) const ScreenHeader(),
                      Expanded(
                        child: SingleChildScrollView(
                          key: PageStorageKey(a.page.name),
                          padding: EdgeInsets.all(t.spacing),
                          child: AnimatedSwitcher(
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : a.cfg.ms('layoutAnimMs'),
                            child: SizedBox(
                              key: ValueKey(
                                '${a.page.name}.${a.adapt.mode.name}',
                              ),
                              width: double.infinity,
                              child: body,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
