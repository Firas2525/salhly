import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:salhly/features/user/controller/user_controller.dart';
import '../../../../configs/app_colors.dart';

import 'widgets/BuildTextFormField.dart';

class UpdatePassword extends StatefulWidget {
  const UpdatePassword({super.key});

  @override
  State<UpdatePassword> createState() => _UpdatePasswordState();
}

class _UpdatePasswordState extends State<UpdatePassword> {
  final controller = Get.put(UserController());

  bool showCurrentPass = false;
  bool showNewPass = false;
  bool showConfirmPass = false;

  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.getUser();
    });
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
          'تعديل كلمة المرور',
          style: GoogleFonts.cairo(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18.5,
          ),
        ),
      ),
      body: GetBuilder<UserController>(
        builder: (controller) {
          if (controller.isLoading) {
            return const Center(
              child: CircularProgressIndicator(
                color: primaryColor,
                strokeWidth: 3,
              ),
            );
          }

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // App Lock Icon Badge
                  Container(
                    height: 80,
                    width: 80,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFE0F2FE), Color(0xFFF0F9FF)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFFBAE6FD), width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0284C7).withOpacity(0.12),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.lock_reset_rounded,
                        color: Color(0xFF0284C7),
                        size: 40,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Text(
                    'تعيين كلمة مرور جديدة',
                    style: GoogleFonts.cairo(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'احرص على اختيار كلمة مرور قوية تحتوي على أرقام وحروف',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(
                      fontSize: 12.5,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Card for Form Fields
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.02),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ========= كلمة المرور الحالية =========
                        Text(
                          'كلمة المرور الحالية',
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF334155),
                          ),
                        ),
                        const SizedBox(height: 8),
                        BuildTextFormField(
                          hint: 'أدخل كلمة المرور الحالية',
                          icon: Icons.lock_outline,
                          controller: controller.myCurrentPassword,
                          obscureText: !showCurrentPass,
                          suffixIcon: IconButton(
                            icon: Icon(
                              showCurrentPass
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: const Color(0xFF94A3B8),
                              size: 20,
                            ),
                            onPressed: () {
                              setState(() => showCurrentPass = !showCurrentPass);
                            },
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return "الرجاء إدخال كلمة المرور الحالية";
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 18),

                        // ========= كلمة المرور الجديدة =========
                        Text(
                          'كلمة المرور الجديدة',
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF334155),
                          ),
                        ),
                        const SizedBox(height: 8),
                        BuildTextFormField(
                          hint: 'أدخل كلمة المرور الجديدة',
                          icon: Icons.lock_outline_rounded,
                          controller: controller.myNewPassword,
                          obscureText: !showNewPass,
                          suffixIcon: IconButton(
                            icon: Icon(
                              showNewPass
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: const Color(0xFF94A3B8),
                              size: 20,
                            ),
                            onPressed: () {
                              setState(() => showNewPass = !showNewPass);
                            },
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return "الرجاء إدخال كلمة المرور الجديدة";
                            }
                            if (value.length < 6) {
                              return "كلمة المرور يجب أن لا تقل عن 6 خانات";
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 18),

                        // ========= تأكيد كلمة المرور =========
                        Text(
                          'تأكيد كلمة المرور الجديدة',
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF334155),
                          ),
                        ),
                        const SizedBox(height: 8),
                        BuildTextFormField(
                          hint: 'أعد إدخال كلمة المرور الجديدة',
                          icon: Icons.lock_outline_rounded,
                          controller: controller.myConfirmPassword,
                          obscureText: !showConfirmPass,
                          suffixIcon: IconButton(
                            icon: Icon(
                              showConfirmPass
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: const Color(0xFF94A3B8),
                              size: 20,
                            ),
                            onPressed: () {
                              setState(() => showConfirmPass = !showConfirmPass);
                            },
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return "الرجاء تأكيد كلمة المرور";
                            }
                            if (value != controller.myNewPassword.text) {
                              return "كلمتا المرور غير متطابقتين";
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ========= زر حفظ التغييرات =========
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        if (_formKey.currentState!.validate()) {
                          controller.updatePassword();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        elevation: 2,
                        shadowColor: primaryColor.withOpacity(0.35),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        "حفظ التغييرات",
                        style: GoogleFonts.cairo(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
