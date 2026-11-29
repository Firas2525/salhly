import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';
import 'package:salhly/features/home/controller/home_controller.dart';
import 'package:salhly/features/service/controller/service_controller.dart';
import 'package:salhly/features/service/model/service_model.dart';
import 'package:salhly/features/service/views/service_order_page.dart';

class ServiceView extends StatefulWidget {
  const ServiceView({super.key});

  @override
  State<ServiceView> createState() => _ServiceViewState();
}

class _ServiceViewState extends State<ServiceView> {
  final ServiceController controller = Get.put(ServiceController());
  final TextEditingController _searchController = TextEditingController();
  String _search = '';
  bool _isGolden = false;
  bool _isGridView = false;
  String _serviceTitle = '';
  String _serviceImage = '';

  @override
  void initState() {
    super.initState();
    if (Get.arguments != null && Get.arguments is Map) {
      final args = Get.arguments as Map;
      if (args['serviceId'] != null) {
        final passedId = args['serviceId'] is int
            ? args['serviceId'] as int
            : int.tryParse(args['serviceId'].toString()) ?? 0;
        if (passedId > 0 &&
            (controller.subServices.isEmpty ||
                controller.serviceId != passedId)) {
          controller.serviceId = passedId;
          controller.getService(passedId);
        }
      }
      if (args['isGolden'] == true) {
        _isGolden = true;
      }
      if (args['serviceTitle'] != null) {
        _serviceTitle = args['serviceTitle'].toString();
      }
      if (args['serviceImage'] != null) {
        _serviceImage = args['serviceImage'].toString();
      }
    }

    if (Get.isRegistered<HomeController>()) {
      final homeCtrl = Get.find<HomeController>();
      if (!_isGolden) {
        _isGolden = homeCtrl.goldenServices.any(
          (g) => g.id == controller.serviceId,
        );
      }
      if (_serviceTitle.isEmpty || _serviceImage.isEmpty) {
        final all = [...homeCtrl.goldenServices, ...homeCtrl.services];
        for (final s in all) {
          if (s.id == controller.serviceId) {
            if (_serviceTitle.isEmpty) _serviceTitle = s.title;
            if (_serviceImage.isEmpty) _serviceImage = s.image;
            break;
          }
        }
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _fullServiceImageUrl {
    if (_serviceImage.trim().isEmpty) return '';
    if (_serviceImage.startsWith('http://') ||
        _serviceImage.startsWith('https://')) {
      return _serviceImage;
    }
    final clean = _serviceImage.startsWith('/')
        ? _serviceImage.substring(1)
        : _serviceImage;
    if (clean.startsWith('storage/')) {
      return 'https://www.salhly.lareenmedco.com/$clean';
    }
    return 'https://www.salhly.lareenmedco.com/storage/$clean';
  }

  void _openOrderPage({
    int? subServiceId,
    String? subServiceTitle,
    SubServiceModel? subService,
  }) {
    HapticFeedback.lightImpact();
    Get.to(
      () => ServiceOrderPage(
        serviceId: controller.serviceId,
        subServiceId: subServiceId,
        subService: subService,
        isGolden: _isGolden,
        serviceTitle: _serviceTitle.isNotEmpty ? _serviceTitle : null,
        subServiceTitle: subServiceTitle,
        serviceImage: _serviceImage.isNotEmpty ? _serviceImage : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF0284C7);
    final displayTitle = _serviceTitle.trim().isNotEmpty
        ? _serviceTitle
        : 'أقسام الخدمة';

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      body: GetBuilder<ServiceController>(
        builder: (ctrl) {
          final items = _search.trim().isEmpty
              ? ctrl.subServices
              : ctrl.subServices
                    .where(
                      (s) => s.title.toLowerCase().contains(
                        _search.trim().toLowerCase(),
                      ),
                    )
                    .toList();

          return RefreshIndicator(
            color: primaryColor,
            backgroundColor: Colors.white,
            onRefresh: () => ctrl.getService(ctrl.serviceId),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                // 1. Sleek, Compact Blue AppBar (Standard Size, Zero Lines, Clean Back Icon)
                SliverAppBar(
                  pinned: true,
                  floating: false,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  shadowColor: Colors.transparent,
                  backgroundColor: Colors.blue,
                  surfaceTintColor: Colors.transparent,
                  centerTitle: true,
                  title: Text(
                    displayTitle,
                    style: GoogleFonts.cairo(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 17.5,
                    ),
                  ),
                  leading: IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),

                // 2. Floating Hero Card
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                    child: _buildHeroCard(displayTitle: displayTitle),
                  ),
                ),

                // 3. Search Bar & View Mode Switcher (if sub-services exist)
                if (!ctrl.isLoading && ctrl.subServices.isNotEmpty)
                  SliverToBoxAdapter(
                    child: _buildSearchAndFilterHeader(items.length),
                  ),

                // 4. Content Area: Shimmer / Sub-Services (List or Grid) / Empty State
                if (ctrl.isLoading)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => _buildShimmerCard(),
                        childCount: 4,
                      ),
                    ),
                  )
                else if (ctrl.subServices.isEmpty)
                  SliverToBoxAdapter(
                    child: _buildNoSubServicesCard(displayTitle),
                  )
                else if (items.isEmpty)
                  SliverToBoxAdapter(child: _buildEmptySearchResult())
                else if (_isGridView)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            mainAxisExtent: 204,
                          ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) =>
                            _buildGridSubServiceCard(items[index], index),
                        childCount: items.length,
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) =>
                            _buildListSubServiceCard(items[index], index),
                        childCount: items.length,
                      ),
                    ),
                  ),

                // 5. Direct / Custom Order Banner ("لم تجد العطل المحدد؟")
                if (!ctrl.isLoading && ctrl.subServices.isNotEmpty)
                  SliverToBoxAdapter(
                    child: _buildDirectRequestBanner(displayTitle),
                  ),

                // 6. How-It-Works 3-Step Visual Guide
                if (!ctrl.isLoading)
                  SliverToBoxAdapter(child: _buildHowItWorksSection()),

                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            ),
          );
        },
      ),
    );
  }

  // ===========================================================================
  // 1. Hero Card with Service Icon, Title & Trust Pills
  // ===========================================================================
  Widget _buildHeroCard({required String displayTitle}) {
    final imgUrl = _fullServiceImageUrl;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0284C7).withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Service Icon Pedestal
              Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE0F2FE), Color(0xFFF0F9FF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFBAE6FD)),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(17),
                  child: imgUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: imgUrl,
                          cacheKey: imgUrl,
                          width: 74,
                          height: 74,
                          fit: BoxFit.fill,
                          memCacheWidth: 200,
                          memCacheHeight: 200,
                          fadeInDuration: const Duration(milliseconds: 150),
                          fadeOutDuration: const Duration(milliseconds: 150),
                          useOldImageOnUrlChange: true,
                          errorWidget: (_, __, ___) => const Icon(
                            Icons.home_repair_service_rounded,
                            color: Colors.blue,
                            size: 34,
                          ),
                        )
                      : const Icon(
                          Icons.home_repair_service_rounded,
                          color: Colors.blue,
                          size: 34,
                        ),
                ),
              ),
              const SizedBox(width: 14),

              // Service Title & Subtitle
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: _isGolden
                                ? const Color(0xFFE0F2FE)
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: _isGolden
                                  ? const Color(0xFFBAE6FD)
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _isGolden
                                    ? Icons.auto_awesome_rounded
                                    : Icons.verified_rounded,
                                size: 13,
                                color: _isGolden
                                    ? const Color(0xFF0284C7)
                                    : const Color(0xFF64748B),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _isGolden ? 'خدمة مميزة' : 'خدمة صيانة معتمدة',
                                style: GoogleFonts.cairo(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: _isGolden
                                      ? const Color(0xFF0369A1)
                                      : const Color(0xFF475569),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      displayTitle,
                      style: GoogleFonts.cairo(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'اختر نوع العطل أو الصيانة المطلوبة ليصلك الفني المختص',
                      style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        color: const Color(0xFF64748B),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 2. Search Bar & View Mode Toggle
  // ===========================================================================
  Widget _buildSearchAndFilterHeader(int filteredCount) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        children: [
          Row(
            children: [
              // Search Box
              Expanded(
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _search = v),
                    style: GoogleFonts.cairo(fontSize: 13.5),
                    decoration: InputDecoration(
                      hintText: 'ابحث عن قسم أو نوع العطل...',
                      hintStyle: GoogleFonts.cairo(
                        fontSize: 12.5,
                        color: const Color(0xFF94A3B8),
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: Colors.blue,
                        size: 20,
                      ),
                      suffixIcon: _search.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _search = '');
                              },
                              icon: const Icon(
                                Icons.cancel_rounded,
                                color: Color(0xFF94A3B8),
                                size: 18,
                              ),
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // View Mode Toggle (List / Grid)
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _isGridView = !_isGridView);
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    height: 46,
                    width: 46,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Icon(
                      _isGridView
                          ? Icons.view_agenda_outlined
                          : Icons.grid_view_rounded,
                      color: const Color(0xFF0284C7),
                      size: 21,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Section Title & Count Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 4,
                    height: 16,
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'التصنيفات والأقسام المتاحة',
                    style: GoogleFonts.cairo(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$filteredCount قسم',
                  style: GoogleFonts.cairo(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0284C7),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 3A. Detailed Horizontal Card (List Mode - Default, Rich & Clean)
  // ===========================================================================
  Widget _buildListSubServiceCard(SubServiceModel s, int index) {
    final imageUrl = s.fullImageUrl;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _openOrderPage(
            subServiceId: s.id,
            subServiceTitle: s.title,
            subService: s,
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Full-Fill Image Container
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFF0F9FF), Color(0xFFE0F2FE)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFBAE6FD).withValues(alpha: 0.7),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: imageUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: imageUrl,
                            cacheKey: imageUrl,
                            width: 88,
                            height: 88,
                            fit: BoxFit.fill,
                            memCacheWidth: 250,
                            memCacheHeight: 250,
                            fadeInDuration: const Duration(milliseconds: 150),
                            fadeOutDuration: const Duration(milliseconds: 150),
                            useOldImageOnUrlChange: true,
                            placeholder: (_, __) => Shimmer.fromColors(
                              baseColor: Colors.grey.shade200,
                              highlightColor: Colors.grey.shade100,
                              child: Container(color: Colors.white),
                            ),
                            errorWidget: (_, __, ___) => const Icon(
                              Icons.handyman_rounded,
                              color: Color(0xFF0284C7),
                              size: 32,
                            ),
                          )
                        : const Icon(
                            Icons.handyman_rounded,
                            color: Color(0xFF0284C7),
                            size: 32,
                          ),
                  ),
                ),
                const SizedBox(width: 14),

                // Middle Details Column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Availability Micro-Pill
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
                          Text(
                            'متاح للطلب الفوري',
                            style: GoogleFonts.cairo(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF16A34A),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),

                      // Sub-service Title
                      Text(
                        s.title,
                        style: GoogleFonts.cairo(
                          color: const Color(0xFF0F172A),
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 4),

                      // Contextual Subtitle
                      Text(
                        'معاينة وتشخيص وإصلاح بإشراف فني مختص',
                        style: GoogleFonts.cairo(
                          color: const Color(0xFF64748B),
                          fontSize: 11,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),

                // Left Action Button
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Colors.blue, Color(0xFF0284C7)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blue.withValues(alpha: 0.28),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'اطلب',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 11,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 3B. Grid Card (2-Column Mode)
  // ===========================================================================
  Widget _buildGridSubServiceCard(SubServiceModel s, int index) {
    final imageUrl = s.fullImageUrl;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _openOrderPage(
            subServiceId: s.id,
            subServiceTitle: s.title,
            subService: s,
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Top Image Container (Full Fill)
                Container(
                  width: double.infinity,
                  height: 98,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFF0F9FF), Color(0xFFE0F2FE)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: imageUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: imageUrl,
                            cacheKey: imageUrl,
                            width: double.infinity,
                            height: 98,
                            fit: BoxFit.fill,
                            memCacheWidth: 350,
                            memCacheHeight: 250,
                            fadeInDuration: const Duration(milliseconds: 150),
                            fadeOutDuration: const Duration(milliseconds: 150),
                            useOldImageOnUrlChange: true,
                            errorWidget: (_, __, ___) => const Icon(
                              Icons.handyman_rounded,
                              color: Color(0xFF0284C7),
                              size: 36,
                            ),
                          )
                        : const Icon(
                            Icons.handyman_rounded,
                            color: Color(0xFF0284C7),
                            size: 36,
                          ),
                  ),
                ),

                // Title
                Text(
                  s.title,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.cairo(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                    height: 1.2,
                  ),
                ),

                // Bottom Action Bar
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'طلب الخدمة',
                        style: GoogleFonts.cairo(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0284C7),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 10,
                        color: Color(0xFF0284C7),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 4. Salhly Guarantee & Guidance Banner (Replaces Direct Order Button)
  // ===========================================================================
  Widget _buildDirectRequestBanner(String displayTitle) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0284C7), Color(0xFF1D4ED8)],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0284C7).withValues(alpha: 0.25),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
              ),
              child: const Icon(
                Icons.verified_user_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'ضمان وكفالة',
                        style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'مكفولة 100%',
                          style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'اختر القسم الأقرب لمشكلتك من القائمة أعلاه وأرفق صورة أو تسجيلاً صوتياً للعطل، ليقوم الفني المختص بتشخيص المشكلة وإصلاحها بدقة.',
                    style: GoogleFonts.cairo(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 11.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // 5. How-It-Works 3-Step Visual Guide (Makes sparse screens look complete)
  // ===========================================================================
  Widget _buildHowItWorksSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  color: Color(0xFF0284C7),
                  size: 18,
                ),
                const SizedBox(width: 6),
                Text(
                  'خطوات الصيانة السريعة مع صلحلي',
                  style: GoogleFonts.cairo(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF1E293B),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _buildStepItem(
                    stepNumber: '1',
                    icon: Icons.touch_app_rounded,
                    title: 'اختر القسم',
                    subtitle: 'حدد نوع الصيانة',
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.grey.shade300,
                  size: 20,
                ),
                Expanded(
                  child: _buildStepItem(
                    stepNumber: '2',
                    icon: Icons.camera_enhance_outlined,
                    title: 'صِف العطل',
                    subtitle: 'نص أو صورة أو صوت',
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.grey.shade300,
                  size: 20,
                ),
                Expanded(
                  child: _buildStepItem(
                    stepNumber: '3',
                    icon: Icons.handyman_outlined,
                    title: 'إنجاز مضمون',
                    subtitle: 'يصلك الفني المختص',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepItem({
    required String stepNumber,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFF0F9FF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFBAE6FD)),
              ),
              child: Icon(icon, color: const Color(0xFF0284C7), size: 22),
            ),
            Positioned(
              top: -5,
              right: -5,
              child: Container(
                width: 18,
                height: 18,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Colors.blue,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  stepNumber,
                  style: GoogleFonts.cairo(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    height: 1.1,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          title,
          textAlign: TextAlign.center,
          style: GoogleFonts.cairo(
            fontSize: 11.5,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: GoogleFonts.cairo(
            fontSize: 10,
            color: const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // Empty / No Sub-Services States & Shimmer
  // ===========================================================================
  Widget _buildNoSubServicesCard(String displayTitle) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.category_outlined,
                size: 44,
                color: Colors.blue,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'لا توجد أقسام فرعية مضافة حالياً',
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'سيتم إضافة الأقسام الخاصة بخدمة $displayTitle قريباً، يرجى المحاولة لاحقاً.',
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                fontSize: 12.5,
                color: const Color(0xFF64748B),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton.icon(
                onPressed: () => controller.getService(controller.serviceId),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(
                  'تحديث القائمة',
                  style: GoogleFonts.cairo(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.blue,
                  side: const BorderSide(color: Colors.blue),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptySearchResult() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        children: [
          Icon(Icons.search_off_rounded, size: 52, color: Colors.grey.shade400),
          const SizedBox(height: 10),
          Text(
            'لم يتم العثور على قسم مطابق لـ "$_search"',
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF334155),
            ),
          ),
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: () {
              _searchController.clear();
              setState(() => _search = '');
            },
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(
              'عرض جميع الأقسام',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade200,
        highlightColor: Colors.grey.shade100,
        child: Row(
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 80,
                    height: 10,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: 150,
                    height: 14,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: 120,
                    height: 10,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 64,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
