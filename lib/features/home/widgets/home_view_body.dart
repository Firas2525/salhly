import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app.dart';
import '../../../configs/app_colors.dart';
import '../../../core/utils/assets_manager.dart';
import '../../../core/utils/phone_utils.dart';
import '../../home_admin/view/reorder_services_view.dart';
import '../../notifications/view/notifications_page.dart';
import '../../service/view/service_view.dart';
import '../controller/home_controller.dart';
import '../view/about_contact_view.dart';
import '../view/banner_detail_view.dart';
import 'contact_icon_widget.dart';
import 'golden_service_card.dart';
import 'home_header.dart';
import 'animated_logo.dart';

class HomeViewBody extends StatefulWidget {
  final GlobalKey<State> logoKey;
  final ValueChanged<double>? onScrollOffset;

  const HomeViewBody({
    super.key,
    required this.logoKey,
    this.onScrollOffset,
  });

  @override
  State<HomeViewBody> createState() => _HomeViewBodyState();
}

class _HomeViewBodyState extends State<HomeViewBody> {
  late GlobalKey<State> logoKey;
  final ScrollController _scrollController = ScrollController();
  double _appBarOpacity = 0.0;
  bool _isAutoSnapping = false;

  @override
  void initState() {
    super.initState();
    logoKey = widget.logoKey;
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final offset = _scrollController.hasClients ? _scrollController.offset : 0.0;
    widget.onScrollOffset?.call(offset);

    // Appear cleanly when scrolled past the initial header (offset 25 to 110)
    const startOffset = 25.0;
    const endOffset = 110.0;

    double newOpacity = 0.0;
    if (offset > startOffset) {
      newOpacity = ((offset - startOffset) / (endOffset - startOffset)).clamp(0.0, 1.0);
    }

    if ((newOpacity - _appBarOpacity).abs() > 0.01) {
      setState(() {
        _appBarOpacity = newOpacity;
      });
    }
  }

  // Auto snap scroll: triggers immediately during or at the end of dragging
  bool _handleScrollNotification(ScrollNotification notification) {
    if (_isAutoSnapping || !_scrollController.hasClients) return false;

    // Trigger on UserScrollNotification or when user lifts their finger (ScrollEndNotification)
    if (notification is ScrollEndNotification) {
      final offset = _scrollController.offset;
      const snapThreshold = 20.0;
      const targetOffset = 135.0;

      if (offset > snapThreshold && offset < targetOffset) {
        _isAutoSnapping = true;
        _scrollController
            .animateTo(
              targetOffset,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
            )
            .then((_) {
              _isAutoSnapping = false;
            });
      } else if (offset > 0.0 && offset <= snapThreshold) {
        _isAutoSnapping = true;
        _scrollController
            .animateTo(
              0.0,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
            )
            .then((_) {
              _isAutoSnapping = false;
            });
      }
    }
    return false;
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.four,
      backgroundColor: Colors.white,
      onRefresh: () async {
        try {
          final homeCtrl = Get.find<HomeController>();
          await homeCtrl.initializeHome(force: true);
        } catch (e) {
          // ignore errors
        }
      },
      child: GetBuilder<HomeController>(
        builder: (controller) {
          if (controller.isLoading) {
            return _buildSkeletonLoader(context);
          }

          final topPadding = MediaQuery.of(context).padding.top;

          return Stack(
            children: [
              // Main Scrollable Content: Header at top, then Banners, Services, Contact Us
              NotificationListener<ScrollNotification>(
                onNotification: _handleScrollNotification,
                child: SingleChildScrollView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 110),
                  child: Column(
                  children: [
                    const SizedBox(height: 15),
                    HeaderHomePage(logoKey: logoKey),

                    // Banners ListView (Now inside the scrollable stream!)
                    if (controller.banners.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 180,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          itemCount: controller.banners.length,
                          itemBuilder: (context, index) {
                            final banner = controller.banners[index];
                            return GestureDetector(
                              onTap: () {
                                final desc = banner.description ?? '';
                                if (desc.isNotEmpty) {
                                  Get.to(() => BannerDetailView(banner: banner));
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10.0,
                                  vertical: 8.0,
                                ),
                                child: Container(
                                  height: 160,
                                  width: 284.44,
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: banner.fullImageUrl.isNotEmpty
                                        ? CachedNetworkImage(
                                            imageUrl: banner.fullImageUrl,
                                            cacheKey: banner.fullImageUrl,
                                            fit: BoxFit.cover,
                                            width: double.infinity,
                                            height: double.infinity,
                                            memCacheWidth: 800,
                                            fadeInDuration: const Duration(milliseconds: 150),
                                            fadeOutDuration: const Duration(milliseconds: 150),
                                            useOldImageOnUrlChange: true,
                                            placeholder: (context, url) =>
                                                Shimmer.fromColors(
                                                  baseColor: Colors.grey.shade300,
                                                  highlightColor:
                                                      Colors.grey.shade100,
                                                  child: Container(
                                                    color: Colors.white,
                                                    width: double.infinity,
                                                    height: double.infinity,
                                                  ),
                                                ),
                                            errorWidget: (context, url, error) =>
                                                Container(
                                                  color: AppColors.primary,
                                                  child: const Center(
                                                    child: Icon(
                                                      Icons.broken_image,
                                                      color: Colors.white60,
                                                      size: 38,
                                                    ),
                                                  ),
                                                ),
                                          )
                                        : Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 15,
                                            ),
                                            child: Center(
                                              child: Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  SizedBox(
                                                    height: 60,
                                                    width: 60,
                                                    child: Image.asset(
                                                      'assets/images/logo2.png',
                                                    ),
                                                  ),
                                                  const SizedBox(height: 8),
                                                  Text(
                                                    banner.title,
                                                    textAlign: TextAlign.center,
                                                    style: GoogleFonts.cairo(
                                                      fontSize: 14,
                                                      color: Colors.white,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],

                    if (controller.goldenServices.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              // Golden Services Section Header
                              Padding(
                                padding: const EdgeInsets.only(
                                  left: 16.0,
                                  right: 16.0,
                                  bottom: 0.0,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF0284C7).withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(
                                        Icons.auto_awesome_rounded,
                                        color: Color(0xFF0284C7),
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      'الخدمات المميزة',
                                      style: GoogleFonts.cairo(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFF0F172A),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),

                              // Featured Services Horizontal List
                              SizedBox(
                                height: 124,
                                child: ListView.separated(
                                  clipBehavior: Clip.none,
                                  physics: const BouncingScrollPhysics(),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 4,
                                  ),
                                  scrollDirection: Axis.horizontal,
                                  itemCount: controller.goldenServices.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(width: 12),
                                  itemBuilder: (context, index) {
                                    return GoldenServiceCard(
                                      service: controller.goldenServices[index],
                                      index: index,
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],

                            // Maintenance Services Header
                            Padding(
                              padding: const EdgeInsets.only(
                                top: 14.0,
                                left: 16.0,
                                right: 16.0,
                                bottom: 4.0,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0284C7).withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.handyman_rounded,
                                      color: Color(0xFF0284C7),
                                      size: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'خدمات الصيانة',
                                    style: GoogleFonts.cairo(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                  const Spacer(),
                                  if (App.prefs.getString('type') == '1')
                                    InkWell(
                                      onTap: () {
                                        Get.to(
                                          () => const ReorderServicesView(),
                                        );
                                      },
                                      borderRadius: BorderRadius.circular(12),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(
                                            0xFF0284C7,
                                          ).withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: const Color(
                                              0xFF0284C7,
                                            ).withValues(alpha: 0.3),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.swap_vert_rounded,
                                              color: Color(0xFF0284C7),
                                              size: 16,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'إعادة الترتيب',
                                              style: GoogleFonts.cairo(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                                color: const Color(0xFF0284C7),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            SizedBox(height: 7),
                            // Featured Services Grid
                            controller.services.isEmpty
                                ? Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16.0,
                                      vertical: 12.0,
                                    ),
                                    child: Center(
                                      child: Text(
                                        'لا توجد خدمات حالياً',
                                        style: GoogleFonts.cairo(
                                          color: AppColors.four,
                                        ),
                                      ),
                                    ),
                                  )
                                : Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16.0,
                                    ),
                                    child: GridView.builder(
                                      padding: const EdgeInsets.only(
                                        top: 8.0,
                                        bottom: 4.0,
                                      ),
                                      shrinkWrap: true,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      gridDelegate:
                                          const SliverGridDelegateWithFixedCrossAxisCount(
                                            crossAxisCount: 3,
                                            mainAxisSpacing: 12,
                                            crossAxisSpacing: 12,
                                            childAspectRatio: 1.02,
                                          ),
                                      itemCount: controller.services.length,
                                      itemBuilder: (context, index) {
                                        final service =
                                            controller.services[index];
                                        return GestureDetector(
                                          onTap: () {
                                            Get.to(
                                              () => ServiceView(),
                                              arguments: {
                                                "serviceId": service.id,
                                              },
                                            );
                                          },
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              border: Border.all(
                                                color: AppColors.four
                                                    .withOpacity(0.12),
                                                width: 1,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withOpacity(0.06),
                                                  blurRadius: 10,
                                                  offset: const Offset(0, 4),
                                                ),
                                              ],
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.center,
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  child: CachedNetworkImage(
                                                    imageUrl: service.fullImageUrl,
                                                    cacheKey: service.fullImageUrl,
                                                    height: 50,
                                                    memCacheHeight: 160,
                                                    memCacheWidth: 160,
                                                    fadeInDuration: const Duration(milliseconds: 150),
                                                    fadeOutDuration: const Duration(milliseconds: 150),
                                                    useOldImageOnUrlChange: true,
                                                    fit: BoxFit.contain,
                                                    placeholder: (context, url) {
                                                      return Container(
                                                        height: 50,
                                                        decoration: BoxDecoration(
                                                          color: Colors
                                                              .grey
                                                              .shade200,
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                12,
                                                              ),
                                                        ),
                                                        child:
                                                            Shimmer.fromColors(
                                                              baseColor: Colors
                                                                  .grey
                                                                  .shade300,
                                                              highlightColor:
                                                                  Colors
                                                                      .grey
                                                                      .shade100,
                                                              child: Container(
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                            ),
                                                      );
                                                    },
                                                    errorWidget: (context, url, error) {
                                                      return Container(
                                                        height: 50,
                                                        decoration: BoxDecoration(
                                                          color: Colors
                                                              .grey
                                                              .shade200,
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                12,
                                                              ),
                                                        ),
                                                        child: const Center(
                                                          child: Icon(
                                                            Icons.error_outline,
                                                            color: Colors.grey,
                                                          ),
                                                        ),
                                                      );
                                                    },
                                                  ),
                                                ),
                                                const SizedBox(height: 8),
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 4,
                                                      ),
                                                  child: Text(
                                                    service.title,
                                                    style: GoogleFonts.cairo(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: AppColors.four,
                                                    ),
                                                    textAlign: TextAlign.center,
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),

                            const SizedBox(height: 14),

                            // Beautiful Contact Information Section
                            _buildContactSection(controller),
                          ],
                        ),
                      ),
                    ),

              // Floating Sticky AppBar that smoothly appears on scroll (Compact, Elegant & Sleek)
              if (_appBarOpacity > 0.0)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    ignoring: _appBarOpacity < 0.2,
                    child: Opacity(
                      opacity: _appBarOpacity,
                      child: Container(
                        padding: EdgeInsets.only(
                          top: topPadding + 4,
                          bottom: 8,
                          left: 16,
                          right: 16,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Perfect Medium-Plus Logo
                            SizedBox(
                              height: 48,
                              width: 125,
                              child: GestureDetector(
                                onTap: () => Get.to(() => AboutContactView()),
                                child: Image.asset(
                                  ImgAsset.whiteLogo,
                                  fit: BoxFit.contain,
                                  alignment: Alignment.centerRight,
                                ),
                              ),
                            ),

                            // Actions (Notifications & Menu) - Clean & Balanced
                            Row(
                              children: [
                                InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () => Get.to(
                                    () => NotificationsPage(),
                                  ),
                                  child: Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        const Icon(
                                          Icons.notifications,
                                          color: Colors.white,
                                          size: 22,
                                        ),
                                        if (controller
                                                .unreadNotificationsCount >
                                            0)
                                          Positioned(
                                            top: 3,
                                            right: 3,
                                            child: Container(
                                              width: 16,
                                              height: 16,
                                              decoration: const BoxDecoration(
                                                color: Colors.red,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Center(
                                                child: Text(
                                                  controller
                                                              .unreadNotificationsCount >
                                                          99
                                                      ? '99+'
                                                      : controller
                                                            .unreadNotificationsCount
                                                            .toString(),
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 9,
                                                    fontWeight:
                                                        FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Builder(
                                  builder: (context) {
                                    return InkWell(
                                      borderRadius: BorderRadius.circular(10),
                                      onTap: () => Scaffold.of(
                                        context,
                                      ).openDrawer(),
                                      child: Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.15),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: const Icon(
                                          Icons.menu,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  // --- Beautiful Contact Section ---
  Widget _buildContactSection(HomeController controller) {
    final contact = controller.contactUsModel;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.four.withOpacity(0.12), width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.phone_android_rounded,
                    color: Colors.blue,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'معلومات التواصل',
                  style: GoogleFonts.cairo(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Social Action Icons Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                // Phone Call
                buildContactIconCircular(
                  icon: Icons.phone_rounded,
                  backgroundColor: const Color(0xFF2196F3),
                  label: 'اتصال',
                  onTap: () {
                    final phone = contact?.phoneNumber;
                    if (phone != null && phone.isNotEmpty) {
                      dialPhoneNumber(phone);
                    }
                  },
                  size: 44,
                ),

                // WhatsApp
                GestureDetector(
                  onTap: () {
                    final wa = contact?.whatsAppNumber ?? "";
                    if (wa.isNotEmpty) {
                      launchUrl(Uri.parse('https://wa.me/$wa'));
                    }
                  },
                  child: Column(
                    children: [
                      SizedBox(
                        height: 44,
                        width: 44,
                        child: Image.asset(
                          'assets/images/whats.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'واتساب',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.four,
                        ),
                      ),
                    ],
                  ),
                ),

                // Facebook
                GestureDetector(
                  onTap: () {
                    final fb = contact?.facebook ?? "";
                    if (fb.isNotEmpty) {
                      launchUrl(Uri.parse(fb));
                    }
                  },
                  child: Column(
                    children: [
                      SizedBox(
                        height: 44,
                        width: 44,
                        child: Image.asset(
                          'assets/images/face.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'فيسبوك',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.four,
                        ),
                      ),
                    ],
                  ),
                ),

                // Instagram
                GestureDetector(
                  onTap: () {
                    final ig = contact?.instagram ?? "";
                    if (ig.isNotEmpty) {
                      launchUrl(Uri.parse(ig));
                    }
                  },
                  child: Column(
                    children: [
                      SizedBox(
                        height: 44,
                        width: 44,
                        child: Image.asset(
                          'assets/images/insta.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'انستغرام',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.four,
                        ),
                      ),
                    ],
                  ),
                ),

                // Website
                if (contact?.websiteLink != null &&
                    contact!.websiteLink.isNotEmpty)
                  buildContactIconCircular(
                    icon: Icons.language_rounded,
                    backgroundColor: const Color(0xFF2196F3),
                    label: 'الموقع',
                    onTap: () => launchUrl(Uri.parse(contact.websiteLink)),
                    size: 44,
                  ),
              ],
            ),

            // Additional details (Company phone & Email)
            if (contact != null &&
                (contact.contact != null ||
                    contact.companyNumber != null ||
                    contact.gmail != null)) ...[
              const SizedBox(height: 16),
              Divider(height: 1, color: AppColors.four.withOpacity(0.12)),
              const SizedBox(height: 12),
              Center(
                child: Column(
                  children: [
                    if (contact.contact != null ||
                        contact.companyNumber != null)
                      Text(
                        "${contact.contact ?? 'للتواصل معنا'} ${contact.companyNumber ?? ''}",
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.four,
                        ),
                      ),
                    if (contact.gmail != null && contact.gmail!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        contact.gmail!,
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.four,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // --- Skeleton Loading State Matching Modern Home Elements ---
  Widget _buildSkeletonLoader(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade200,
      highlightColor: Colors.grey.shade50,
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 15),

            // 1. Header Skeleton (Logo on right, 2 circular/square buttons on left)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    height: 50,
                    width: 110,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 2. Banners Skeleton (Horizontal slider)
            SizedBox(
              height: 170,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: 2,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                    child: Container(
                      height: 160,
                      width: 284,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),

            // 3. Featured Services Header Skeleton ("الخدمات المميزة")
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 110,
                    height: 16,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 3. Featured Services Cards Skeleton (Horizontal cards)
            SizedBox(
              height: 124,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: 2,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  return Container(
                    width: 240,
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),

            // 4. Maintenance Services Header Skeleton ("خدمات الصيانة")
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 110,
                    height: 16,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 4. Services Grid Skeleton (3x2 grid matching childAspectRatio: 1.02)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.02,
                ),
                itemCount: 6,
                itemBuilder: (context, index) {
                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: 50,
                          height: 10,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
