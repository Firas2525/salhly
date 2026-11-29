import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:salhly/configs/app_colors.dart';
import 'package:salhly/core/utils/ui_utils.dart';
import 'package:salhly/features/home/controller/home_controller.dart';
import 'package:salhly/features/home/exchange_requests/exchange_requests_view.dart';
import 'package:salhly/features/home/sell_requests/sell_requests_view.dart';
import 'package:salhly/features/requests/view/requests_view.dart';
import 'package:salhly/features/user/view/update_password.dart';
import 'package:salhly/features/user/view/update_user.dart';
import 'package:salhly/services/version_service.dart';

import '../view/about_contact_view.dart';
import '../view/privacy_policy_view.dart';

class HomeDrawer extends StatelessWidget {
  const HomeDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: GetBuilder<HomeController>(
          builder: (homeCtrl) {
            return Column(
              children: [
                // 1. Header with Modern User Card
                _buildHeader(homeCtrl),

                // 2. Navigation Items List
                Expanded(
                  child: Material(
                    color: Colors.white,
                    child: ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 10,
                      ),
                      children: [
                        _buildTile(
                          icon: Icons.lock_reset_rounded,
                          title: 'تعديل كلمة المرور',
                          iconColor: const Color(0xFF0284C7),
                          onTap: () => Get.to(() => const UpdatePassword()),
                        ),
                        _buildTile(
                          icon: Icons.receipt_long_rounded,
                          title: 'طلبات الصيانة',
                          iconColor: const Color(0xFF0284C7),
                          onTap: () => Get.to(() => RequestsView()),
                        ),
                        _buildTile(
                          icon: Icons.sell_outlined,
                          title: 'طلبات البيع',
                          iconColor: const Color(0xFF0284C7),
                          onTap: () => Get.to(() => SellRequestsView()),
                        ),
                        _buildTile(
                          icon: Icons.published_with_changes_rounded,
                          title: 'طلبات الاستبدال',
                          iconColor: const Color(0xFF0284C7),
                          onTap: () => Get.to(() => ExchangeRequestsView()),
                        ),
                        _buildTile(
                          icon: Icons.manage_accounts_outlined,
                          title: 'تعديل بيانات الحساب',
                          iconColor: const Color(0xFF0284C7),
                          onTap: () => Get.to(
                            () => UpdateUser(userData: homeCtrl.user),
                          ),
                        ),
                        _buildTile(
                          icon: Icons.support_agent_rounded,
                          title: 'الشكاوى والمقترحات',
                          iconColor: const Color(0xFF0284C7),
                          onTap: () {
                            Get.back();
                            showComplaintBottomSheet(
                              contextTitle: 'الشكاوى والمقترحات العامة',
                            );
                          },
                        ),
                        _buildTile(
                          icon: Icons.info_outline_rounded,
                          title: 'من نحن والتواصل',
                          iconColor: const Color(0xFF0284C7),
                          onTap: () => Get.to(() => const AboutContactView()),
                        ),
                        _buildTile(
                          icon: Icons.privacy_tip_outlined,
                          title: 'سياسة الخصوصية',
                          iconColor: const Color(0xFF0284C7),
                          onTap: () => Get.to(() => const PrivacyPolicyView()),
                        ),

                        const SizedBox(height: 6),
                        const Divider(height: 1, color: Color(0xFFF1F5F9)),
                        const SizedBox(height: 6),

                        // Delete Account Tile
                        _buildTile(
                          icon: Icons.delete_outline_rounded,
                          title: 'حذف الحساب',
                          iconColor: Colors.redAccent,
                          textColor: Colors.redAccent,
                          onTap: () {
                            showConfirmDialog(
                              title: 'حذف الحساب',
                              middleText: 'هل أنت متأكد أنك تريد حذف الحساب نهائياً؟',
                              onConfirm: homeCtrl.deleteAccount,
                              onCancel: () {},
                              confirmText: 'نعم، حذف',
                              cancelText: 'إلغاء',
                            );
                          },
                        ),

                        const SizedBox(height: 10),

                        // Logout Button
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0284C7),
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () {
                              showConfirmDialog(
                                title: 'تسجيل خروج',
                                middleText: 'هل أنت متأكد من رغبتك في تسجيل الخروج؟',
                                onConfirm: homeCtrl.logout,
                                onCancel: () {},
                                confirmText: 'تسجيل خروج',
                                cancelText: 'إلغاء',
                              );
                            },
                            icon: const Icon(
                              Icons.logout_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                            label: Text(
                              'تسجيل خروج',
                              style: GoogleFonts.cairo(
                                color: Colors.white,
                                fontSize: 14.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        // 3. App Version Badge
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF16A34A),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  'إصدار التطبيق 1.0.3',
                                  style: GoogleFonts.cairo(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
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

  Widget _buildHeader(HomeController homeCtrl) {
    final image = homeCtrl.user?.image;
    final hasImage = image != null && image.isNotEmpty;
    final imageUrl = hasImage
        ? (image.startsWith('http')
            ? image
            : 'https://www.salhly.lareenmedco.com/storage/${image.startsWith('/') ? image.substring(1) : image}')
        : '';
    final phone = homeCtrl.user?.phone;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue, Color(0xFF0284C7)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      child: Row(
        children: [
          // User Avatar or App Logo
          Container(
            height: 60,
            width: 60,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.8), width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: hasImage
                  ? CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(color: Colors.white),
                      errorWidget: (_, __, ___) => Image.asset(
                        'assets/images/logo2.png',
                        fit: BoxFit.contain,
                      ),
                    )
                  : Image.asset(
                      'assets/images/logo2.png',
                      fit: BoxFit.contain,
                    ),
            ),
          ),
          const SizedBox(width: 14),

          // User Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  homeCtrl.user?.name ?? 'مستخدم صلحلي',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 16.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  (phone != null && phone.isNotEmpty)
                      ? phone
                      : 'مرحباً بك في صلحلي',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.cairo(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color iconColor = const Color(0xFF0284C7),
    Color textColor = const Color(0xFF1E293B),
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Icon(icon, color: iconColor, size: 19),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.cairo(
                      color: textColor,
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 12,
                  color: Color(0xFFCBD5E1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
