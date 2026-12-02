import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

export 'order_card_parts.dart';

/// Represents a key-value metadata item inside the expanded order ticket.
class OrderMetaItem {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const OrderMetaItem({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });
}

/// High-end, agency-crafted expandable order/request ticket card.
class ExpandableOrderCard extends StatelessWidget {
  final int id;
  final String typeLabel;
  final String title;
  final String? subtitle;
  final String? dateText;
  final String statusText;
  final Color statusColor;
  final IconData leadingIcon;
  final String? leadingImageUrl;

  /// Progress step: 1 = pending, 2 = approved/in-progress, 3 = completed, 0 = cancelled/rejected
  final int progressStep;
  final bool isExpanded;
  final VoidCallback onToggle;

  /// Optional price or highlight tag shown in the compact header
  final String? priceTag;
  final Color? priceTagColor;

  /// Optional visual tinting overrides for specialized cards (e.g. notifications)
  final Color? cardBackgroundColor;
  final Color? cardBorderColor;
  final Color? leadingColor;

  /// Expanded content fields
  final List<OrderMetaItem> metaItems;
  final String? description;
  final String? address;
  final Widget? customExpandedContent;
  final Widget? paymentBanner;
  final Widget? actionBar;

  const ExpandableOrderCard({
    super.key,
    required this.id,
    required this.typeLabel,
    required this.title,
    this.subtitle,
    this.dateText,
    required this.statusText,
    required this.statusColor,
    required this.leadingIcon,
    this.leadingImageUrl,
    required this.progressStep,
    required this.isExpanded,
    required this.onToggle,
    this.priceTag,
    this.priceTagColor,
    this.cardBackgroundColor,
    this.cardBorderColor,
    this.leadingColor,
    this.metaItems = const [],
    this.description,
    this.address,
    this.customExpandedContent,
    this.paymentBanner,
    this.actionBar,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveLeadingColor = leadingColor ?? statusColor;
    final effectiveBorderColor = isExpanded
        ? (leadingColor ?? statusColor).withValues(alpha: 0.55)
        : (cardBorderColor ?? const Color(0xFFE2E8F0));

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cardBackgroundColor ?? Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: effectiveBorderColor,
          width: isExpanded ? 1.5 : (cardBorderColor != null ? 1.2 : 1.0),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 8,
            spreadRadius: 0,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Material(
          color: Colors.transparent,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onToggle();
                },
                splashColor: effectiveLeadingColor.withValues(alpha: 0.06),
                highlightColor: effectiveLeadingColor.withValues(alpha: 0.03),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: effectiveLeadingColor.withValues(
                                alpha: 0.12,
                              ),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: effectiveLeadingColor.withValues(
                                  alpha: 0.25,
                                ),
                              ),
                            ),
                            child: Icon(
                              leadingIcon,
                              color: effectiveLeadingColor,
                              size: 17,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        title,
                                        style: GoogleFonts.cairo(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFF0F172A),
                                          height: 1.2,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: statusColor.withValues(
                                          alpha: 0.10,
                                        ),
                                        borderRadius: BorderRadius.circular(7),
                                        border: Border.all(
                                          color: statusColor.withValues(
                                            alpha: 0.20,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        statusText,
                                        style: GoogleFonts.cairo(
                                          color: statusColor,
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    Text(
                                      '$typeLabel #$id',
                                      style: GoogleFonts.cairo(
                                        color: const Color(0xFF0284C7),
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (dateText != null &&
                                        dateText!.isNotEmpty) ...[
                                      const SizedBox(width: 6),
                                      Text(
                                        '•',
                                        style: GoogleFonts.cairo(
                                          color: const Color(0xFF94A3B8),
                                          fontSize: 10,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          dateText!,
                                          style: GoogleFonts.cairo(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                            color: const Color(0xFF94A3B8),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (priceTag != null && priceTag!.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (priceTagColor ?? statusColor)
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: (priceTagColor ?? statusColor)
                                          .withValues(alpha: 0.25),
                                    ),
                                  ),
                                  child: Text(
                                    priceTag!,
                                    style: GoogleFonts.cairo(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: priceTagColor ?? statusColor,
                                    ),
                                  ),
                                )
                              else if (subtitle != null && subtitle!.isNotEmpty)
                                Text(
                                  subtitle!,
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF64748B),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    isExpanded ? 'إخفاء' : 'تفاصيل',
                                    style: GoogleFonts.cairo(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF94A3B8),
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(
                                    isExpanded
                                        ? Icons.keyboard_arrow_up_rounded
                                        : Icons.keyboard_arrow_down_rounded,
                                    size: 16,
                                    color: const Color(0xFF64748B),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // ── EXPANDED TICKET DETAILS ──
              AnimatedCrossFade(
                firstChild: const SizedBox(width: double.infinity, height: 0),
                secondChild: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Perforated Ticket Divider with Side Cutouts
                    SizedBox(
                      height: 18,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: CustomPaint(
                              size: const Size(double.infinity, 1),
                              painter: _DashedLinePainter(
                                color: const Color(0xFFCBD5E1),
                              ),
                            ),
                          ),
                          Positioned(
                            left: -9,
                            child: Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            right: -9,
                            child: Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Expanded Body Content
                    Container(
                      color: const Color(0xFFF8FAFC).withValues(alpha: 0.65),
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Full-Width Metadata Tiles (الفني المختص، آخر تحديث، وغيرها ممتدة على كامل العرض)
                          if (metaItems.isNotEmpty) ...[
                            ...metaItems.map((item) {
                              return Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(7),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF1F5F9),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        item.icon,
                                        size: 16,
                                        color: const Color(0xFF475569),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      '${item.label}:',
                                      style: GoogleFonts.cairo(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF64748B),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        item.value,
                                        style: GoogleFonts.cairo(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color:
                                              item.valueColor ??
                                              const Color(0xFF0F172A),
                                          height: 1.3,
                                        ),
                                        softWrap: true,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                            const SizedBox(height: 2),
                          ],

                          // Address Strip (ممتد على كامل العرض)
                          if (address != null && address!.isNotEmpty) ...[
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(7),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.location_on_rounded,
                                      size: 16,
                                      color: Color(0xFF0284C7),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'العنوان: ',
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      address!,
                                      style: GoogleFonts.cairo(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF334155),
                                        height: 1.3,
                                      ),
                                      softWrap: true,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 2),
                          ],

                          // Quote-Style Description Block
                          if (description != null &&
                              description!.trim().isNotEmpty) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Stack(
                                  children: [
                                    Positioned(
                                      top: 0,
                                      bottom: 0,
                                      right: 0,
                                      child: Container(
                                        width: 4,
                                        color: statusColor,
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        12,
                                        10,
                                        16,
                                        10,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'تفاصيل وملاحظات الطلب',
                                            style: GoogleFonts.cairo(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color: const Color(0xFF94A3B8),
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            description!,
                                            style: GoogleFonts.cairo(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                              color: const Color(0xFF1E293B),
                                              height: 1.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],

                          // Custom Expanded Content (e.g. Pieces list for Sell/Exchange)
                          if (customExpandedContent != null) ...[
                            customExpandedContent!,
                            const SizedBox(height: 10),
                          ],

                          // Payment Banner
                          if (paymentBanner != null) ...[
                            paymentBanner!,
                            const SizedBox(height: 12),
                          ],

                          // Action Bar
                          if (actionBar != null) actionBar!,
                        ],
                      ),
                    ),
                  ],
                ),
                crossFadeState: isExpanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 280),
                sizeCurve: Curves.easeOutCubic,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;

  _DashedLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    double startX = 0;
    const double dashWidth = 6;
    const double dashSpace = 4;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2;

    while (startX < size.width) {
      canvas.drawLine(Offset(startX, 0), Offset(startX + dashWidth, 0), paint);
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
