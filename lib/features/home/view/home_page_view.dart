import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:salhly/configs/app_colors.dart';
import 'package:salhly/features/home/controller/home_controller.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';

import '../../../app.dart';
import '../widgets/home_view_body.dart';
import '../widgets/seasonal_occasion_widgets.dart';

class HomePageView extends StatefulWidget {
  const HomePageView({super.key});

  @override
  State<HomePageView> createState() => _HomePageViewState();
}

class _HomePageViewState extends State<HomePageView> {
  final controller = Get.put(HomeController());
  final GlobalKey<State> logoKey = GlobalKey();
  double _scrollOffset = 0.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.initializeHome();
      _showOnboardingTooltip();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  void _showOnboardingTooltip() {
    bool isJustLoggedIn = App.prefs.getBool('just_logged_in') ?? false;
    bool shouldShowLogoTooltip = App.prefs.getBool('show_logo_tooltip') ?? true;
    if (isJustLoggedIn || shouldShowLogoTooltip) {
      if (isJustLoggedIn) {
        App.prefs.setBool('just_logged_in', false);
      }

      Future.delayed(Duration(milliseconds: 800), () {
        if (mounted) {
          List<TargetFocus> targets = [
            TargetFocus(
              identify: 'logo',
              keyTarget: logoKey,
              alignSkip: Alignment.topLeft,
              enableOverlayTab: true,
              shape: ShapeLightFocus.Circle,
              contents: [
                TargetContent(
                  align: ContentAlign.bottom,
                  builder: (context, controller) {
                    return Container(
                      color: Colors.transparent,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'يمكنك الضغط هنا',
                            style: GoogleFonts.cairo(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'لمعرفة معلومات عن التطبيق',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.cairo(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 14,
                            ),
                          ),
                          SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () {
                              App.prefs.setBool('show_logo_tooltip', false);
                              controller.next();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: Text(
                              'فهمت',
                              style: GoogleFonts.cairo(
                                color: AppColors.four,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ];
          TutorialCoachMark(
            targets: targets,
            colorShadow: Colors.black87,
            hideSkip: false,
            onFinish: () {
              App.prefs.setBool('show_logo_tooltip', false);
            },
            onClickTarget: (target) {},
            onSkip: () {
              return true;
            },
          ).show(context: context);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          SystemNavigator.pop();
        }
      },
      child: GetBuilder<HomeController>(
        builder: (homeCtrl) {
          final occasion = OccasionConfig.fromAppearance(
            title: homeCtrl.goldenTitle,
            desc: homeCtrl.goldenDesc,
            imageUrl: homeCtrl.fullGoldenImage,
          );

          final topHeaderHeight = MediaQuery.of(context).size.height * 0.37;
          // Smooth Parallax: Moves up at 60% scroll speed, and fades out cleanly
          final double parallaxOffset = -(_scrollOffset * 0.65).clamp(0.0, topHeaderHeight + 20);
          final double topOpacity = (1.0 - (_scrollOffset / (topHeaderHeight * 0.75))).clamp(0.0, 1.0);

          return Stack(
            children: [
              Positioned.fill(child: Container(color: Colors.white)),
              Positioned(
                top: parallaxOffset,
                left: 0,
                right: 0,
                height: topHeaderHeight,
                child: Opacity(
                  opacity: topOpacity,
                  child: Stack(
                    children: [
                      if (homeCtrl.appTopBackground.isNotEmpty)
                        Positioned.fill(
                          child: CachedNetworkImage(
                            imageUrl: homeCtrl.appTopBackground,
                            cacheKey: homeCtrl.appTopBackground,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                            fadeInDuration: const Duration(milliseconds: 150),
                            fadeOutDuration: const Duration(milliseconds: 150),
                            useOldImageOnUrlChange: true,
                            placeholder: (context, url) =>
                                Container(color: Colors.blue.withValues(alpha: 0.2)),
                            errorWidget: (context, url, error) => Container(
                              color: Colors.blue.withValues(alpha: 0.2),
                              child: Center(
                                child: Icon(
                                  Icons.broken_image,
                                  size: 40,
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                            ),
                          ),
                        ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: homeCtrl.appTopBackground.isNotEmpty
                                ? [
                                    Colors.blue.withValues(alpha: 0.72),
                                    Colors.blue.withValues(alpha: 0.16),
                                    Colors.white,
                                  ]
                                : [
                                    Colors.blue,
                                    Colors.blue.withValues(alpha: 0.25),
                                    Colors.white,
                                  ],
                            stops: const [0.0, 0.6, 1.0],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (homeCtrl.appBottomBackground.isNotEmpty)
                Positioned(
                  top: topHeaderHeight,
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: CachedNetworkImage(
                    imageUrl: homeCtrl.appBottomBackground,
                    cacheKey: homeCtrl.appBottomBackground,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    fadeInDuration: const Duration(milliseconds: 150),
                    fadeOutDuration: const Duration(milliseconds: 150),
                    useOldImageOnUrlChange: true,
                    placeholder: (context, url) => Container(color: Colors.white),
                    errorWidget: (context, url, error) => Container(
                      color: Colors.white,
                      child: Center(
                        child: Icon(
                          Icons.broken_image,
                          size: 40,
                          color: Colors.grey.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                  ),
                ),
              WindSwayWrapper(
                enabled: occasion.hasWind,
                intensity: occasion.windPower,
                child: HomeViewBody(
                  logoKey: logoKey,
                  onScrollOffset: (offset) {
                    if ((offset - _scrollOffset).abs() > 2.0) {
                      setState(() {
                        _scrollOffset = offset;
                      });
                    }
                  },
                ),
              ),
              if (occasion.isActive)
                Positioned.fill(
                  child: SeasonalAtmosphereOverlay(occasion: occasion),
                ),
            ],
          );
        },
      ),
    );
  }
}
