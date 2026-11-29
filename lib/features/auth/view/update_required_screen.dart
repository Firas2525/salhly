import 'package:flutter/material.dart';
import 'dart:io';

import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher_string.dart';
import '../../../core/utils/ui_utils.dart';

class UpdateRequiredScreen extends StatelessWidget {
  final String? androidLink;
  final String? iosLink;

  const UpdateRequiredScreen({super.key, this.androidLink, this.iosLink});

  @override
  Widget build(BuildContext context) {
    const headerBlue = Color(0xFF0284C7);

    return PopScope(
      canPop: false, // Disable back button
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo with header blue pedestal
                  Container(
                    width: 110,
                    height: 110,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F9FF),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: const Color(0xFFBAE6FD), width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: headerBlue.withOpacity(0.08),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Image.asset(
                      'assets/images/logo2.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.system_update_rounded,
                        size: 50,
                        color: headerBlue,
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 32),
                  
                  // Title
                  Text(
                    'تحديث مطلوب',
                    style: GoogleFonts.cairo(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0F172A),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Description
                  Text(
                    'يتطلب التطبيق نسخة أحدث للعمل بشكل صحيح.\nيرجى تحديث التطبيق للاستمتاع بأحدث الميزات وتحسينات الأمان.',
                    style: GoogleFonts.cairo(
                      fontSize: 14.5,
                      color: const Color(0xFF64748B),
                      height: 1.75,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  
                  const SizedBox(height: 36),
                  
                  // Info box using header blue
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F9FF),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFBAE6FD)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE0F2FE),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.info_outline_rounded,
                            size: 20,
                            color: headerBlue,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'لا يمكنك متابعة استخدام التطبيق بدون التحديث',
                            style: GoogleFonts.cairo(
                              fontSize: 13,
                              color: const Color(0xFF0369A1),
                              fontWeight: FontWeight.bold,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 28),

                  // Prominent Update Button using header blue gradient
                  Container(
                    width: double.infinity,
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Colors.blue, headerBlue],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: headerBlue.withOpacity(0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () async {
                          String? url;
                          if (Platform.isAndroid) {
                            url = androidLink ?? iosLink;
                          } else if (Platform.isIOS) {
                            url = iosLink ?? androidLink;
                          } else {
                            url = androidLink ?? iosLink;
                          }

                          if (url == null || url.isEmpty) {
                            showAppSnackbar('خطأ', 'رابط التحديث غير متوفر', isError: true);
                            return;
                          }

                          try {
                            await launchUrlString(url, mode: LaunchMode.externalApplication);
                          } catch (e) {
                            showAppSnackbar('خطأ', 'تعذر فتح الرابط');
                          }
                        },
                        child: Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.system_update_rounded, color: Colors.white, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                'تحديث الآن',
                                style: GoogleFonts.cairo(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Short supportive message
                  Text(
                    'ستتم إعادة توجيهك إلى متجر التطبيقات لإكمال التحديث.',
                    style: GoogleFonts.cairo(
                      fontSize: 12.5,
                      color: const Color(0xFF94A3B8),
                      height: 1.6,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
