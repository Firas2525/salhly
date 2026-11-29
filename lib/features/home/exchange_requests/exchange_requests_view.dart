import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:salhly/configs/app_colors.dart';
import 'package:salhly/core/widgets/expandable_order_card.dart';
import 'package:salhly/core/widgets/order_card_parts.dart';
import 'package:salhly/features/home/exchange_requests/exchange_piece_request_model.dart';
import 'package:salhly/features/home/exchange_requests/exchange_requests_controller.dart';
import 'exchange_piece_detail_view.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:photo_view/photo_view.dart';
import '../../../core/utils/ui_utils.dart';

class ExchangeRequestsView extends StatefulWidget {
  const ExchangeRequestsView({super.key});

  @override
  State<ExchangeRequestsView> createState() => _ExchangeRequestsViewState();
}

class MediaPreview extends StatefulWidget {
  final ExchangePieceImage? image;
  final String? voiceRecordUrl;

  const MediaPreview({super.key, this.image, this.voiceRecordUrl});

  @override
  State<MediaPreview> createState() => _MediaPreviewState();
}

class _MediaPreviewState extends State<MediaPreview> {
  late final AudioPlayer _player;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    _player.onPlayerComplete.listen((_) {
      setState(() => _isPlaying = false);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    if (_isPlaying) {
      await _player.stop();
      setState(() => _isPlaying = false);
    } else {
      if (widget.voiceRecordUrl != null) {
        try {
          await _player.play(UrlSource(widget.voiceRecordUrl!));
          setState(() => _isPlaying = true);
        } catch (e) {
          setState(() => _isPlaying = false);
          showAppSnackbar('خطأ', 'لا يمكن تشغيل الملف');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.image != null) {
      return GestureDetector(
        onTap: () {
          showDialog(
            context: context,
            builder: (context) => Dialog(
              insetPadding: EdgeInsets.zero,
              backgroundColor: Colors.black,
              child: Stack(
                children: [
                  PhotoView(
                    imageProvider: NetworkImage(widget.image!.imageUrl),
                    minScale: PhotoViewComputedScale.contained,
                    maxScale: PhotoViewComputedScale.covered * 3,
                  ),
                  Positioned(
                    top: 20,
                    right: 12,
                    child: IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 28,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.network(
            widget.image!.imageUrl,
            width: 110,
            height: 76,
            fit: BoxFit.fill,
            errorBuilder: (c, e, s) => Container(
              width: 110,
              height: 76,
              color: Colors.grey.shade200,
              child: const Icon(Icons.broken_image, color: Colors.grey),
            ),
          ),
        ),
      );
    }

    if (widget.voiceRecordUrl != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: _togglePlay,
              icon: Icon(
                _isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
                color: AppColors.four,
                size: 28,
              ),
            ),
            const SizedBox(width: 8),
            Text('تشغيل', style: GoogleFonts.cairo(fontSize: 13)),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

class _ExchangeRequestsViewState extends State<ExchangeRequestsView> {
  final controller = Get.put(ExchangeRequestsController());
  final Set<int> _expandedIds = {};

  void _toggleExpand(int id) {
    setState(() {
      if (_expandedIds.contains(id)) {
        _expandedIds.remove(id);
      } else {
        _expandedIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        centerTitle: true,
        elevation: 4,
        shadowColor: Colors.blue.withValues(alpha: 0.25),
        backgroundColor: Colors.blue,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'طلبات الاستبدال',
          style: GoogleFonts.cairo(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 17,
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
      body: GetBuilder<ExchangeRequestsController>(
        builder: (controller) {
          if (controller.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.blue),
            );
          }

          if (controller.requests.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.swap_horiz_rounded,
                      size: 40,
                      color: Colors.blue,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'لا توجد طلبات استبدال حالياً',
                    style: GoogleFonts.cairo(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            controller: controller.scrollController,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            itemCount:
                controller.requests.length + (controller.isLoadingMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == controller.requests.length) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: CircularProgressIndicator(color: Colors.blue),
                  ),
                );
              }
              final r = controller.requests[index];
              return _buildExchangeCard(r);
            },
          );
        },
      ),
    );
  }

  Widget _buildExchangeCard(ExchangePieceRequest r) {
    final firstPiece = r.pieces.isNotEmpty ? r.pieces.first : null;
    final firstImage = (firstPiece != null && firstPiece.images.isNotEmpty)
        ? firstPiece.images.first.imageUrl
        : null;
    final title =
        (firstPiece != null && firstPiece.description.trim().isNotEmpty)
        ? firstPiece.description.trim()
        : 'طلب استبدال قطعة';
    final est = firstPiece?.adminEstimatedPrice;
    final s = r.status.toLowerCase();
    final step = s == 'pending'
        ? 1
        : s == 'approved'
        ? 3
        : 0;

    return ExpandableOrderCard(
      id: r.id,
      typeLabel: 'استبدال',
      title: title,
      subtitle: r.pieces.length > 1 ? '${r.pieces.length} قطع' : null,
      priceTag: (est != null && est.isNotEmpty) ? '$est ل.س' : null,
      dateText: r.createdAt.toLocal().toString().split(' ')[0],
      statusText: _getStatusText(r.status),
      statusColor: _getStatusColor(r.status),
      leadingIcon: Icons.swap_horiz_rounded,
      leadingImageUrl: firstImage,
      progressStep: step,
      isExpanded: _expandedIds.contains(r.id),
      onToggle: () => _toggleExpand(r.id),
      metaItems: [
        if (r.user.name.isNotEmpty)
          OrderMetaItem(
            icon: Icons.person_rounded,
            label: 'صاحب الطلب',
            value: r.user.name,
          ),
        if (r.user.phone.isNotEmpty)
          OrderMetaItem(
            icon: Icons.phone_rounded,
            label: 'رقم التواصل',
            value: r.user.phone,
          ),
      ],
      description: r.adminNote,
      customExpandedContent: Column(
        children: r.pieces.asMap().entries.map((e) {
          final piece = e.value;
          final hasEst =
              piece.adminEstimatedPrice != null &&
              piece.adminEstimatedPrice!.isNotEmpty;
          return Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: Color(0xFF0F172A),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${e.key + 1}',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1.1,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'القطعة ${e.key + 1}',
                        style: GoogleFonts.cairo(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    if (hasEst)
                      Text(
                        '${piece.adminEstimatedPrice} ل.س',
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF0F766E),
                        ),
                      ),
                  ],
                ),
                if (piece.description.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    piece.description,
                    style: GoogleFonts.cairo(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF334155),
                      height: 1.5,
                    ),
                  ),
                ],
                if (piece.adminDescription != null &&
                    piece.adminDescription!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.admin_panel_settings_rounded,
                          size: 15,
                          color: Color(0xFF38BDF8),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            piece.adminDescription!,
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (piece.images.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: piece.images
                        .map((img) => MediaPreview(image: img))
                        .toList(),
                  ),
                ],
              ],
            ),
          );
        }).toList(),
      ),
      actionBar: SizedBox(
        width: double.infinity,
        child: OrderActionButton(
          label: 'فتح طلب الاستبدال الكامل',
          icon: Icons.arrow_outward_rounded,
          onPressed: () =>
              Get.to(() => ExchangePieceDetailView(requestId: r.id)),
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return const Color(0xFF4B6CF7);
      case 'approved':
        return const Color(0xFF16A34A);
      case 'rejected':
        return const Color(0xFFDC2626);
      default:
        return const Color(0xFF64748B);
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Icons.hourglass_empty_rounded;
      case 'approved':
        return Icons.check_circle_rounded;
      case 'rejected':
        return Icons.cancel_rounded;
      default:
        return Icons.help_outline_rounded;
    }
  }

  String _getStatusText(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'في الانتظار';
      case 'approved':
        return 'مقبول';
      case 'rejected':
        return 'مرفوض';
      default:
        return status;
    }
  }
}
