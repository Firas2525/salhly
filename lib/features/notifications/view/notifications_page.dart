import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:salhly/core/widgets/expandable_order_card.dart';
import 'package:salhly/core/widgets/order_card_parts.dart';
import 'package:salhly/features/home/exchange_requests/exchange_piece_detail_view.dart';
import 'package:salhly/features/home/sell_requests/sell_piece_detail_view.dart';
import 'package:salhly/features/notifications/controller/notifications_controller.dart';
import 'package:salhly/features/notifications/model/notification.dart';
import 'package:salhly/features/requests/view/request_detail_view_new.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final controller = Get.put(NotificationsController());
  final Set<int> _expandedIds = {};
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'all';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleExpand(int id) {
    setState(() {
      if (_expandedIds.contains(id)) {
        _expandedIds.remove(id);
      } else {
        _expandedIds.add(id);
      }
    });
  }

  void _handleNotificationTap(NotificationModel notification) {
    controller.markAsRead(notification.id);

    final type = (notification.type ?? '').toLowerCase();
    if (notification.targetId == null) return;

    if (type.contains('sell')) {
      Get.to(() => SellPieceDetailView(requestId: notification.targetId!));
    } else if (type.contains('exchange')) {
      Get.to(() => ExchangePieceDetailView(requestId: notification.targetId!));
    } else if (type.contains('maintenance')) {
      Get.to(() => RequestDetailView(requestId: notification.targetId!));
    }
  }

  bool _matchesFilter(NotificationModel n) {
    if (_selectedFilter == 'unread') {
      return !n.isRead;
    }
    final type = (n.type ?? '').toLowerCase();
    if (_selectedFilter == 'maintenance') {
      return type.contains('maintenance');
    }
    if (_selectedFilter == 'sell') {
      return type.contains('sell');
    }
    if (_selectedFilter == 'exchange') {
      return type.contains('exchange');
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        centerTitle: true,
        elevation: 0,
        shadowColor: Colors.transparent,
        backgroundColor: Colors.blue,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'الإشعارات',
          style: GoogleFonts.cairo(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 17,
          ),
        ),
        leading: canPop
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
      body: GetBuilder<NotificationsController>(
        builder: (ctrl) {
          final allList = ctrl.notifications;
          final unreadTotal = allList.where((n) => !n.isRead).length;
          final maintenanceTotal = allList
              .where((n) => (n.type ?? '').toLowerCase().contains('maintenance'))
              .length;
          final sellTotal = allList
              .where((n) => (n.type ?? '').toLowerCase().contains('sell'))
              .length;
          final exchangeTotal = allList
              .where((n) => (n.type ?? '').toLowerCase().contains('exchange'))
              .length;

          final items = allList.where((n) {
            if (!_matchesFilter(n)) return false;
            if (_searchQuery.isEmpty) return true;
            final query = _searchQuery.toLowerCase();
            final title = n.title.toLowerCase();
            final desc = n.description.toLowerCase();
            final target = (n.targetId ?? '').toString();
            return title.contains(query) ||
                desc.contains(query) ||
                target.contains(query);
          }).toList();

          return Column(
            children: [
              // Search Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  controller: _searchController,
                  textDirection: TextDirection.rtl,
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    color: const Color(0xFF0F172A),
                  ),
                  decoration: InputDecoration(
                    hintText: 'بحث في الإشعارات أو رقم الطلب...',
                    hintStyle: GoogleFonts.cairo(
                      fontSize: 12,
                      color: const Color(0xFF94A3B8),
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: Color(0xFF0284C7),
                      size: 20,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            icon: const Icon(
                              Icons.clear_rounded,
                              size: 18,
                              color: Color(0xFF64748B),
                            ),
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 0,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: const Color(0xFF0284C7).withValues(alpha: 0.25),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: const Color(0xFF0284C7).withValues(alpha: 0.25),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: Color(0xFF0284C7),
                        width: 1.5,
                      ),
                    ),
                  ),
                  onChanged: (value) =>
                      setState(() => _searchQuery = value.trim()),
                ),
              ),

              // Filter Chips Row
              Container(
                width: double.infinity,
                color: Colors.transparent,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      _buildFilterChip(
                        label: 'الكل',
                        count: allList.length,
                        isSelected: _selectedFilter == 'all',
                        color: Colors.blue,
                        onTap: () => setState(() => _selectedFilter = 'all'),
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'غير مقروءة',
                        count: unreadTotal,
                        isSelected: _selectedFilter == 'unread',
                        color: const Color(0xFF2563EB),
                        onTap: () => setState(() => _selectedFilter = 'unread'),
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'صيانة',
                        count: maintenanceTotal,
                        isSelected: _selectedFilter == 'maintenance',
                        color: const Color(0xFF0284C7),
                        onTap: () =>
                            setState(() => _selectedFilter = 'maintenance'),
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'بيع قطع',
                        count: sellTotal,
                        isSelected: _selectedFilter == 'sell',
                        color: const Color(0xFF16A34A),
                        onTap: () => setState(() => _selectedFilter = 'sell'),
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'استبدال قطع',
                        count: exchangeTotal,
                        isSelected: _selectedFilter == 'exchange',
                        color: const Color(0xFFD97706),
                        onTap: () =>
                            setState(() => _selectedFilter = 'exchange'),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),

              // Notification Items List
              Expanded(
                child: RefreshIndicator(
                  color: Colors.blue,
                  backgroundColor: Colors.white,
                  onRefresh: () => ctrl.refreshNotifications(),
                  child: ctrl.isLoading && ctrl.notifications.isEmpty
                      ? ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          itemCount: 4,
                          itemBuilder: (context, index) => _buildSkeletonCard(),
                        )
                      : items.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            SizedBox(
                              height: MediaQuery.of(context).size.height * 0.5,
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 80,
                                      height: 80,
                                      decoration: BoxDecoration(
                                        color: Colors.blue.withValues(
                                          alpha: 0.08,
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.notifications_none_rounded,
                                        size: 40,
                                        color: Colors.blue,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      _selectedFilter == 'all'
                                          ? 'لا توجد أي إشعارات حالياً'
                                          : 'لا توجد إشعارات في هذا القسم',
                                      style: GoogleFonts.cairo(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFF1E293B),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'سيظهر هنا كل إشعار وتحديث جديد على طلباتك وعروضك',
                                      style: GoogleFonts.cairo(
                                        fontSize: 12.5,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          controller: ctrl.scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 85),
                          itemCount:
                              items.length + (ctrl.isLoadingMore ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == items.length) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Center(
                                  child: SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Colors.blue,
                                    ),
                                  ),
                                ),
                              );
                            }
                            return _buildNotificationCard(items[index]);
                          },
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required int count,
    required bool isSelected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? color : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : const Color(0xFFE2E8F0),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? Colors.white : const Color(0xFF475569),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.25)
                    : Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: GoogleFonts.cairo(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _normalizeArabic(String text) {
    return text
        .replaceAll('إ', 'ا')
        .replaceAll('أ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .trim()
        .toLowerCase();
  }

  bool _isMaintenanceCompletedNotice(NotificationModel n) {
    final titleNorm = _normalizeArabic(n.title);
    final descNorm = _normalizeArabic(n.description);
    return titleNorm.contains('اتمام') ||
        (descNorm.contains('اتمام') && !titleNorm.contains('انتهاء'));
  }

  bool _isOrderFinishedNotice(NotificationModel n) {
    final titleNorm = _normalizeArabic(n.title);
    final descNorm = _normalizeArabic(n.description);
    return titleNorm.contains('انتهاء') ||
        (descNorm.contains('انتهاء') && !titleNorm.contains('اتمام'));
  }

  Widget _buildNotificationCard(NotificationModel n) {
    final isExpanded = _expandedIds.contains(n.id);
    final typeLabel = _getTypeLabel(n.type ?? '');
    final isCompletedNotice = _isMaintenanceCompletedNotice(n);
    final isFinishedNotice = !isCompletedNotice && _isOrderFinishedNotice(n);

    final Color typeColor;
    final IconData typeIcon;
    Color? cardBgColor;
    Color? cardBorderColor;
    Color? leadingAccentColor;

    if (isCompletedNotice) {
      // «تم إتمام طلب الصيانة» -> لون أخضر زمردي مميّز
      typeColor = const Color(0xFF16A34A);
      typeIcon = Icons.check_circle_rounded;
      cardBgColor = const Color(0xFFF0FDF4);
      cardBorderColor = const Color(0xFF86EFAC);
      leadingAccentColor = const Color(0xFF16A34A);
    } else if (isFinishedNotice) {
      // «تم الانتهاء من الطلب» -> لون بنفسجي أنيق مختلف
      typeColor = const Color(0xFF7C3AED);
      typeIcon = Icons.verified_rounded;
      cardBgColor = const Color(0xFFF5F3FF);
      cardBorderColor = const Color(0xFFC4B5FD);
      leadingAccentColor = const Color(0xFF7C3AED);
    } else {
      typeColor = _getColorForType(n.type ?? '');
      typeIcon = _getIconForType(n.type ?? '');
    }

    final hasTarget = n.targetId != null && n.targetId! > 0;
    final isUnread = !n.isRead;

    final statusText = isUnread ? 'جديد' : 'تمت القراءة';
    final statusColor = isUnread
        ? (leadingAccentColor ?? const Color(0xFF2563EB))
        : const Color(0xFF64748B);

    return ExpandableOrderCard(
      id: n.id,
      typeLabel: typeLabel,
      title: n.title,
      subtitle: hasTarget ? 'طلب مرتبط #$typeLabel' : null,
      priceTag: hasTarget ? 'طلب #${n.targetId}' : null,
      priceTagColor: typeColor,
      cardBackgroundColor: cardBgColor,
      cardBorderColor: cardBorderColor,
      leadingColor: leadingAccentColor,
      dateText: _formatShortDate(n.createdAt),
      statusText: statusText,
      statusColor: statusColor,
      leadingIcon: typeIcon,
      progressStep: isUnread ? 1 : 3,
      isExpanded: isExpanded,
      onToggle: () {
        if (isUnread) {
          controller.markAsRead(n.id);
        }
        _toggleExpand(n.id);
      },
      metaItems: [
        OrderMetaItem(
          icon: Icons.event_note_rounded,
          label: 'تاريخ الإشعار',
          value: _formatFullDateTime(n.createdAt),
        ),
        OrderMetaItem(
          icon: isUnread
              ? Icons.mark_email_unread_rounded
              : Icons.done_all_rounded,
          label: 'حالة القراءة',
          value: isUnread ? 'إشعار غير مقروء' : 'تمت القراءة',
          valueColor: statusColor,
        ),
        if (hasTarget)
          OrderMetaItem(
            icon: Icons.tag_rounded,
            label: 'رقم الطلب المرتبط',
            value: '#${n.targetId}',
            valueColor: typeColor,
          ),
      ],
      description: n.description,
      actionBar: hasTarget
          ? Row(
              children: [
                Expanded(
                  child: OrderActionButton(
                    label: 'فتح تفاصيل الطلب',
                    icon: Icons.arrow_outward_rounded,
                    onPressed: () => _handleNotificationTap(n),
                  ),
                ),
                if (isUnread) ...[
                  const SizedBox(width: 8),
                  OrderActionButton(
                    label: 'تحديد كمقروء',
                    icon: Icons.done_rounded,
                    outlined: true,
                    onPressed: () => controller.markAsRead(n.id),
                  ),
                ],
              ],
            )
          : (isUnread
              ? SizedBox(
                  width: double.infinity,
                  child: OrderActionButton(
                    label: 'تحديد كمقروء',
                    icon: Icons.done_all_rounded,
                    onPressed: () => controller.markAsRead(n.id),
                  ),
                )
              : null),
    );
  }

  Widget _buildSkeletonCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 70,
                height: 18,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              Container(
                width: 90,
                height: 22,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 140,
                      height: 16,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: 90,
                      height: 12,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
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

  IconData _getIconForType(String type) {
    final t = type.toLowerCase();
    if (t.contains('sell')) {
      return Icons.sell_rounded;
    } else if (t.contains('exchange')) {
      return Icons.swap_horiz_rounded;
    } else if (t.contains('maintenance')) {
      return Icons.build_rounded;
    }
    return Icons.notifications_active_rounded;
  }

  Color _getColorForType(String type) {
    final t = type.toLowerCase();
    if (t.contains('sell')) {
      return const Color(0xFF16A34A);
    } else if (t.contains('exchange')) {
      return const Color(0xFFD97706);
    } else if (t.contains('maintenance')) {
      return const Color(0xFF0284C7);
    }
    return const Color(0xFF64748B);
  }

  String _getTypeLabel(String type) {
    final t = type.toLowerCase();
    if (t.contains('sell')) {
      return 'بيع قطع';
    } else if (t.contains('exchange')) {
      return 'استبدال قطع';
    } else if (t.contains('maintenance')) {
      return 'صيانة';
    }
    return 'إشعار';
  }

  String _formatShortDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date);

      if (difference.inDays == 0) {
        if (difference.inHours == 0) {
          final mins = difference.inMinutes;
          return mins <= 1 ? 'الآن' : 'منذ $mins دقيقة';
        }
        return 'منذ ${difference.inHours} ساعة';
      } else if (difference.inDays == 1) {
        return 'أمس';
      } else if (difference.inDays < 7) {
        return 'منذ ${difference.inDays} أيام';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } catch (_) {
      return dateString;
    }
  }

  String _formatFullDateTime(String dateString) {
    try {
      final dt = DateTime.parse(dateString);
      final d = dt.day.toString().padLeft(2, '0');
      final m = dt.month.toString().padLeft(2, '0');
      final y = dt.year;
      final h = dt.hour.toString().padLeft(2, '0');
      final min = dt.minute.toString().padLeft(2, '0');
      return '$y/$m/$d - $h:$min';
    } catch (_) {
      return dateString;
    }
  }
}
