import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:salhly/core/utils/phone_utils.dart';
import 'package:salhly/features/home/controller/home_controller.dart';
import 'package:salhly/features/home/model/offer_model.dart';
import 'package:salhly/features/home/view/about_contact_view.dart';
import 'package:salhly/features/home/view/gallery_info_view.dart';
import 'package:salhly/features/home/view/offer_detail_view.dart';
import 'package:salhly/features/home/widgets/animated_logo.dart';
import 'package:salhly/features/notifications/view/notifications_page.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:salhly/core/utils/assets_manager.dart';
import 'package:salhly/services/exchange_rate_service.dart';

enum OfferFilterType { all, available, sold }

class AllOffersView extends StatefulWidget {
  final String title;
  final bool useExchangeOffers;
  final bool isFromNav;

  const AllOffersView({
    super.key,
    required this.title,
    required this.useExchangeOffers,
    this.isFromNav = false,
  });

  @override
  State<AllOffersView> createState() => _AllOffersViewState();
}

class _AllOffersViewState extends State<AllOffersView> {
  final HomeController controller = Get.put(HomeController());
  bool isLoading = true;
  String _search = '';
  OfferFilterType _selectedFilter = OfferFilterType.all;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadOffers();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadOffers({bool force = false}) async {
    if (force || controller.usdSypRate == null) {
      controller.getExchangeRate();
    }
    if (force) {
      if (widget.useExchangeOffers) {
        await controller.getExchangeOffers();
      } else {
        await controller.getOffers();
      }
    } else {
      if (widget.useExchangeOffers) {
        if (controller.exchangeOffers.isEmpty) {
          await controller.getExchangeOffers();
        }
      } else {
        if (controller.offers.isEmpty) {
          await controller.getOffers();
        }
      }
    }

    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<HomeController>(
      builder: (homeCtrl) {
        final rawOffers = widget.useExchangeOffers
            ? homeCtrl.exchangeOffers
            : homeCtrl.offers;

        // Filtering by search text and status
        final filteredOffers = rawOffers.where((offer) {
          final matchesSearch =
              _search.trim().isEmpty ||
              offer.name.toLowerCase().contains(_search.trim().toLowerCase()) ||
              offer.description.toLowerCase().contains(
                _search.trim().toLowerCase(),
              );

          final matchesFilter = switch (_selectedFilter) {
            OfferFilterType.all => true,
            OfferFilterType.available => !offer.isSold,
            OfferFilterType.sold => offer.isSold,
          };

          return matchesSearch && matchesFilter;
        }).toList();

        final canPop = Navigator.of(context).canPop();

        return PopScope(
          canPop: !widget.isFromNav,
          child: Scaffold(
            backgroundColor: const Color(0xFFF4F7FB),
            body: RefreshIndicator(
              color: Colors.blue,
              backgroundColor: Colors.white,
              edgeOffset: 120,
              onRefresh: () => _loadOffers(force: true),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // 1. Sleek, Compact Blue SliverAppBar
                  SliverAppBar(
                    pinned: true,
                    floating: false,
                    elevation: 0,
                    shadowColor: Colors.transparent,
                    backgroundColor: Colors.blue,
                    surfaceTintColor: Colors.transparent,
                    automaticallyImplyLeading: false,
                    centerTitle: true,
                    title: Text(
                      widget.title,
                      style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                    leading: (!widget.isFromNav && canPop)
                        ? IconButton(
                            icon: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            onPressed: () => Navigator.of(context).pop(),
                          )
                        : null,
                    actions: const [],
                  ),

                  // 2. Gallery Signage + Exchange Rate Banner + Search & Filter Bar
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!widget.useExchangeOffers) ...[
                            _buildGallerySignageBanner(context),
                            const SizedBox(height: 12),
                          ],
                          // Exchange Rate Banner
                          _buildExchangeRateBanner(homeCtrl),
                          const SizedBox(height: 10),

                          // Search Box
                          Container(
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.blue.withOpacity(0.06),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                              border: Border.all(
                                color: const Color(0xFFE2EBF4),
                                width: 1,
                              ),
                            ),
                            child: TextField(
                              controller: _searchController,
                              onChanged: (val) {
                                setState(() {
                                  _search = val;
                                });
                              },
                              style: GoogleFonts.cairo(
                                fontSize: 13,
                                color: const Color(0xFF1E293B),
                              ),
                              decoration: InputDecoration(
                                hintText: 'ابحث في العروض بالاسم أو الوصف...',
                                hintStyle: GoogleFonts.cairo(
                                  color: const Color(0xFF94A3B8),
                                  fontSize: 12.5,
                                ),
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  color: Colors.blue,
                                  size: 21,
                                ),
                                suffixIcon: _search.isNotEmpty
                                    ? GestureDetector(
                                        onTap: () {
                                          _searchController.clear();
                                          setState(() {
                                            _search = '';
                                          });
                                        },
                                        child: const Icon(
                                          Icons.cancel_rounded,
                                          color: Color(0xFF94A3B8),
                                          size: 18,
                                        ),
                                      )
                                    : null,
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 10),

                          // Filter Chips
                          Row(
                            children: [
                              _buildFilterChip(
                                label: 'الكل (${filteredOffers.length})',
                                type: OfferFilterType.all,
                              ),
                              const SizedBox(width: 8),
                              _buildFilterChip(
                                label: 'متاح للطلب',
                                type: OfferFilterType.available,
                                icon: Icons.check_circle_rounded,
                              ),
                              const SizedBox(width: 8),
                              _buildFilterChip(
                                label: 'تم البيع',
                                type: OfferFilterType.sold,
                                icon: Icons.remove_circle_rounded,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 2. Main Grid Content (Perfectly Snug & Compact - No Blank White Space)
                  if (isLoading)
                    const SliverFillRemaining(
                      child: Center(
                        child: CircularProgressIndicator(color: Colors.blue),
                      ),
                    )
                  else if (rawOffers.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _buildEmptyState(
                        icon: Icons.local_offer_outlined,
                        title: 'لا توجد عروض حالياً',
                        subtitle:
                            'سيتم إضافة عروض جديدة ومميزة قريباً، تابعنا!',
                      ),
                    )
                  else if (filteredOffers.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _buildEmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'لا توجد نتائج مطابقة',
                        subtitle: 'جرب البحث بكلمات أخرى أو تغيير الفلتر',
                        actionText: 'إعادة ضبط البحث',
                        onAction: () {
                          _searchController.clear();
                          setState(() {
                            _search = '';
                            _selectedFilter = OfferFilterType.all;
                          });
                        },
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 120),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 12,
                              mainAxisExtent: 230,
                            ),
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final offer = filteredOffers[index];
                          return _GeniusVibrantOfferCard(
                            offer: offer,
                            usdSypRate: homeCtrl.usdSypRate,
                          );
                        }, childCount: filteredOffers.length),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGallerySignageBanner(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.scale(scale: 0.97 + 0.03 * value, child: child),
        );
      },
      child: GestureDetector(
        onTap: () => Get.to(() => const GalleryInfoView()),
        child: Hero(
          tag: 'gallery_signage_hero',
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.asset(
                ImgAsset.gallerySignage,
                width: double.infinity,
                fit: BoxFit.fitWidth,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExchangeRateBanner(HomeController homeCtrl) {
    final rate = homeCtrl.usdSypRate;
    final formattedRate = rate != null
        ? ExchangeRateService.formatRateValue(rate)
        : null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDBEAFE), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0284C7).withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2196F3), Color(0xFF0284C7)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0284C7).withOpacity(0.28),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.currency_exchange_rounded,
              color: Colors.white,
              size: 19,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Color(0xFF16A34A),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        'سعر الصرف اليوم • ليرة سورية جديدة',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF64748B),
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                if (formattedRate != null)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0284C7).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              '1 \$',
                              style: GoogleFonts.cairo(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFF0284C7),
                                height: 1.2,
                              ),
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6),
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              size: 14,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFECFDF5),
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: const Color(0xFFA7F3D0),
                              ),
                            ),
                            child: Text(
                              '$formattedRate ل.س',
                              style: GoogleFonts.cairo(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFF047857),
                                height: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Text(
                    homeCtrl.isLoadingExchangeRate
                        ? 'جارٍ تحديث سعر الصرف...'
                        : 'سعر الصرف غير متوفر حالياً',
                    style: GoogleFonts.cairo(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF64748B),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Material(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: homeCtrl.isLoadingExchangeRate
                  ? null
                  : () => homeCtrl.getExchangeRate(),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: homeCtrl.isLoadingExchangeRate
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF0284C7),
                        ),
                      )
                    : const Icon(
                        Icons.refresh_rounded,
                        size: 17,
                        color: Color(0xFF0284C7),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required OfferFilterType type,
    IconData? icon,
  }) {
    final isSelected = _selectedFilter == type;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedFilter = type;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? Colors.blue : const Color(0xFFE2EBF4),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.28),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13,
                color: isSelected ? Colors.white : const Color(0xFF64748B),
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected ? Colors.white : const Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    String? actionText,
    VoidCallback? onAction,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 54, color: Colors.blue),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: GoogleFonts.cairo(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1E293B),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: GoogleFonts.cairo(
                fontSize: 13,
                color: const Color(0xFF64748B),
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            if (actionText != null && onAction != null) ...[
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(
                  actionText,
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// =========================================================================
// 🚀 Genius Vibrant Offer Card (No Dead Space, Glowing Gradient Bottom Action Bars)
// =========================================================================
class _GeniusVibrantOfferCard extends StatelessWidget {
  final Offer offer;
  final double? usdSypRate;

  const _GeniusVibrantOfferCard({required this.offer, this.usdSypRate});

  @override
  Widget build(BuildContext context) {
    final primaryImageUrl = offer.primaryImageUrl;
    final usdPriceText = offer.hasNewPrice
        ? ExchangeRateService.formatUsdPrice(offer.newPrice)
        : '';
    final sypPriceText = offer.hasNewPrice
        ? ExchangeRateService.formatSypFromUsd(offer.newPrice, usdSypRate)
        : null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Get.to(() => OfferDetailView(offer: offer, offerId: offer.id));
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withOpacity(0.06),
                blurRadius: 12,
                spreadRadius: 0,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(color: const Color(0xFFE8EEF5), width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Top Image Section with Glass Price & Sold Badge
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(15),
                    ),
                    child: Container(
                      width: double.infinity,
                      height: 114,
                      color: const Color(0xFFF1F5F9),
                      child: primaryImageUrl.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: primaryImageUrl,
                              fit: BoxFit.contain,
                              placeholder: (_, __) => Container(
                                color: const Color(0xFFE2E8F0),
                                child: const Center(
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.blue,
                                    ),
                                  ),
                                ),
                              ),
                              errorWidget: (_, __, ___) => Center(
                                child: Icon(
                                  Icons.image_not_supported_outlined,
                                  color: Colors.grey.shade400,
                                  size: 32,
                                ),
                              ),
                            )
                          : Center(
                              child: Icon(
                                Icons.image_not_supported_outlined,
                                color: Colors.grey.shade400,
                                size: 32,
                              ),
                            ),
                    ),
                  ),

                  // Gradient overlay on image bottom
                  if (usdPriceText.isNotEmpty)
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      height: 36,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Colors.black.withOpacity(0.45),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),

                  // Floating Status Badge (isSold -> تم البيع, isOffer -> عرض, isUsed -> مستعمل)
                  if (offer.isSold || offer.isOffer || offer.isUsed)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: offer.isSold
                                  ? const Color(0xFFDC2626).withOpacity(0.9)
                                  : offer.isOffer
                                  ? const Color(0xFFEA580C).withOpacity(0.9)
                                  : const Color(0xFF0284C7).withOpacity(0.9),
                              borderRadius: BorderRadius.circular(6),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  offer.isSold
                                      ? Icons.cancel_rounded
                                      : offer.isOffer
                                      ? Icons.local_fire_department_rounded
                                      : Icons.recycling_rounded,
                                  color: Colors.white,
                                  size: 10,
                                ),
                                const SizedBox(width: 2.5),
                                Text(
                                  offer.isSold
                                      ? 'تم البيع'
                                      : offer.isOffer
                                      ? 'عرض'
                                      : 'مستعمل',
                                  style: GoogleFonts.cairo(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                  // Floating Sapphire Glass USD Price Pill on Image Bottom-Left
                  if (usdPriceText.isNotEmpty)
                    Positioned(
                      bottom: 7,
                      left: 7,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF0284C7), Color(0xFF1D4ED8)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.45),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF1D4ED8,
                                  ).withOpacity(0.38),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(
                                usdPriceText,
                                style: GoogleFonts.cairo(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                  height: 1.2,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black.withOpacity(0.28),
                                      blurRadius: 3,
                                      offset: const Offset(0, 1),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),

              // 2. Card Content (Title, Description, SYP Price Pill & Actions)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Title with Icon
                          if (offer.hasName)
                            Row(
                              children: [
                                const Icon(
                                  Icons.sell_rounded,
                                  size: 13.5,
                                  color: Colors.blue,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    offer.name,
                                    style: GoogleFonts.cairo(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12.5,
                                      color: const Color(0xFF0F172A),
                                      height: 1.2,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),

                          if (offer.hasDescription) ...[
                            if (offer.hasName) const SizedBox(height: 2),

                            // Description with Icon
                            Row(
                              children: [
                                Icon(
                                  Icons.notes_rounded,
                                  size: 12.5,
                                  color: Colors.grey.shade500,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    offer.description
                                        .replaceAll('\n', ' ')
                                        .trim(),
                                    style: GoogleFonts.cairo(
                                      color: const Color(0xFF64748B),
                                      fontSize: 10.5,
                                      height: 1.2,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],

                          if (sypPriceText != null && sypPriceText.isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFECFDF5),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFFA7F3D0),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.payments_outlined,
                                    size: 12,
                                    color: Color(0xFF059669),
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerRight,
                                      child: Text(
                                        sypPriceText,
                                        maxLines: 1,
                                        style: GoogleFonts.cairo(
                                          color: const Color(0xFF047857),
                                          fontWeight: FontWeight.w800,
                                          fontSize: 10.5,
                                          height: 1.15,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),

                      // 3. Action Buttons (Call & WhatsApp)
                      if (offer.hasPhone || offer.hasWhatsapp)
                        Row(
                          children: [
                            // Call Button
                            if (offer.hasPhone)
                              Expanded(
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: () async {
                                      await dialPhoneNumber(offer.phone);
                                    },
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      height: 29,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [Colors.blue, Color(0xFF1976D2)],
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.blue.withOpacity(0.35),
                                            blurRadius: 4,
                                            offset: const Offset(0, 1.5),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          const Icon(
                                            Icons.phone_rounded,
                                            size: 13,
                                            color: Colors.white,
                                          ),
                                          const SizedBox(width: 3.5),
                                          Text(
                                            'اتصال',
                                            style: GoogleFonts.cairo(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 10.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                            if (offer.hasPhone && offer.hasWhatsapp)
                              const SizedBox(width: 6),

                            // WhatsApp Button
                            if (offer.hasWhatsapp)
                              Expanded(
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: () => _openWhatsApp(offer.whatsapp),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      height: 29,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFF16A34A),
                                            Color(0xFF15803D),
                                          ],
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(
                                              0xFF16A34A,
                                            ).withOpacity(0.3),
                                            blurRadius: 4,
                                            offset: const Offset(0, 1.5),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          const FaIcon(
                                            FontAwesomeIcons.whatsapp,
                                            size: 13,
                                            color: Colors.white,
                                          ),
                                          const SizedBox(width: 3.5),
                                          Text(
                                            'واتساب',
                                            style: GoogleFonts.cairo(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 10.5,
                                            ),
                                          ),
                                        ],
                                      ),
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
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openWhatsApp(String phone) async {
    if (phone.isEmpty) return;

    var s = phone.replaceAll(RegExp(r'[\s\-\(\)+]'), '');
    if (s.startsWith('00')) {
      s = s.substring(2);
    }
    if (s.startsWith('0')) {
      s = s.substring(1);
    }
    if (!s.startsWith('963')) {
      s = '963$s';
    }

    final whatsappUri = Uri.parse('whatsapp://send?phone=$s');
    final waMeUri = Uri.parse('https://wa.me/$s');

    try {
      if (await canLaunchUrl(whatsappUri)) {
        await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
        return;
      }
      if (await canLaunchUrl(waMeUri)) {
        await launchUrl(waMeUri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('Error launching WhatsApp: $e');
    }
  }
}
