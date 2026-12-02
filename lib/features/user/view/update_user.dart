import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:salhly/app.dart';
import 'package:salhly/features/user/controller/user_controller.dart';
import 'package:salhly/models/user_model.dart';
import '../../../../configs/app_colors.dart';
import 'widgets/BuildTextFormField.dart';

class UpdateUser extends StatefulWidget {
  final UserModel? userData;
  final bool isFromNav;

  const UpdateUser({super.key, this.userData, this.isFromNav = false});

  @override
  State<UpdateUser> createState() => _UpdateUserState();
}

class _UpdateUserState extends State<UpdateUser> {
  final controller = Get.put(UserController());
  bool showPassword = false;

  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    if (widget.userData != null) {
      controller.populateUserData(widget.userData!, notify: false);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.getUser();
      });
    }
  }

  void _showImageSourceSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'تغيير الصورة الشخصية',
                  style: GoogleFonts.cairo(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 16),
                _buildSheetOption(
                  icon: Icons.photo_library_rounded,
                  iconColor: const Color(0xFF0284C7),
                  title: 'اختيار من المعرض',
                  subtitle: 'تصفح الصور المحفوظة في جهازك',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    controller.pickImage(source: ImageSource.gallery);
                  },
                ),
                const SizedBox(height: 10),
                _buildSheetOption(
                  icon: Icons.camera_alt_rounded,
                  iconColor: const Color(0xFF10B981),
                  title: 'التقاط صورة بالكاميرا',
                  subtitle: 'استخدم الكاميرا لالتقاط صورة جديدة',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    controller.pickImage(source: ImageSource.camera);
                  },
                ),
                if (controller.imageFile != null) ...[
                  const SizedBox(height: 10),
                  _buildSheetOption(
                    icon: Icons.close_rounded,
                    iconColor: const Color(0xFFDC2626),
                    title: 'إلغاء الصورة المختارة',
                    subtitle: 'العودة إلى الصورة السابقة',
                    onTap: () {
                      Navigator.of(ctx).pop();
                      controller.clearSelectedImage();
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSheetOption({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.cairo(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF1E293B),
                      ),
                    ),
                    Text(
                      subtitle,
                      style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: Color(0xFF94A3B8),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDefaultAvatar(bool isWorker) {
    if (isWorker) {
      return Container(
        color: Colors.white,
        alignment: Alignment.center,
        child: const Icon(
          Icons.engineering_rounded,
          size: 54,
          color: Colors.blue,
        ),
      );
    }
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),
      child: Image.asset(
        'assets/images/logo2.png',
        fit: BoxFit.contain,
      ),
    );
  }

  Widget _buildProfileImagePicker(UserController controller) {
    final isWorker = App.prefs.getString('type') == '3';
    final remoteImageUrl = UserModel.normalizeImageUrl(
      controller.currentUserImage,
    );
    final hasAnyImage =
        controller.imageFile != null || remoteImageUrl != null;

    return Column(
      children: [
        GestureDetector(
          onTap: () => _showImageSourceSheet(context),
          child: Stack(
            alignment: Alignment.bottomRight,
            children: [
              Container(
                width: 124,
                height: 124,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.withOpacity(0.16),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                  border: Border.all(
                    color: Colors.blue.withOpacity(0.35),
                    width: 3,
                  ),
                ),
                child: ClipOval(
                  child: controller.imageFile != null
                      ? Image.file(
                          controller.imageFile!,
                          width: 120,
                          height: 120,
                          fit: BoxFit.cover,
                        )
                      : remoteImageUrl != null
                          ? CachedNetworkImage(
                              imageUrl: remoteImageUrl,
                              width: 120,
                              height: 120,
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Container(
                                color: Colors.white,
                                alignment: Alignment.center,
                                child: const SizedBox(
                                  width: 26,
                                  height: 26,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.blue,
                                  ),
                                ),
                              ),
                              errorWidget: (_, __, ___) =>
                                  _buildDefaultAvatar(isWorker),
                            )
                          : _buildDefaultAvatar(isWorker),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2196F3), Color(0xFF0284C7)],
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.5),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0284C7).withOpacity(0.35),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.camera_alt_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: () => _showImageSourceSheet(context),
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFF0284C7),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          icon: const Icon(Icons.edit_outlined, size: 16),
          label: Text(
            hasAnyImage ? 'تغيير الصورة الشخصية' : 'إضافة صورة شخصية',
            style: GoogleFonts.cairo(
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();

    return PopScope(
      canPop: !widget.isFromNav,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          elevation: 0,
          shadowColor: Colors.transparent,
          backgroundColor: Colors.blue,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          centerTitle: true,
          title: Text(
            widget.isFromNav ? 'حسابي' : 'تعديل الملف الشخصي',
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
        body: GetBuilder<UserController>(
          builder: (controller) {
            if (controller.isLoading) {
              return Center(
                child: CircularProgressIndicator(
                  color: AppColors.four,
                  strokeWidth: 4,
                ),
              );
            }

            return LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24.0,
                    vertical: 20.0,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 40,
                    ),
                    child: IntrinsicHeight(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            const SizedBox(height: 20),

                            // ========= الصورة الشخصية =========
                            _buildProfileImagePicker(controller),

                            const SizedBox(height: 24),

                            // ========= الحقول =========
                            BuildTextFormField(
                              hint: 'اسم المستخدم',
                              icon: Icons.person,
                              controller: controller.myName,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return "الرجاء إدخال اسم المستخدم";
                                }
                                if (value.length < 3) {
                                  return "الاسم يجب أن يكون 3 أحرف على الأقل";
                                }
                                return null;
                              },
                            ),

                            const SizedBox(height: 16),

                            BuildTextFormField(
                              hint: 'رقم الهاتف',
                              icon: Icons.phone_android,
                              controller: controller.myPhone,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return "الرجاء إدخال رقم الهاتف";
                                }
                                if (!value.startsWith("09")) {
                                  return "رقم الهاتف يجب أن يبدأ بـ 09";
                                }
                                if (value.length != 10) {
                                  return "رقم الهاتف يجب أن يكون 10 أرقام";
                                }
                                return null;
                              },
                            ),

                            const SizedBox(height: 32),

                            // ========= زر حفظ التغييرات =========
                            GestureDetector(
                              onTap: () {
                                if (_formKey.currentState!.validate()) {
                                  controller.updateUser(
                                    isFromNav: widget.isFromNav,
                                  );
                                }
                              },
                              child: Container(
                                height: 52,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF2196F3),
                                      Color(0xFF0284C7),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(
                                        0xFF0284C7,
                                      ).withOpacity(0.30),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Text(
                                    "حفظ التغييرات",
                                    style: GoogleFonts.cairo(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
