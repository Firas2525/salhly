import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'package:salhly/configs/app_colors.dart';
import 'package:salhly/core/utils/assets_manager.dart';
import 'package:salhly/core/utils/ui_utils.dart';
import 'package:salhly/core/widgets/expandable_order_card.dart';
import 'package:salhly/core/widgets/order_card_parts.dart';
import 'package:salhly/features/home/view/about_contact_view.dart';
import 'package:salhly/features/home/widgets/animated_logo.dart';
import 'package:salhly/features/notifications/view/notifications_page.dart';

import '../controller/home_worker_controller.dart';
import '../model/maintenance_order_model.dart';
import 'create_worker_maintenance_view.dart';
import 'order_detail_worker_view.dart';
import 'worker_profile_view.dart';

class HomeWorkerView extends StatefulWidget {
  const HomeWorkerView({super.key});

  @override
  State<HomeWorkerView> createState() => _HomeWorkerViewState();
}

class _HomeWorkerViewState extends State<HomeWorkerView>
    with WidgetsBindingObserver {
  late final HomeWorkerController controller;
  int _currentIndex = 0;
  final Set<int> _expandedIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    controller = Get.isRegistered<HomeWorkerController>()
        ? Get.find<HomeWorkerController>()
        : Get.put(HomeWorkerController());
    controller.startAutoRefresh();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        controller.refreshAllOrders(silent: true);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      controller.refreshAllOrders(silent: true);
      controller.startAutoRefresh();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      controller.stopAutoRefresh();
    }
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

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        SystemNavigator.pop();
        return false;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: IndexedStack(
          index: _currentIndex,
          children: [
            _buildOrdersTab(),
            const WorkerProfileView(showAppBar: false),
          ],
        ),
        bottomNavigationBar: _buildBottomNav(),
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, -3),
          ),
        ],
        border: const Border(
          top: BorderSide(color: Color(0xFFE2E8F0), width: 1),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(
                index: 0,
                icon: Icons.assignment_outlined,
                activeIcon: Icons.assignment_rounded,
                label: 'طلبات الصيانة',
              ),
              _buildNavItem(
                index: 1,
                icon: Icons.person_outline_rounded,
                activeIcon: Icons.person_rounded,
                label: 'الملف الشخصي',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
  }) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          _currentIndex = index;
        });
        controller.refreshAllOrders(silent: true);
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              color: isSelected ? Colors.blue : const Color(0xFF94A3B8),
              size: 22,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? Colors.blue : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrdersTab() {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        centerTitle: true,
        automaticallyImplyLeading: false,
        elevation: 2,
        shadowColor: Colors.blue.withOpacity(0.25),
        backgroundColor: Colors.blue,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
        ),
        title: Text(
          'طلبات الفني',
          style: GoogleFonts.cairo(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 17.5,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'تسجيل صيانة خارجية',
            onPressed: () async {
              await Get.to(() => const CreateWorkerMaintenanceView());
              controller.refreshAllOrders(silent: true);
            },
            icon: const Icon(
              Icons.add_task_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          IconButton(
            tooltip: 'الإشعارات',
            onPressed: () async {
              await Get.to(() => const NotificationsPage());
              controller.refreshAllOrders(silent: true);
            },
            icon: const Icon(
              Icons.notifications_outlined,
              color: Colors.white,
              size: 24,
            ),
          ),
        ],
      ),
      body: GetBuilder<HomeWorkerController>(
        builder: (ctrl) {
          final items = ctrl.filteredOrders;

          return Column(
            children: [
              // Filter Chips Row
              Container(
                width: double.infinity,
                color: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      _buildFilterChip(
                        label: 'الكل',
                        count: ctrl.totalCount,
                        isSelected: ctrl.selectedFilter == 'all',
                        color: Colors.blue,
                        onTap: () => ctrl.setFilter('all'),
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'قيد الانتظار',
                        count: ctrl.pendingCount,
                        isSelected: ctrl.selectedFilter == 'pending',
                        color: const Color(0xFF4B6CF7),
                        onTap: () => ctrl.setFilter('pending'),
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'موافق عليها',
                        count: ctrl.approvedCount,
                        isSelected: ctrl.selectedFilter == 'approved',
                        color: const Color(0xFF2563EB),
                        onTap: () => ctrl.setFilter('approved'),
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'مكتملة (مدفوعة)',
                        count: ctrl.completedPaidCount,
                        isSelected: ctrl.selectedFilter == 'completed_paid',
                        color: const Color(0xFF16A34A),
                        onTap: () => ctrl.setFilter('completed_paid'),
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'مكتملة (غير مدفوعة)',
                        count: ctrl.completedUnpaidCount,
                        isSelected: ctrl.selectedFilter == 'completed_unpaid',
                        color: const Color(0xFFEA580C),
                        onTap: () => ctrl.setFilter('completed_unpaid'),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),

              // Orders List
              Expanded(
                child: RefreshIndicator(
                  color: Colors.blue,
                  backgroundColor: Colors.white,
                  onRefresh: () => ctrl.refreshAllOrders(silent: true),
                  child: ctrl.isLoading
                      ? ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          itemCount: 4,
                          itemBuilder: (context, index) => _buildSkeletonCard(),
                        )
                      : items.isEmpty
                      ? _buildEmptyState(ctrl.selectedFilter)
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            return _buildOrderCard(items[index], ctrl);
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
                    ? Colors.white.withOpacity(0.25)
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

  Widget _buildOrderCard(
    MaintenanceOrderModel order,
    HomeWorkerController ctrl,
  ) {
    final statusColor = _getStatusColor(
      order.status,
      isPaymentProcessed: order.isPaymentProcessed,
    );
    final statusText = _getStatusText(
      order.status,
      isPaymentProcessed: order.isPaymentProcessed,
    );
    final s = order.status.toLowerCase();
    final isPending = s.contains('pending') || s.contains('قيد');
    final isApproved = s.contains('approved') || s.contains('موافق');
    final isCompleted = s.contains('completed') || s.contains('مكتمل');
    final step = isPending
        ? 1
        : isApproved
        ? 2
        : isCompleted
        ? 3
        : 0;

    Widget actionBar;
    if (isPending) {
      actionBar = SizedBox(
        width: double.infinity,
        child: OrderActionButton(
          label: 'قبول الطلب',
          icon: Icons.check_circle_rounded,
          color: const Color(0xFF16A34A),
          onPressed: () => ctrl.approveOrder(order.id),
        ),
      );
    } else if (isApproved) {
      actionBar = Row(
        children: [
          Expanded(
            child: OrderActionButton(
              label: 'تفاصيل وإنهاء الطلب',
              icon: Icons.arrow_outward_rounded,
              onPressed: () async {
                await Get.to(() => OrderDetailWorkerView(order: order));
                ctrl.refreshAllOrders(silent: true);
              },
            ),
          ),
          const SizedBox(width: 8),
          OrderActionButton(
            label: 'إلغاء',
            icon: Icons.close_rounded,
            color: const Color(0xFFDC2626),
            outlined: true,
            onPressed: () {
              showConfirmDialog(
                title: 'إلغاء الطلب',
                middleText: 'هل أنت متأكد من رغبتك بإلغاء هذا الطلب؟',
                onConfirm: () => ctrl.rejectOrder(order.id),
                onCancel: () {},
                confirmText: 'نعم، إلغاء',
                cancelText: 'تراجع',
              );
            },
          ),
        ],
      );
    } else {
      actionBar = SizedBox(
        width: double.infinity,
        child: OrderActionButton(
          label: 'عرض التقرير',
          icon: Icons.description_rounded,
          onPressed: () async {
            await Get.to(() => OrderDetailWorkerView(order: order));
            ctrl.refreshAllOrders(silent: true);
          },
        ),
      );
    }

    final hasCoupon = order.hasCoupon;
    final couponTag = order.couponDiscountDisplay != null
        ? 'خصم ${order.couponDiscountDisplay}'
        : (order.couponCode != null && order.couponCode!.isNotEmpty
            ? 'كوبون ${order.couponCode}'
            : null);

    return ExpandableOrderCard(
      id: order.id,
      typeLabel: 'صيانة',
      title: order.serviceName.isNotEmpty ? order.serviceName : 'طلب صيانة',
      subtitle: order.fullName.isNotEmpty ? order.fullName : 'عميل صلحلي',
      dateText: order.createdAt != null
          ? _formatDateTime(order.createdAt!)
          : null,
      statusText: statusText,
      statusColor: statusColor,
      priceTag: hasCoupon ? couponTag : null,
      priceTagColor: const Color(0xFF059669),
      leadingIcon: _getStatusIcon(
        order.status,
        isPaymentProcessed: order.isPaymentProcessed,
      ),
      progressStep: step,
      isExpanded: _expandedIds.contains(order.id),
      onToggle: () => _toggleExpand(order.id),
      metaItems: [
        if (order.subServiceName.isNotEmpty)
          OrderMetaItem(
            icon: Icons.build_rounded,
            label: 'الخدمة الفرعية',
            value: order.subServiceName,
          ),
        if (!isPending && order.phoneNumber.isNotEmpty)
          OrderMetaItem(
            icon: Icons.phone_rounded,
            label: 'هاتف العميل',
            value: order.phoneNumber,
          ),
        if (hasCoupon)
          OrderMetaItem(
            icon: Icons.confirmation_number_rounded,
            label: 'كوبون الخصم',
            value: order.couponDiscountDisplay != null
                ? '${(order.couponCode != null && order.couponCode!.isNotEmpty) ? order.couponCode : "كوبون"} (خصم ${order.couponDiscountDisplay})'
                : (order.couponCode ?? ''),
            valueColor: const Color(0xFF059669),
          ),
      ],
      address: order.address,
      description: order.description,
      paymentBanner: isCompleted
          ? OrderPaymentBanner(
              isPaid: order.isPaymentProcessed,
              amount: order.amountPaid,
            )
          : null,
      actionBar: actionBar,
    );
  }

  Widget _buildEmptyState(String filter) {
    String title = 'لا توجد طلبات حالياً';
    String subtitle = 'ستظهر لك هنا الطلبات المسندة إليك فور ورودها';
    if (filter == 'pending') {
      title = 'لا توجد طلبات قيد الانتظار';
      subtitle = 'لا توجد طلبات جديدة بانتظار الموافقة حالياً';
    } else if (filter == 'approved') {
      title = 'لا توجد طلبات موافق عليها';
      subtitle = 'قم بقبول الطلبات الجديدة لتبدأ العمل عليها';
    } else if (filter == 'completed') {
      title = 'لا توجد طلبات مكتملة بعد';
      subtitle = 'الطلبات المنجزة ستظهر هنا مع تفاصيل التقرير';
    }

    return ListView(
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
                    color: Colors.blue.withOpacity(0.08),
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
                  title,
                  style: GoogleFonts.cairo(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: GoogleFonts.cairo(
                    fontSize: 12.5,
                    color: Colors.grey.shade600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSkeletonCard() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 140,
                  height: 18,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                Container(
                  width: 70,
                  height: 22,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: 180,
              height: 14,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status, {bool isPaymentProcessed = false}) {
    final s = status.toLowerCase();
    if (s.contains('pending') || s.contains('قيد')) {
      return const Color(0xFF4B6CF7);
    } else if (s.contains('approved') || s.contains('موافق')) {
      return const Color(0xFF2563EB);
    } else if (s.contains('completed') || s.contains('مكتمل')) {
      return isPaymentProcessed
          ? const Color(0xFF16A34A)
          : const Color(0xFFEA580C);
    } else if (s.contains('cancel') || s.contains('ملغ')) {
      return const Color(0xFF64748B);
    }
    return Colors.blue;
  }

  IconData _getStatusIcon(String status, {bool isPaymentProcessed = false}) {
    final s = status.toLowerCase();
    if (s.contains('pending') || s.contains('قيد')) {
      return Icons.schedule_rounded;
    } else if (s.contains('approved') || s.contains('موافق')) {
      return Icons.handyman_rounded;
    } else if (s.contains('completed') || s.contains('مكتمل')) {
      return isPaymentProcessed
          ? Icons.verified_rounded
          : Icons.fact_check_rounded;
    } else if (s.contains('cancel') || s.contains('ملغ')) {
      return Icons.cancel_outlined;
    }
    return Icons.build_circle_outlined;
  }

  String _getStatusText(String status, {bool isPaymentProcessed = false}) {
    final s = status.toLowerCase();
    if (s.contains('pending') || s.contains('قيد')) {
      return 'قيد الانتظار';
    } else if (s.contains('approved') || s.contains('موافق')) {
      return 'موافق عليه';
    } else if (s.contains('completed') || s.contains('مكتمل')) {
      return isPaymentProcessed ? 'مكتمل (مدفوع)' : 'مكتمل (غير مدفوع)';
    } else if (s.contains('cancel') || s.contains('ملغ')) {
      return 'ملغي';
    }
    return status;
  }

  String _formatDateTime(DateTime dt) {
    try {
      return DateFormat('yyyy/MM/dd - hh:mm a', 'ar').format(dt.toLocal());
    } catch (_) {
      try {
        return DateFormat('yyyy-MM-dd HH:mm').format(dt.toLocal());
      } catch (_) {
        return dt.toString().split('.')[0];
      }
    }
  }
}
