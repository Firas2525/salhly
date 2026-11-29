import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/utils/phone_utils.dart';
import '../../../core/utils/ui_utils.dart';
import '../controller/home_controller.dart';
import '../model/contact_us_model.dart';

class AboutContactView extends StatefulWidget {
  const AboutContactView({super.key});

  @override
  State<AboutContactView> createState() => _AboutContactViewState();
}

class _AboutContactViewState extends State<AboutContactView> {
  late HomeController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.isRegistered<HomeController>()
        ? Get.find<HomeController>()
        : Get.put(HomeController());

    if (_controller.aboutUsModel == null) {
      _controller.getAboutUs();
    }
    if (_controller.contactUsModel == null) {
      _controller.getContactUs();
    }
  }

  Future<void> _launchUrl(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return;
    try {
      if (trimmed.startsWith('tel:')) {
        final phoneNumber = trimmed.substring(4);
        if (phoneNumber.isNotEmpty) {
          await dialPhoneNumber(phoneNumber);
          return;
        }
      }
      final uri = Uri.parse(
        trimmed.startsWith('http://') ||
                trimmed.startsWith('https://') ||
                trimmed.startsWith('tel:') ||
                trimmed.startsWith('mailto:')
            ? trimmed
            : 'https://$trimmed',
      );
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        showAppSnackbar('تنبيه', 'تعذر فتح الرابط');
      }
    } catch (_) {
      showAppSnackbar('تنبيه', 'تعذر فتح الرابط');
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF0284C7);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        centerTitle: true,
        elevation: 0,
        backgroundColor: primaryColor,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () {
            HapticFeedback.lightImpact();
            Get.back();
          },
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Colors.blue, Color(0xFF0284C7)],
            ),
          ),
        ),
        title: Text(
          'من نحن والتواصل',
          style: GoogleFonts.cairo(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18.5,
          ),
        ),
      ),
      body: GetBuilder<HomeController>(
        builder: (controller) {
          if (controller.isLoading &&
              controller.aboutUsModel == null &&
              controller.contactUsModel == null) {
            return const Center(
              child: CircularProgressIndicator(color: primaryColor),
            );
          }

          final aboutText = controller.aboutUsModel?.aboutUs ?? '';
          final contactData = controller.contactUsModel;

          return RefreshIndicator(
            color: primaryColor,
            onRefresh: () async {
              await controller.getAboutUs();
              await controller.getContactUs();
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                // 1. Prestigious Hero Brand Header Card
                _buildHeroBrandCard(),
                const SizedBox(height: 16),

                // 2. About Us Section
                if (aboutText.trim().isNotEmpty) ...[
                  _buildAboutSection(aboutText),
                  const SizedBox(height: 16),
                ],

                // 3. Contact Us Section
                if (contactData != null) ...[
                  _buildContactSection(contactData),
                  const SizedBox(height: 16),
                ],

                // 4. Value Pillars
                _buildValuePillars(),
                const SizedBox(height: 24),

                // 5. App Footer
                _buildFooter(),
              ],
            ),
          );
        },
      ),
    );
  }

  // ===========================================================================
  // 1. Hero Brand Header
  // ===========================================================================
  Widget _buildHeroBrandCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0284C7).withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          // Logo with modern halo border
          Container(
            height: 72,
            width: 72,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFBAE6FD), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withOpacity(0.12),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Image.asset(
              'assets/images/logo2.png',
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.handyman_rounded,
                color: Color(0xFF0284C7),
                size: 34,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // App Name
          Text(
            'صلحلي • Salhly',
            style: GoogleFonts.cairo(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 4),

          // Slogan
          Text(
            'منصتك الذكية والشاملة لخدمات الصيانة والبيع والاستبدال',
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 14),

          // Trust Badges Pill Row
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildTrustChip('فنيون معتمدون', Icons.verified_user_rounded),
              _buildTrustChip('ضمان حقيقي', Icons.shield_rounded),
              _buildTrustChip('سرعة استجابة', Icons.bolt_rounded),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTrustChip(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F9FF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFBAE6FD)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFF0284C7)),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0369A1),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 2. About Us Section
  // ===========================================================================
  Widget _buildAboutSection(String aboutText) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Title
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.business_rounded,
                  color: Color(0xFF0284C7),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'من نحن',
                      style: GoogleFonts.cairo(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      'رؤيتنا ورسالتنا في تقديم أفضل الخدمات',
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        color: const Color(0xFF64748B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 14),

          // About Text
          SelectableText(
            aboutText.trim(),
            style: GoogleFonts.cairo(
              fontSize: 13.5,
              height: 1.85,
              color: const Color(0xFF334155),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 3. Contact Us Section
  // ===========================================================================
  Widget _buildContactSection(ContactUsModel contactData) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Title
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.headset_mic_rounded,
                  color: Color(0xFF16A34A),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'تواصل معنا',
                      style: GoogleFonts.cairo(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      'يسعدنا دائماً تواصلكم والإجابة عن استفساراتكم',
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        color: const Color(0xFF64748B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Exact original contact icons (Phone, WhatsApp, Facebook, Instagram, Website)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                // Phone (اتصال)
                _buildContactIconItem(
                  label: 'اتصال',
                  iconWidget: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(48 * 0.3),
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF2196F3),
                          const Color(0xFF2196F3).withOpacity(0.85),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF2196F3).withOpacity(0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.phone,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                  onTap: () {
                    final phone = contactData.phoneNumber.trim();
                    if (phone.isNotEmpty) _launchUrl('tel:$phone');
                  },
                ),

                // WhatsApp (واتساب)
                _buildContactIconItem(
                  label: 'واتساب',
                  iconWidget: SizedBox(
                    height: 48,
                    width: 48,
                    child: Image.asset(
                      'assets/images/whats.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  onTap: () {
                    final wa = contactData.whatsAppNumber.trim();
                    if (wa.isNotEmpty) _launchUrl('https://wa.me/$wa');
                  },
                ),

                // Facebook (فيسبوك)
                _buildContactIconItem(
                  label: 'فيسبوك',
                  iconWidget: SizedBox(
                    height: 48,
                    width: 48,
                    child: Image.asset(
                      'assets/images/face.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  onTap: () {
                    final fb = contactData.facebook.trim();
                    if (fb.isNotEmpty) {
                      final url = fb.startsWith('http') ? fb : 'https://$fb';
                      _launchUrl(url);
                    }
                  },
                ),

                // Instagram (انستغرام)
                _buildContactIconItem(
                  label: 'انستغرام',
                  iconWidget: SizedBox(
                    height: 48,
                    width: 48,
                    child: Image.asset(
                      'assets/images/insta.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  onTap: () {
                    final ig = contactData.instagram.trim();
                    if (ig.isNotEmpty) {
                      final url = ig.startsWith('http') ? ig : 'https://$ig';
                      _launchUrl(url);
                    }
                  },
                ),

                // Website (الموقع)
                _buildContactIconItem(
                  label: 'الموقع',
                  iconWidget: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(48 * 0.3),
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF2196F3),
                          const Color(0xFF2196F3).withOpacity(0.85),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF2196F3).withOpacity(0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.web,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                  onTap: () {
                    final web = contactData.websiteLink.trim();
                    if (web.isNotEmpty) {
                      final url = web.startsWith('http') ? web : 'https://$web';
                      _launchUrl(url);
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _buildContactIconItem({
    required String label,
    required Widget iconWidget,
    required VoidCallback onTap,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              HapticFeedback.lightImpact();
              onTap();
            },
            child: iconWidget,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF334155),
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // 4. Value Pillars
  // ===========================================================================
  Widget _buildValuePillars() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'لماذا يختار عملاؤنا صلحلي؟',
            style: GoogleFonts.cairo(
              fontSize: 14.5,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 12),
          _buildPillarItem(
            icon: Icons.engineering_rounded,
            title: 'فنيون مؤهلون وموثوقون',
            desc: 'فحص خلفية وتدريب عالي المستوى لضمان أعلى درجات الأمان والكفاءة.',
          ),
          const SizedBox(height: 10),
          _buildPillarItem(
            icon: Icons.price_check_rounded,
            title: 'شفافية كاملة في الأسعار',
            desc: 'تسعير عادل وواضح بدون أي رسوم خفية مع معاينة مسبقة.',
          ),
          const SizedBox(height: 10),
          _buildPillarItem(
            icon: Icons.published_with_changes_rounded,
            title: 'مرونة البيع والاستبدال',
            desc: 'بيع قطعك المستعملة أو استبدالها بقطع مجددة بأفضل الأسعار المتاحة.',
          ),
        ],
      ),
    );
  }

  Widget _buildPillarItem({
    required IconData icon,
    required String title,
    required String desc,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: const Color(0xFFF0F9FF),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFBAE6FD)),
          ),
          child: Icon(icon, color: const Color(0xFF0284C7), size: 17),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1E293B),
                ),
              ),
              Text(
                desc,
                style: GoogleFonts.cairo(
                  fontSize: 11,
                  height: 1.45,
                  color: const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // 5. App Footer
  // ===========================================================================
  Widget _buildFooter() {
    return Center(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 6.5,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.02),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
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
                  'تطبيق صلحلي • الإصدار 1.0.3',
                  style: GoogleFonts.cairo(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'جميع الحقوق محفوظة © 2026',
            style: GoogleFonts.cairo(
              fontSize: 11,
              color: const Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }
}
