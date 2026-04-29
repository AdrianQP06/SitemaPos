import 'package:flutter/material.dart';

import '../../core/config/index.dart';
import 'sync_status_badge.dart';

/// Layout de página basado en el diseño de count_page (DSIMCAF).
/// Proporciona fondo, header con botón de retroceso opcional y título.
class PageLayout extends StatelessWidget {
  final String title;
  final Widget child;
  final bool showBackButton;
  final VoidCallback? onBack;
  final Widget? floatingActionButton;
  final Color? backgroundColor;
  final List<Widget>? actions;
  /// Widget opcional que se muestra debajo del título, en la misma zona del header.
  final Widget? headerBottom;

  const PageLayout({
    super.key,
    required this.title,
    required this.child,
    this.showBackButton = true,
    this.onBack,
    this.floatingActionButton,
    this.backgroundColor,
    this.actions,
    this.headerBottom,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: RepaintBoundary(
        child: Container(
          padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
          decoration: BoxDecoration(
            image: DecorationImage(
              image: const AssetImage('lib/core/assets/img/fondo2.png'),
              fit: BoxFit.cover,
            ),
          ),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSizes.responsivePadding(context),
                AppSizes.responsivePadding(context),
                AppSizes.responsivePadding(context),
                AppSizes.gapTiny(context),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      if (showBackButton) ...[
                        IconButton(
                          onPressed: onBack ?? () => Navigator.of(context).pop(),
                          icon: Icon(
                            Icons.arrow_back_ios_new_outlined,
                            size: AppSizes.responsiveSize(
                              context,
                              small: AppSizes.iconSmall(context),
                              medium: AppSizes.iconMedium(context),
                              large: AppSizes.iconLarge(context),
                              extraLarge:
                                  AppSizes.iconExtraLarge(context),
                            ),
                            color: AppColors.headerIcon,
                          ),
                        ),
                        SizedBox(width: AppSizes.gapSmall(context)),
                      ],
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: AppSizes.responsiveSize(
                              context,
                              small: AppSizes.fontSizeSmallTitle(context) / 1.2,
                              medium: AppSizes.fontSizeMediumTitle(context) / 1.2,
                              large: AppSizes.fontSizeLargeTitle(context) / 1.2,
                              extraLarge:
                                  AppSizes.fontSizeExtraLargeTitle(context) / 1.2,
                            ),
                            fontWeight: FontWeight.bold,
                            color: AppColors.headerIcon,
                          ),
                        ),
                      ),
                      if (actions != null) ...actions!,
                      const SyncStatusBadge(),
                    ],
                  ),
                  if (headerBottom != null) ...[
                    SizedBox(height: AppSizes.gapTiny(context)),
                    headerBottom!,
                  ],
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
        ),
      ),
      floatingActionButton: floatingActionButton,
    );
  }
}
