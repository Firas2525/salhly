import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

import '../../../configs/app_colors.dart';
import '../../service/view/service_view.dart';
import '../controller/home_controller.dart';
import '../model/service_model.dart';

class GoldenServiceCard extends StatefulWidget {
  const GoldenServiceCard({super.key, required this.service, this.index = 0});

  final ServicesModel service;
  final int index;

  @override
  State<GoldenServiceCard> createState() => _GoldenServiceCardState();
}

class _GoldenServiceCardState extends State<GoldenServiceCard> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    const double cardWidth = 210.0;
    const double cardHeight = 116.0;
    final String serviceImageUrl = widget.service.fullImageUrl;

    return AnimatedScale(
      scale: _isPressed ? 0.96 : 1.0,
      duration: const Duration(milliseconds: 130),
      curve: Curves.easeOutCubic,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: () {
          HapticFeedback.selectionClick();
          Get.to(
            () => ServiceView(),
            arguments: {
              'serviceId': widget.service.id,
              'isGolden': true,
              'serviceTitle': widget.service.title,
            },
          );
        },
        child: Container(
          width: cardWidth,
          height: cardHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.35),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withValues(alpha: 0.35),
                blurRadius: 16,
                spreadRadius: 1,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: const Color(0xFF0284C7).withValues(alpha: 0.25),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              children: [
                // 1. Service Background Image (Covering the entire card)
                Positioned.fill(
                  child: serviceImageUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: serviceImageUrl,
                          cacheKey: serviceImageUrl,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          memCacheWidth: 600,
                          memCacheHeight: 400,
                          fadeInDuration: const Duration(milliseconds: 150),
                          fadeOutDuration: const Duration(milliseconds: 150),
                          useOldImageOnUrlChange: true,
                          placeholder: (_, __) => Shimmer.fromColors(
                            baseColor: const Color(0xFF0F172A),
                            highlightColor: const Color(0xFF1E293B),
                            child: Container(color: const Color(0xFF0F172A)),
                          ),
                          errorWidget: (_, __, ___) => Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topRight,
                                end: Alignment.bottomLeft,
                                colors: [Colors.blue, Color(0xFF0284C7)],
                              ),
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.handyman_rounded,
                                color: Colors.white38,
                                size: 36,
                              ),
                            ),
                          ),
                        )
                      : Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: [Colors.blue, Color(0xFF0284C7)],
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.handyman_rounded,
                              color: Colors.white38,
                              size: 36,
                            ),
                          ),
                        ),
                ),

                // 2. Header-Matching Blue Gradient Overlay (Emphasized on the right, clear on the left)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Colors.transparent,
                          Colors.blue.withValues(alpha: 0.12),
                          const Color(0xFF0284C7).withValues(alpha: 0.45),
                          const Color(0xFF0369A1).withValues(alpha: 0.78),
                        ],
                        stops: const [0.0, 0.28, 0.65, 1.0],
                      ),
                    ),
                  ),
                ),

                // 3. Top Layer: Badges, Title & Content
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Top Row: Featured Badge + Arrow Button
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // "خدمة مميزة" Pill Badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.20),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.45),
                                width: 0.9,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF0284C7,
                                  ).withValues(alpha: 0.3),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.auto_awesome_rounded,
                                  color: Color(0xFFFDE047),
                                  size: 12,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'مميزة',
                                  style: GoogleFonts.cairo(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    height: 1.1,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Quick Action Glass Pill
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.25),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.45),
                                width: 0.8,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF0369A1,
                                  ).withValues(alpha: 0.35),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1.5),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.arrow_outward_rounded,
                              size: 13,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),

                      // Bottom Area: Prominent Title
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2.0),
                        child: Text(
                          widget.service.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.cairo(
                            fontSize: 16.0,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            height: 1.2,
                            shadows: [
                              Shadow(
                                color: const Color(0xFF075985).withValues(alpha: 0.90),
                                blurRadius: 6,
                                offset: const Offset(0, 1.5),
                              ),
                            ],
                          ),
                        ),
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
}
