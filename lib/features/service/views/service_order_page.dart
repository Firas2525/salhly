import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:salhly/features/home/controller/home_controller.dart';
import 'package:salhly/features/service/controller/request_service_controller.dart';
import 'package:salhly/features/service/controller/service_controller.dart';
import 'package:salhly/features/service/model/service_model.dart';

class ServiceOrderPage extends StatefulWidget {
  final int serviceId;
  final int? subServiceId;
  final SubServiceModel? subService;
  final bool isGolden;
  final String? serviceTitle;
  final String? subServiceTitle;
  final String? serviceImage;

  const ServiceOrderPage({
    super.key,
    required this.serviceId,
    this.subServiceId,
    this.subService,
    this.isGolden = false,
    this.serviceTitle,
    this.subServiceTitle,
    this.serviceImage,
  });

  @override
  State<ServiceOrderPage> createState() => _ServiceOrderPageState();
}

class _ServiceOrderPageState extends State<ServiceOrderPage> {
  late RequestServiceController controller;
  bool _isGolden = false;
  String _resolvedServiceTitle = '';
  String _resolvedServiceImage = '';

  @override
  void initState() {
    super.initState();
    controller = Get.put(RequestServiceController());
    controller.selectedSubService = null;
    controller.serviceId = widget.serviceId;
    controller.selectedSubServiceId = widget.subServiceId;

    if (widget.subService != null) {
      controller.selectedSubService = widget.subService;
    } else if (widget.subServiceId != null) {
      if (Get.isRegistered<ServiceController>()) {
        final sCtrl = Get.find<ServiceController>();
        for (final s in sCtrl.subServices) {
          if (s.id == widget.subServiceId) {
            controller.selectedSubService = s;
            break;
          }
        }
      }
      if (controller.selectedSubService == null) {
        controller.loadSubServiceDetails(widget.serviceId, widget.subServiceId);
      }
    } else {
      if (Get.isRegistered<ServiceController>()) {
        final sCtrl = Get.find<ServiceController>();
        if (sCtrl.subServices.isNotEmpty) {
          controller.selectedSubService = sCtrl.subServices.first;
        }
      }
      if (controller.selectedSubService == null) {
        controller.loadSubServiceDetails(widget.serviceId, null);
      }
    }

    _isGolden = widget.isGolden || controller.selectedSubService?.isGolden == true;
    _resolvedServiceTitle = widget.serviceTitle ?? '';
    _resolvedServiceImage = widget.serviceImage ?? '';

    if (Get.isRegistered<HomeController>()) {
      final homeCtrl = Get.find<HomeController>();
      if (!_isGolden) {
        _isGolden = homeCtrl.goldenServices.any(
          (g) => g.id == widget.serviceId,
        );
      }
      if (_resolvedServiceTitle.isEmpty || _resolvedServiceImage.isEmpty) {
        final all = [...homeCtrl.goldenServices, ...homeCtrl.services];
        for (final s in all) {
          if (s.id == widget.serviceId) {
            if (_resolvedServiceTitle.isEmpty)
              _resolvedServiceTitle = s.title;
            if (_resolvedServiceImage.isEmpty)
              _resolvedServiceImage = s.image;
            break;
          }
        }
      }
    }
    controller.isGolden = _isGolden;
    print(
      "[SUBSERVICE_DEBUG] ServiceOrderPage init => serviceId=${widget.serviceId}, subServiceId=${widget.subServiceId}, isGolden=$_isGolden, orderFields=${controller.selectedSubService?.orderFields}, optionalOrderFields=${controller.selectedSubService?.optionalOrderFields}, orderFieldTitles=${controller.selectedSubService?.orderFieldTitles}, subServiceDescription=${controller.selectedSubService?.subServiceDescription}, notes=${controller.selectedSubService?.notes}",
    );
    controller.autoFillUserData();
  }

  @override
  void dispose() {
    Get.delete<RequestServiceController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Colors.blue;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.blue,
        title: Text(
          'طلب خدمة',
          style: GoogleFonts.cairo(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 17.5,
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
      body: GetBuilder<RequestServiceController>(
        builder: (ctrl) {
          return Stack(
            fit: StackFit.expand,
            children: [
              ScrollConfiguration(
                behavior: const ScrollBehavior().copyWith(overscroll: false),
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Top Service Summary Banner Card
                      _buildTopBanner(ctrl, primaryColor),
                      const SizedBox(height: 14),

                      // 2. Personal Information Card
                      if (ctrl.isFieldVisible('full_name') ||
                          ctrl.isFieldVisible('phone_number') ||
                          ctrl.isFieldVisible('address')) ...[
                        _buildPersonalInfoCard(ctrl, primaryColor),
                        const SizedBox(height: 14),
                      ],

                      // 3. Problem Description Card
                      if (ctrl.isFieldVisible('description')) ...[
                        _buildDescriptionCard(ctrl, primaryColor),
                        const SizedBox(height: 14),
                      ],

                      // 4. Attachments (Photos & Voice) Card
                      if (ctrl.isFieldVisible('files')) ...[
                        _buildAttachmentsCard(ctrl, primaryColor),
                        const SizedBox(height: 14),
                      ],

                      // 5. Coupon Card (Manual Entry or QR Scan)
                      _buildCouponCard(context, ctrl, primaryColor),
                      const SizedBox(height: 14),

                      // 6. Note / Guarantee Notice Card
                      _buildNoticeCard(ctrl, primaryColor),
                      const SizedBox(height: 20),

                      // 7. Submit Button
                      _buildSubmitButton(ctrl, primaryColor),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),

              // Loading Overlay
              if (ctrl.isLoading)
                Positioned.fill(
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.35),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 22,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 16,
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(color: Colors.blue),
                            const SizedBox(height: 16),
                            Text(
                              'جارٍ إرسال طلبك...',
                              style: GoogleFonts.cairo(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  // 1. Top Summary Banner
  Widget _buildTopBanner(RequestServiceController ctrl, Color primaryColor) {
    final hasServiceName = _resolvedServiceTitle.trim().isNotEmpty;
    final resolvedSubTitle = (widget.subServiceTitle != null &&
            widget.subServiceTitle!.trim().isNotEmpty)
        ? widget.subServiceTitle!
        : (ctrl.selectedSubService?.title.trim().isNotEmpty == true
            ? ctrl.selectedSubService!.title
            : null);
    final hasSubName = resolvedSubTitle != null && resolvedSubTitle.isNotEmpty;
    final subDesc = ctrl.selectedSubService?.subServiceDescription;
    final hasSubDesc = subDesc != null && subDesc.trim().isNotEmpty;
    final rawImgPath = _resolvedServiceImage.trim();
    final subModelImg = ctrl.selectedSubService?.fullImageUrl ?? '';
    final fullImgUrl = () {
      if (rawImgPath.isNotEmpty) {
        if (rawImgPath.startsWith('http://') ||
            rawImgPath.startsWith('https://')) {
          return rawImgPath;
        }
        final clean = rawImgPath.startsWith('/')
            ? rawImgPath.substring(1)
            : rawImgPath;
        if (clean.startsWith('storage/')) {
          return 'https://www.salhly.lareenmedco.com/$clean';
        }
        return 'https://www.salhly.lareenmedco.com/storage/$clean';
      }
      return subModelImg;
    }();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF0F9FF), Colors.white],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFBAE6FD),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: primaryColor.withValues(alpha: 0.2),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: fullImgUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: fullImgUrl,
                          cacheKey: fullImgUrl,
                          width: 52,
                          height: 52,
                          fit: BoxFit.fill,
                          memCacheWidth: 160,
                          memCacheHeight: 160,
                          fadeInDuration: const Duration(milliseconds: 150),
                          fadeOutDuration: const Duration(milliseconds: 150),
                          useOldImageOnUrlChange: true,
                          errorWidget: (_, __, ___) => Icon(
                            Icons.handyman_rounded,
                            color: primaryColor,
                            size: 24,
                          ),
                        )
                      : Icon(Icons.handyman_rounded, color: primaryColor, size: 24),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      hasServiceName
                          ? _resolvedServiceTitle
                          : 'تقديم طلب صيانة فوري',
                      style: GoogleFonts.cairo(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0F172A),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasSubName
                          ? 'القسم الفرعي: $resolvedSubTitle'
                          : 'املأ البيانات التالية لإرسال الطلب للفنيين المختصين',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        fontWeight: hasSubName
                            ? FontWeight.w700
                            : FontWeight.normal,
                        color: hasSubName ? primaryColor : Colors.grey.shade600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (hasSubDesc) ...[
            const SizedBox(height: 11),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFBAE6FD).withValues(alpha: 0.8),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      color: primaryColor,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      subDesc.trim(),
                      style: GoogleFonts.cairo(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1E293B),
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // 2. Personal Information Card
  Widget _buildPersonalInfoCard(
    RequestServiceController ctrl,
    Color primaryColor,
  ) {
    final showName = ctrl.isFieldVisible('full_name');
    final showPhone = ctrl.isFieldVisible('phone_number');
    final showAddress = ctrl.isFieldVisible('address');

    if (!showName && !showPhone && !showAddress) {
      return const SizedBox.shrink();
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.person_outline_rounded,
                      color: primaryColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'البيانات الأساسية',
                        style: GoogleFonts.cairo(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  ctrl.autoFillUserData();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.autorenew_rounded,
                        size: 13,
                        color: primaryColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'تعبئة من الحساب',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Name Input
          if (showName) ...[
            _buildInputField(
              controller: ctrl.fullNameController,
              label: ctrl.getFieldTitle('full_name', 'الاسم الكامل'),
              hint: 'أدخل ${ctrl.getFieldTitle('full_name', 'اسمك الكامل')}',
              icon: Icons.person_outline_rounded,
              primaryColor: primaryColor,
              isOptional: ctrl.isFieldOptional('full_name'),
              showBadge: true,
            ),
            if (showPhone || showAddress) const SizedBox(height: 12),
          ],

          // Phone Input
          if (showPhone) ...[
            _buildInputField(
              controller: ctrl.phoneController,
              label: ctrl.getFieldTitle('phone_number', 'رقم الهاتف للتواصل'),
              hint: '05xxxxxxxx',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              primaryColor: primaryColor,
              isOptional: ctrl.isFieldOptional('phone_number'),
              showBadge: true,
            ),
            if (showAddress) const SizedBox(height: 12),
          ],

          // Address Input
          if (showAddress)
            _buildInputField(
              controller: ctrl.addressController,
              label: ctrl.getFieldTitle('address', 'العنوان بالتفصيل'),
              hint: 'المدينة، الحي، الشارع أو المعلم القريب',
              icon: Icons.location_on_outlined,
              primaryColor: primaryColor,
              isOptional: ctrl.isFieldOptional('address'),
              showBadge: true,
            ),
        ],
      ),
    );
  }

  // 3. Problem Description Card
  Widget _buildDescriptionCard(
    RequestServiceController ctrl,
    Color primaryColor,
  ) {
    if (!ctrl.isFieldVisible('description')) {
      return const SizedBox.shrink();
    }

    final descTitle =
        ctrl.getFieldTitle('description', 'وصف العطل أو الصيانة المطلوبة');
    final descHint =
        'اكتب ${ctrl.getFieldTitle('description', 'التفاصيل الإضافية أو وصف ما تحتاجه')}...';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Icon(
                  Icons.description_outlined,
                  color: primaryColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: descTitle,
                    style: GoogleFonts.cairo(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0F172A),
                      height: 1.35,
                    ),
                    children: [
                      if (ctrl.selectedSubService?.hasCustomOrderFields ==
                              true ||
                          ctrl.isFieldOptional('description')) ...[
                        const TextSpan(text: '  '),
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: _buildRequirementBadge(
                            isOptional: ctrl.isFieldOptional('description'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: ctrl.descriptionController,
            maxLines: 3,
            style: GoogleFonts.cairo(fontSize: 13.5),
            decoration: InputDecoration(
              hintText: descHint,
              hintStyle: GoogleFonts.cairo(
                fontSize: 12.5,
                color: Colors.grey.shade400,
              ),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.all(12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: primaryColor, width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 4. Attachments (Photos & Audio) Card
  Widget _buildAttachmentsCard(
    RequestServiceController ctrl,
    Color primaryColor,
  ) {
    if (!ctrl.isFieldVisible('files')) {
      return const SizedBox.shrink();
    }

    final filesTitle = ctrl.getFieldTitle('files', 'الصور والملفات');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Photos Header
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.photo_camera_back_outlined,
                      color: primaryColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text.rich(
                        TextSpan(
                          text: filesTitle,
                          style: GoogleFonts.cairo(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0F172A),
                          ),
                          children: [
                            if (ctrl.selectedSubService?.hasCustomOrderFields ==
                                    true ||
                                ctrl.isFieldOptional('files')) ...[
                              const TextSpan(text: '  '),
                              WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: _buildRequirementBadge(
                                  isOptional: ctrl.isFieldOptional('files'),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (ctrl.imageFiles.isNotEmpty) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${ctrl.imageFiles.length} صور',
                    style: GoogleFonts.cairo(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),

          // Photos Grid
          SizedBox(
            height: 75,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const ClampingScrollPhysics(),
              itemCount: ctrl.imageFiles.length + 1,
              itemBuilder: (context, index) {
                if (index == ctrl.imageFiles.length) {
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      ctrl.pickImage();
                    },
                    child: Container(
                      width: 75,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: primaryColor.withValues(alpha: 0.4),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_photo_alternate_outlined,
                            color: primaryColor,
                            size: 24,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'إضافة صورة',
                            style: GoogleFonts.cairo(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final file = ctrl.imageFiles[index];
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          file,
                          width: 75,
                          height: 75,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 3,
                        right: 3,
                        child: GestureDetector(
                          onTap: () => ctrl.removeImage(index),
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: Colors.redAccent,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close,
                              color: Colors.white,
                              size: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 18),
          Divider(color: Colors.grey.shade100, height: 1),
          const SizedBox(height: 14),

          // Audio Header
          Row(
            children: [
              Icon(Icons.mic_none_rounded, color: primaryColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'تسجيل صوتي (اختياري)',
                  style: GoogleFonts.cairo(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Audio Controls
          if (ctrl.audioFilePath != null && !ctrl.isRecording)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: ctrl.isPlaying ? ctrl.stopAudio : ctrl.playAudio,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: primaryColor,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        ctrl.isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'تم حفظ التسجيل الصوتي',
                          style: GoogleFonts.cairo(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          ctrl.isPlaying
                              ? '${ctrl.formatDuration(ctrl.playbackPosition)} / ${ctrl.formatDuration(ctrl.playbackDuration)}'
                              : 'جاهز للإرسال مع الطلب',
                          style: GoogleFonts.cairo(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: ctrl.deleteAudio,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: Colors.redAccent,
                      size: 20,
                    ),
                  ),
                ],
              ),
            )
          else
            GestureDetector(
              onTap: () {
                HapticFeedback.mediumImpact();
                ctrl.isRecording ? ctrl.stopRecording() : ctrl.startRecording();
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: ctrl.isRecording
                      ? const Color(0xFFFEE2E2)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: ctrl.isRecording
                        ? Colors.redAccent
                        : primaryColor.withValues(alpha: 0.35),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      ctrl.isRecording
                          ? Icons.stop_circle_rounded
                          : Icons.mic_rounded,
                      color: ctrl.isRecording ? Colors.redAccent : primaryColor,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        ctrl.isRecording
                            ? 'جارٍ التسجيل: ${ctrl.recordingDurationStr} (اضغط للإيقاف)'
                            : 'اضغط لتسجيل صوتي يشرح العطل بدقة',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: ctrl.isRecording
                              ? Colors.redAccent
                              : primaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // 5. Coupon Card (Manual input or QR code scan)
  Widget _buildCouponCard(
    BuildContext context,
    RequestServiceController ctrl,
    Color primaryColor,
  ) {
    final hasCoupon = ctrl.couponController.text.trim().isNotEmpty;
    final hasError = ctrl.couponError != null && ctrl.couponError!.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasError
              ? Colors.redAccent.withValues(alpha: 0.6)
              : (hasCoupon
                    ? primaryColor.withValues(alpha: 0.4)
                    : const Color(0xFFE2E8F0)),
          width: hasError || hasCoupon ? 1.4 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.confirmation_number_outlined,
                      color: hasError ? Colors.redAccent : primaryColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'كود الكوبون / الحسم (اختياري)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (ctrl.isCouponScanned && hasCoupon && !hasError) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.qr_code_rounded,
                        size: 13,
                        color: Color(0xFF16A34A),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'تم المسح',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF16A34A),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: ctrl.couponController,
                  onChanged: ctrl.onCouponChanged,
                  textCapitalization: TextCapitalization.characters,
                  style: GoogleFonts.cairo(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.6,
                  ),
                  decoration: InputDecoration(
                    hintText: 'أدخل كود الكوبون أو امسح رمز QR',
                    hintStyle: GoogleFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.normal,
                      letterSpacing: 0,
                      color: Colors.grey.shade400,
                    ),
                    prefixIcon: Icon(
                      Icons.local_offer_outlined,
                      color: hasError ? Colors.redAccent : primaryColor,
                      size: 19,
                    ),
                    suffixIcon: hasCoupon
                        ? IconButton(
                            tooltip: 'مسح الكوبون',
                            onPressed: ctrl.clearCoupon,
                            icon: const Icon(
                              Icons.cancel_rounded,
                              color: Colors.grey,
                              size: 18,
                            ),
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 11,
                      horizontal: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: hasError
                            ? Colors.redAccent
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: hasError
                            ? Colors.redAccent
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: hasError ? Colors.redAccent : primaryColor,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // QR Code Scanner Button
              Material(
                color: primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    ctrl.scanCouponQr(context);
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: primaryColor.withValues(alpha: 0.35),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.qr_code_scanner_rounded,
                          color: primaryColor,
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'مسح QR',
                          style: GoogleFonts.cairo(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),

          if (hasError) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Colors.redAccent,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      ctrl.couponError!,
                      style: GoogleFonts.cairo(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFB91C1C),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // 6. Reassurance Notice Card (shows dynamic notes if provided, otherwise default)
  Widget _buildNoticeCard(RequestServiceController ctrl, Color primaryColor) {
    final customNotes = ctrl.selectedSubService?.notes;
    final hasCustomNotes =
        customNotes != null && customNotes.trim().isNotEmpty;

    final String noticeText = hasCustomNotes
        ? customNotes.trim()
        : (_isGolden
              ? 'طلب مميز: يتم توجيه طلبك للفنيين ذوي التقييمات الأعلى للمعاينة والإنجاز السريع.'
              : 'عند الوصف بدقة أو إرفاق صورة/صوت، يمكن للفني تقييم وتخمين التكلفة بدقة أسرع.');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Row(
        crossAxisAlignment: hasCustomNotes
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Padding(
            padding: EdgeInsets.only(top: hasCustomNotes ? 2 : 0),
            child: Icon(
              _isGolden
                  ? Icons.workspace_premium_rounded
                  : Icons.info_outline_rounded,
              color: primaryColor,
              size: 22,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              noticeText,
              style: GoogleFonts.cairo(
                fontSize: 12,
                color: const Color(0xFF1E40AF),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 6. Primary Action Button
  Widget _buildSubmitButton(RequestServiceController ctrl, Color primaryColor) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: ctrl.isLoading
            ? null
            : () {
                HapticFeedback.heavyImpact();
                ctrl.submitOrder();
              },
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 2,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.send_rounded, size: 18),
            const SizedBox(width: 8),
            Text(
              'تأكيد وإرسال الطلب',
              style: GoogleFonts.cairo(
                fontSize: 15.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequirementBadge({required bool isOptional}) {
    if (isOptional) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFCBD5E1), width: 0.8),
        ),
        child: Text(
          'اختياري',
          style: GoogleFonts.cairo(
            fontSize: 10.5,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF64748B),
            height: 1.2,
          ),
        ),
      );
    }
    return Text(
      '*',
      style: GoogleFonts.cairo(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: Colors.redAccent,
        height: 1.0,
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required Color primaryColor,
    bool isOptional = false,
    bool showBadge = false,
    TextInputType keyboardType = TextInputType.text,
    bool showClearButton = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: label,
            style: GoogleFonts.cairo(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
            children: [
              if (showBadge) ...[
                const TextSpan(text: '  '),
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: _buildRequirementBadge(isOptional: isOptional),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: GoogleFonts.cairo(fontSize: 13.5),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.cairo(
              fontSize: 12.5,
              color: Colors.grey.shade400,
            ),
            prefixIcon: Icon(icon, color: primaryColor, size: 20),
            suffixIcon: showClearButton
                ? ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller,
                    builder: (context, value, _) {
                      if (value.text.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      return IconButton(
                        icon: const Icon(
                          Icons.cancel_rounded,
                          size: 18,
                          color: Color(0xFF94A3B8),
                        ),
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          controller.clear();
                        },
                        splashRadius: 18,
                        tooltip: 'حذف وتفريغ الحقل',
                      );
                    },
                  )
                : null,
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            contentPadding: const EdgeInsets.symmetric(
              vertical: 12,
              horizontal: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: primaryColor, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
