import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_theme.dart';
import '../../core/enums/item_enums.dart';

/// Standard, polished Scaffold for KeepRemind with a subtle atmospheric
/// ambient background gradient in both light and dark themes.
class AppScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final Widget? bottomNavigationBar;
  final bool? resizeToAvoidBottomInset;
  final Key? scaffoldKey;
  final Color? backgroundColor;
  final ItemCategory? category;

  const AppScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.bottomNavigationBar,
    this.resizeToAvoidBottomInset,
    this.scaffoldKey,
    this.backgroundColor,
    this.category,
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemOverlayStyle(context.isDark),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        width: double.infinity,
        height: double.infinity,
        decoration: backgroundColor != null
            ? BoxDecoration(color: backgroundColor)
            : BoxDecoration(
                gradient: category != null
                    ? AppColors.scaffoldGradientForCategory(context, category)
                    : context.scaffoldGradient,
              ),
        child: Scaffold(
          key: scaffoldKey,
          appBar: appBar,
          backgroundColor: Colors.transparent,
          resizeToAvoidBottomInset: resizeToAvoidBottomInset,
          floatingActionButton: floatingActionButton,
          floatingActionButtonLocation: floatingActionButtonLocation,
          bottomNavigationBar: bottomNavigationBar,
          body: body,
        ),
      ),
    );
  }
}
