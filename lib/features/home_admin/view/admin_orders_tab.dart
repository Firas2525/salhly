import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';
import 'package:salhly/configs/app_colors.dart';
import 'package:salhly/core/utils/ui_utils.dart';
import 'package:salhly/core/widgets/expandable_order_card.dart';
import 'package:salhly/core/widgets/order_card_parts.dart';
import '../../home_worker/controller/home_worker_controller.dart';
import '../../home_worker/model/maintenance_order_model.dart';
import '../../home_worker/view/order_detail_worker_view.dart';

class AdminOrdersTab extends StatefulWidget {
  const AdminOrdersTab({super.key});

  @override
  State<AdminOrdersTab> createState() => _AdminOrdersTabState();
}

class _AdminOrdersTabState extends State<AdminOrdersTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late final HomeWorkerController _workerCtrl;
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
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    if (Get.isRegistered<HomeWorkerController>()) {
      _workerCtrl = Get.find<HomeWorkerController>();
    } else {
      _workerCtrl = Get.put(HomeWorkerController());
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        centerTitle: true,
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [AppColors.four, AppColors.four.withValues(alpha: 0.85)],
            ),
          ),
        ),
        automaticallyImplyLeading: false,
        title: Text(
          'إدارة طلبات الصيانة',
          style: GoogleFonts.cairo(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            tooltip: 'تحديث الطلبات',
            onPressed: () {
              _workerCtrl.refreshAllOrders();
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: GoogleFonts.cairo(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
          tabs: [
            GetBuilder<HomeWorkerController>(
              builder: (ctrl) => Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('قيد الانتظار'),
                    if (ctrl.pendingOrders.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      _buildCountBadge(
                        ctrl.pendingOrders.length,
                        Colors.redAccent,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            GetBuilder<HomeWorkerController>(
              builder: (ctrl) => Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('موافق عليها'),
                    if (ctrl.approvedOrders.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      _buildCountBadge(
                        ctrl.approvedOrders.length,
                        Colors.blueAccent,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            GetBuilder<HomeWorkerController>(
              builder: (ctrl) => Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('مكتملة'),
                    if (ctrl.completedOrders.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      _buildCountBadge(
                        ctrl.completedOrders.length,
                        Colors.green,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      body: GetBuilder<HomeWorkerController>(
        builder: (ctrl) {
          if (ctrl.isLoading) {
            return Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemCount: 4,
                itemBuilder: (context, index) {
                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(width: 160, height: 16, color: Colors.white),
                        const SizedBox(height: 10),
                        Container(width: 120, height: 12, color: Colors.white),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          height: 14,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          }

          return TabBarView(
            controller: _tabController,
            children: [
              _buildOrdersList(ctrl.pendingOrders, 'pending', ctrl),
              _buildOrdersList(ctrl.approvedOrders, 'approved', ctrl),
              _buildOrdersList(ctrl.completedOrders, 'completed', ctrl),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCountBadge(int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$count',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildOrdersList(
    List<MaintenanceOrderModel> orders,
    String status,
    HomeWorkerController ctrl,
  ) {
    Future<void> onRefresh() async {
      try {
        await ctrl.refreshAllOrders();
      } catch (_) {}
    }

    if (orders.isEmpty) {
      return RefreshIndicator(
        color: AppColors.four,
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: 80),
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.inbox_outlined,
                    size: 80,
                    color: Colors.grey.shade300,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'لا توجد طلبات',
                    style: GoogleFonts.cairo(
                      fontSize: 18,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.four,
      onRefresh: onRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 100),
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemCount: orders.length,
        itemBuilder: (context, index) {
          final order = orders[index];
          return _buildOrderCardWithAction(order);
        },
      ),
    );
  }

  Widget _buildOrderCardWithAction(MaintenanceOrderModel order) {
    final s = order.status.toLowerCase();
    final isPending = s.contains('pending') || s.contains('قيد');
    final isApproved = s.contains('approved') || s.contains('موافق');
    final isCompleted = s.contains('completed') || s.contains('مكتمل');

    Color statusColor;
    IconData icon;
    int step;
    if (isPending) {
      statusColor = const Color(0xFF4B6CF7);
      icon = Icons.schedule_rounded;
      step = 1;
    } else if (isApproved) {
      statusColor = const Color(0xFF2563EB);
      icon = Icons.handyman_rounded;
      step = 2;
    } else if (isCompleted) {
      statusColor = order.isPaymentProcessed
          ? const Color(0xFF16A34A)
          : const Color(0xFFEA580C);
      icon = Icons.verified_rounded;
      step = 3;
    } else {
      statusColor = const Color(0xFF64748B);
      icon = Icons.info_outline_rounded;
      step = 0;
    }

    Widget actionBar;
    if (isPending) {
      actionBar = SizedBox(
        width: double.infinity,
        child: OrderActionButton(
          label: 'قبول الطلب',
          icon: Icons.check_circle_rounded,
          color: const Color(0xFF16A34A),
          onPressed: () => _workerCtrl.approveOrder(order.id),
        ),
      );
    } else if (isApproved) {
      actionBar = Row(
        children: [
          Expanded(
            child: OrderActionButton(
              label: 'تفاصيل وإنهاء الطلب',
              icon: Icons.arrow_outward_rounded,
              onPressed: () =>
                  Get.to(() => OrderDetailWorkerView(order: order)),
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
                title: 'تأكيد',
                middleText: 'هل تريد إلغاء الطلب؟',
                onConfirm: () async {
                  await _workerCtrl.rejectOrder(order.id);
                },
                onCancel: () {},
                confirmText: 'نعم',
                cancelText: 'لا',
              );
            },
          ),
        ],
      );
    } else {
      actionBar = SizedBox(
        width: double.infinity,
        child: OrderActionButton(
          label: 'عرض التقرير والتفاصيل',
          icon: Icons.arrow_outward_rounded,
          onPressed: () => Get.to(() => OrderDetailWorkerView(order: order)),
        ),
      );
    }

    return ExpandableOrderCard(
      id: order.id,
      typeLabel: 'صيانة',
      title: order.serviceName.isNotEmpty ? order.serviceName : 'طلب صيانة',
      subtitle: order.fullName.isNotEmpty ? order.fullName : 'عميل صلحلي',
      dateText: order.createdAt != null
          ? order.createdAt!.toLocal().toString().split(' ')[0]
          : null,
      statusText: _getStatusText(
        order.status,
        isPaymentProcessed: order.isPaymentProcessed,
      ),
      statusColor: statusColor,
      leadingIcon: icon,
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

  String _getStatusText(String status, {bool isPaymentProcessed = false}) {
    final s = status.toLowerCase();
    if (s.contains('pending') || s.contains('قيد')) return 'قيد الانتظار';
    if (s.contains('approved') || s.contains('موافق')) return 'موافق عليه';
    if (s.contains('completed') || s.contains('مكتمل')) {
      return isPaymentProcessed ? 'مكتمل (مدفوع)' : 'مكتمل (غير مدفوع)';
    }
    return status;
  }
}
