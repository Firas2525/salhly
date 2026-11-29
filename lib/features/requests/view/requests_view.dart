import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:salhly/core/utils/assets_manager.dart';
import 'package:salhly/core/widgets/expandable_order_card.dart';
import 'package:salhly/core/widgets/order_card_parts.dart';
import 'package:salhly/features/home/view/about_contact_view.dart';
import 'package:salhly/features/home/widgets/animated_logo.dart';
import 'package:salhly/features/requests/controller/requests_controller.dart';
import 'package:salhly/features/requests/model/request_model.dart';
import 'package:salhly/features/requests/view/request_detail_view_new.dart';

class RequestsView extends StatefulWidget {
  final bool isFromNav;
  const RequestsView({super.key, this.isFromNav = false});

  @override
  State<RequestsView> createState() => _RequestsViewState();
}

class _RequestsViewState extends State<RequestsView> {
  final controller = Get.put(RequestsController());
  final Set<int> _expandedIds = {};
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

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
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();

    return PopScope(
      canPop: !widget.isFromNav,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          centerTitle: true,
          elevation: 0,
          shadowColor: Colors.transparent,
          backgroundColor: Colors.blue,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          title: Text(
            'طلبات الصيانة',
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
      body: GetBuilder<RequestsController>(
        builder: (reqCtrl) {
          final items = reqCtrl.filteredRequests.where((r) {
            if (_searchQuery.isEmpty) return true;
            final query = _searchQuery.toLowerCase();
            final title = (r.service?.name ?? '').toLowerCase();
            final sub = (r.subService?.name ?? '').toLowerCase();
            final id = r.id.toString();
            return title.contains(query) ||
                sub.contains(query) ||
                id.contains(query);
          }).toList();

          return Column(
            children: [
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
                    hintText: 'بحث برقم الطلب أو اسم الخدمة...',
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
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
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
                  onChanged: (value) => setState(() => _searchQuery = value.trim()),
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
                        count: reqCtrl.requests.length,
                        isSelected: reqCtrl.selectedFilter == 'all',
                        color: Colors.blue,
                        onTap: () => reqCtrl.setFilter('all'),
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'قيد الانتظار',
                        count: reqCtrl.pendingCount,
                        isSelected: reqCtrl.selectedFilter == 'pending',
                        color: const Color(0xFF4B6CF7),
                        onTap: () => reqCtrl.setFilter('pending'),
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'موافق عليها',
                        count: reqCtrl.approvedCount,
                        isSelected: reqCtrl.selectedFilter == 'approved',
                        color: Colors.blue,
                        onTap: () => reqCtrl.setFilter('approved'),
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'مكتملة',
                        count: reqCtrl.completedCount,
                        isSelected: reqCtrl.selectedFilter == 'completed',
                        color: const Color(0xFF16A34A),
                        onTap: () => reqCtrl.setFilter('completed'),
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'ملغية',
                        count: reqCtrl.cancelledCount,
                        isSelected: reqCtrl.selectedFilter == 'cancelled',
                        color: const Color(0xFF64748B),
                        onTap: () => reqCtrl.setFilter('cancelled'),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),

              // Request Items List
              Expanded(
                child: RefreshIndicator(
                  color: Colors.blue,
                  backgroundColor: Colors.white,
                  onRefresh: () => reqCtrl.getRequests(),
                  child: reqCtrl.isLoading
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
                                        Icons.assignment_outlined,
                                        size: 40,
                                        color: Colors.blue,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      reqCtrl.selectedFilter == 'all'
                                          ? 'لا توجد أي طلبات حالياً'
                                          : 'لا توجد طلبات في هذا القسم',
                                      style: GoogleFonts.cairo(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFF1E293B),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'يمكنك تقديم طلب صيانة جديد من الصفحة الرئيسية',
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
                          controller: reqCtrl.scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 85),
                          itemCount:
                              items.length + (reqCtrl.isLoadingMore ? 1 : 0),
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
                            return _buildOrderCard(items[index]);
                          },
                        ),
                ),
              ),
            ],
          );
        },
      ),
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

  Widget _buildOrderCard(RequestModel r) {
    final isExpanded = _expandedIds.contains(r.id);
    final statusColor = _getStatusColor(
      r.status,
      isPaymentProcessed: r.isPaymentProcessed,
    );
    final statusText = _getStatusText(
      r.status,
      isPaymentProcessed: r.isPaymentProcessed,
    );
    final statusDate = r.currentStatusDate;
    final workerName = r.displayWorkerName;
    final hasCoupon = r.hasCoupon;
    final couponTag = r.couponDiscountDisplay != null
        ? 'خصم ${r.couponDiscountDisplay}'
        : (r.couponCode != null ? 'كوبون ${r.couponCode}' : null);

    return ExpandableOrderCard(
      id: r.id,
      typeLabel: 'صيانة',
      title: r.service?.name ?? 'طلب صيانة',
      subtitle: r.subService?.name,
      priceTag: hasCoupon ? couponTag : null,
      priceTagColor: const Color(0xFF059669),
      dateText: statusDate != null ? _formatShortDate(statusDate) : null,
      statusText: statusText,
      statusColor: statusColor,
      leadingIcon: _getStatusIcon(
        r.status,
        isPaymentProcessed: r.isPaymentProcessed,
      ),
      progressStep: _progressStep(r.status),
      isExpanded: isExpanded,
      onToggle: () => _toggleExpand(r.id),
      metaItems: [
        OrderMetaItem(
          icon: Icons.engineering_rounded,
          label: 'الفني المختص',
          value: workerName ?? 'لم يُحدد بعد',
          valueColor: workerName == null ? const Color(0xFF94A3B8) : null,
        ),
        if (hasCoupon)
          OrderMetaItem(
            icon: Icons.confirmation_num_rounded,
            label: 'كوبون الخصم',
            value: r.couponDiscountDisplay != null
                ? '${r.couponCode ?? "كوبون"} (خصم ${r.couponDiscountDisplay})'
                : (r.couponCode ?? ''),
            valueColor: const Color(0xFF059669),
          ),
        if (statusDate != null)
          OrderMetaItem(
            icon: Icons.event_note_rounded,
            label: 'آخر تحديث',
            value: _formatDateTime(statusDate),
          ),
      ],
      description: r.description,
      actionBar: SizedBox(
        width: double.infinity,
        child: OrderActionButton(
          label: 'فتح الطلب والتقرير الكامل',
          icon: Icons.arrow_outward_rounded,
          onPressed: () => Get.to(() => RequestDetailView(request: r)),
        ),
      ),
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
                width: 140,
                height: 16,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Container(
                width: 70,
                height: 22,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            height: 12,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }
}

Color _getStatusColor(String status, {bool isPaymentProcessed = false}) {
  final s = status.toLowerCase();
  if (s.contains('pending') || s.contains('قيد')) {
    return const Color(0xFF4B6CF7);
  }
  if (s.contains('approved') || s.contains('موافق')) {
    return Colors.blue;
  }
  if (s.contains('completed') || s.contains('مكتمل')) {
    return const Color(0xFF16A34A);
  }
  if (s.contains('cancel') ||
      s.contains('canceled') ||
      s.contains('reject') ||
      s.contains('rejected') ||
      s.contains('رفض') ||
      s.contains('ملغ')) {
    return const Color(0xFF64748B);
  }
  return Colors.blue;
}

String _getStatusText(String status, {bool isPaymentProcessed = false}) {
  final s = status.toLowerCase();
  if (s.contains('pending') || s.contains('قيد')) return 'قيد الانتظار';
  if (s.contains('approved') || s.contains('موافق')) return 'موافق عليه';
  if (s.contains('completed') || s.contains('مكتمل')) {
    return 'مكتمل';
  }
  if (s.contains('cancel') ||
      s.contains('canceled') ||
      s.contains('reject') ||
      s.contains('rejected') ||
      s.contains('رفض') ||
      s.contains('ملغ')) {
    return 'ملغي';
  }
  return status;
}

IconData _getStatusIcon(String status, {bool isPaymentProcessed = false}) {
  final s = status.toLowerCase();
  if (s.contains('pending') || s.contains('قيد')) {
    return Icons.schedule_rounded;
  }
  if (s.contains('approved') || s.contains('موافق')) {
    return Icons.handyman_rounded;
  }
  if (s.contains('completed') || s.contains('مكتمل')) {
    return Icons.verified_rounded;
  }
  if (s.contains('cancel') ||
      s.contains('canceled') ||
      s.contains('reject') ||
      s.contains('rejected') ||
      s.contains('رفض') ||
      s.contains('ملغ')) {
    return Icons.cancel_outlined;
  }
  return Icons.build_circle_outlined;
}

int _progressStep(String status) {
  final s = status.toLowerCase();
  if (s.contains('pending') || s.contains('قيد')) return 1;
  if (s.contains('approved') || s.contains('موافق')) return 2;
  if (s.contains('completed') || s.contains('مكتمل')) return 3;
  return 0;
}

String _formatShortDate(DateTime? dt) {
  if (dt == null) return '';
  final local = dt.toLocal();
  final y = local.year.toString();
  final m = local.month.toString().padLeft(2, '0');
  final d = local.day.toString().padLeft(2, '0');
  return '$y/$m/$d';
}

String _formatDateTime(DateTime? dt) {
  if (dt == null) return '';
  final local = dt.toLocal();
  final y = local.year.toString();
  final m = local.month.toString().padLeft(2, '0');
  final d = local.day.toString().padLeft(2, '0');

  final hour24 = local.hour;
  final hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
  final h = hour12.toString().padLeft(2, '0');
  final min = local.minute.toString().padLeft(2, '0');
  final period = hour24 >= 12 ? 'م' : 'ص';

  return '$y/$m/$d - $h:$min $period';
}
