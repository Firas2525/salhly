import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';

import '../../../app.dart';
import '../../../core/utils/app_api.dart';
import '../../../core/utils/ui_utils.dart';
import '../../auth/view/login.dart';
import '../../home/controller/home_controller.dart';
import '../model/service_model.dart';
import '../widgets/coupon_qr_scanner_view.dart';
import '../widgets/maintenance_success_dialog.dart';

class RequestServiceController extends GetxController {
  // Loading state
  bool isLoading = false;

  // Form controllers
  final TextEditingController fullNameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController couponController = TextEditingController();

  // Coupon state
  String? couponError;
  bool isCouponScanned = false;

  // Service IDs
  int serviceId = 0;
  int? selectedSubServiceId;
  SubServiceModel? selectedSubService;
  bool isGolden = false;

  // Subservices list
  List<SubServiceModel> subServices = [];

  bool isFieldVisible(String fieldKey) {
    return selectedSubService?.isFieldVisible(fieldKey) ?? true;
  }

  bool isFieldOptional(String fieldKey) {
    return selectedSubService?.isFieldOptional(fieldKey) ?? false;
  }

  bool isFieldRequired(String fieldKey) {
    return selectedSubService?.isFieldRequired(fieldKey) ?? true;
  }

  String getFieldTitle(String fieldKey, String defaultTitle) {
    return selectedSubService?.getFieldTitle(fieldKey, defaultTitle) ??
        defaultTitle;
  }

  Future<void> loadSubServiceDetails(int serviceId, int? subServiceId) async {
    if (serviceId <= 0 && subServiceId == null) return;
    try {
      final token = App.prefs.getString('token');
      final headers = {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
        'Accept-Language': 'ar',
      };
      final uri = Uri.parse(
        "${AppApi.baseUrl}/service/get_SubService?service_id=$serviceId",
      );
      print("[SUBSERVICE_DEBUG] loadSubServiceDetails URL: $uri");
      final response = await http.get(uri, headers: headers);
      print(
        "[SUBSERVICE_DEBUG] loadSubServiceDetails Status: ${response.statusCode}",
      );
      print("[SUBSERVICE_DEBUG] loadSubServiceDetails Body: ${response.body}");
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body);
        List<SubServiceModel> loaded = [];
        final dynamic rawList = data is Map
            ? (data['data'] ?? data['sub_services'])
            : data;
        if (rawList is List) {
          loaded = rawList.map((e) => SubServiceModel.fromJson(e)).toList();
        } else if (rawList is Map) {
          loaded = [SubServiceModel.fromJson(rawList)];
        } else if (data is Map &&
            (data.containsKey('title') ||
                data.containsKey('name') ||
                data.containsKey('order_fields') ||
                data.containsKey('order_field_titles') ||
                data.containsKey('is_golden') ||
                data.containsKey('id'))) {
          loaded = [SubServiceModel.fromJson(data)];
        }

        if (loaded.isNotEmpty) {
          subServices = loaded;
          if (subServiceId != null) {
            SubServiceModel? found;
            for (final s in subServices) {
              if (s.id == subServiceId) {
                found = s;
                break;
              }
            }
            selectedSubService = found ?? subServices.first;
          } else {
            selectedSubService = subServices.first;
          }

          print(
            "[SUBSERVICE_DEBUG] Selected SubService => id=${selectedSubService?.id}, title=${selectedSubService?.title}, isGolden=${selectedSubService?.isGolden}, orderFields=${selectedSubService?.orderFields}, optionalOrderFields=${selectedSubService?.optionalOrderFields}, orderFieldTitles=${selectedSubService?.orderFieldTitles}, subServiceDescription=${selectedSubService?.subServiceDescription}, notes=${selectedSubService?.notes}",
          );

          if (selectedSubService != null && selectedSubService!.isGolden) {
            isGolden = true;
          }
          update();
        }
      }
    } catch (e) {
      print('[SUBSERVICE_DEBUG] Error loading subservice details: $e');
    }
  }

  // Images (support multiple)
  List<File> imageFiles = [];

  // Audio recording & playback
  final Record _recorder = Record();
  final AudioPlayer _audioPlayer = AudioPlayer();
  String? audioFilePath;
  bool isRecording = false;
  bool isPlaying = false;
  // recording timer
  Duration recordingDuration = Duration.zero;
  Timer? _recordTimer;

  // playback tracking
  Duration playbackDuration = Duration.zero;
  Duration playbackPosition = Duration.zero;
  StreamSubscription<Duration?>? _durationSub;
  StreamSubscription<Duration>? _positionSub;

  Future<void> seekAudio(Duration position) async {
    try {
      await _audioPlayer.seek(position);
      playbackPosition = position;
      update();
    } catch (e) {
      print(e);
    }
  }

  void onCouponChanged(String value) {
    if (couponError != null || isCouponScanned) {
      couponError = null;
      isCouponScanned = false;
    }
    update();
  }

  void clearCoupon() {
    couponController.clear();
    couponError = null;
    isCouponScanned = false;
    update();
  }

  Future<void> scanCouponQr(BuildContext context) async {
    final scannedCode = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const CouponQrScannerView()),
    );

    if (scannedCode != null && scannedCode.trim().isNotEmpty) {
      couponController.text = scannedCode.trim();
      couponError = null;
      isCouponScanned = true;
      update();
      showAppSnackbar(
        'تم المسح بنجاح',
        'تمت قراءة كود الكوبون: ${scannedCode.trim()}',
      );
    }
  }

  @override
  void onInit() {
    // allow passing via Get.arguments OR set later by the page
    if (Get.arguments != null) {
      final args = Get.arguments as Map<String, dynamic>;
      if (args.containsKey('serviceId')) serviceId = args['serviceId'] ?? 0;
      if (args.containsKey('subServiceId'))
        selectedSubServiceId = args['subServiceId'];
      if (args.containsKey('isGolden')) isGolden = args['isGolden'] == true;
    }

    if (!isGolden && serviceId > 0 && Get.isRegistered<HomeController>()) {
      isGolden = Get.find<HomeController>().goldenServices.any(
        (g) => g.id == serviceId,
      );
    }

    autoFillUserData();
    super.onInit();
  }

  Future<void> autoFillUserData() async {
    if (Get.isRegistered<HomeController>()) {
      final homeCtrl = Get.find<HomeController>();
      if (homeCtrl.user == null) {
        await homeCtrl.getUser();
      }
      final user = homeCtrl.user;
      if (user != null) {
        if (fullNameController.text.trim().isEmpty &&
            user.name != null &&
            user.name!.trim().isNotEmpty) {
          fullNameController.text = user.name!.trim();
        }
        if (phoneController.text.trim().isEmpty &&
            user.phone != null &&
            user.phone!.trim().isNotEmpty) {
          phoneController.text = user.phone!.trim();
        }
        final userAddress = user.address?.trim();
        if (addressController.text.trim().isEmpty) {
          if (userAddress != null && userAddress.isNotEmpty) {
            addressController.text = userAddress;
          } else {
            final savedAddress =
                App.prefs.getString('user_address') ??
                App.prefs.getString('last_address');
            if (savedAddress != null && savedAddress.trim().isNotEmpty) {
              addressController.text = savedAddress.trim();
            }
          }
        }
        update();
      }
    }
  }

  Future<void> pickImage() async {
    final ImagePicker picker = ImagePicker();

    // اختر مصدر الصورة عبر Bottom Sheet أنظف مع أيقونات وزر إلغاء
    final source = await Get.bottomSheet<ImageSource?>(
      Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
          ),
        ),
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.black87),
              title: const Text('التصوير بالكاميرا'),
              onTap: () => Get.back(result: ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.black87),
              title: const Text('اختيار من المعرض'),
              onTap: () => Get.back(result: ImageSource.gallery),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.close, color: Colors.redAccent),
              title: const Text(
                'إلغاء',
                style: TextStyle(color: Colors.redAccent),
              ),
              onTap: () => Get.back(result: null),
            ),
          ],
        ),
      ),
      isDismissible: true,
      backgroundColor: Colors.transparent,
    );

    if (source == null) return;

    final XFile? picked = await picker.pickImage(
      source: source,
      imageQuality: 75,
    );

    if (picked != null) {
      imageFiles.add(File(picked.path));
      update();
    }
  }

  void removeImage(int index) {
    if (index >= 0 && index < imageFiles.length) {
      imageFiles.removeAt(index);
      update();
    }
  }

  // Audio recording
  Future<void> startRecording() async {
    try {
      if (await _recorder.hasPermission()) {
        final dir = await getTemporaryDirectory();
        final filePath =
            '${dir.path}/salhly_record_${DateTime.now().millisecondsSinceEpoch}.m4a';
        await _recorder.start(path: filePath, encoder: AudioEncoder.aacLc);
        audioFilePath = filePath;
        isRecording = true;
        // start recording timer
        recordingDuration = Duration.zero;
        _recordTimer?.cancel();
        _recordTimer = Timer.periodic(const Duration(seconds: 1), (t) {
          recordingDuration = recordingDuration + const Duration(seconds: 1);
          update();
        });
        update();
      } else {
        showAppSnackbar('خطأ', 'لا يوجد صلاحيات لتسجيل الصوت');
      }
    } catch (e) {
      print(e);
      showAppSnackbar('خطأ', 'فشل بدء التسجيل');
    }
  }

  Future<void> stopRecording() async {
    try {
      final path = await _recorder.stop();
      isRecording = false;
      _recordTimer?.cancel();
      _recordTimer = null;
      // path may be null when using internal storage; keep audioFilePath if set
      if (path != null) audioFilePath = path;
      update();
    } catch (e) {
      print(e);
      showAppSnackbar('خطأ', 'فشل إيقاف التسجيل');
    }
  }

  Future<void> playAudio() async {
    if (audioFilePath == null) return;
    try {
      isPlaying = true;
      update();
      // listen for duration and position updates
      _durationSub?.cancel();
      _positionSub?.cancel();
      _durationSub = _audioPlayer.onDurationChanged.listen((d) {
        playbackDuration = d;
        update();
      });
      _positionSub = _audioPlayer.onPositionChanged.listen((p) {
        playbackPosition = p;
        update();
      });

      await _audioPlayer.play(DeviceFileSource(audioFilePath!));
      _audioPlayer.onPlayerComplete.listen((_) {
        isPlaying = false;
        playbackPosition = Duration.zero;
        update();
      });
    } catch (e) {
      print(e);
      isPlaying = false;
      update();
      showAppSnackbar('خطأ', 'فشل تشغيل الصوت');
    }
  }

  @override
  void onClose() {
    _recordTimer?.cancel();
    _durationSub?.cancel();
    _positionSub?.cancel();
    couponController.dispose();
    try {
      _audioPlayer.dispose();
    } catch (_) {}
    super.onClose();
  }

  Future<void> stopAudio() async {
    try {
      await _audioPlayer.stop();
    } catch (_) {}
    isPlaying = false;
    playbackPosition = Duration.zero;
    _durationSub?.cancel();
    _positionSub?.cancel();
    update();
  }

  Future<void> deleteAudio() async {
    try {
      await stopAudio();
      if (audioFilePath != null) {
        final f = File(audioFilePath!);
        if (await f.exists()) await f.delete();
      }
      audioFilePath = null;
      playbackDuration = Duration.zero;
      playbackPosition = Duration.zero;
      update();
    } catch (e) {
      print(e);
    }
  }

  String get recordingDurationStr {
    final m = recordingDuration.inMinutes
        .remainder(60)
        .toString()
        .padLeft(2, '0');
    final s = recordingDuration.inSeconds
        .remainder(60)
        .toString()
        .padLeft(2, '0');
    return '$m:$s';
  }

  String formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // Validation: dynamic if subservice has order_fields, otherwise standard fallback
  bool validateInputs() {
    if (selectedSubService?.hasCustomOrderFields == true) {
      if (isFieldRequired('full_name') &&
          fullNameController.text.trim().isEmpty) {
        showAppSnackbar(
          'تحقق',
          'الرجاء إدخال ${getFieldTitle('full_name', 'الاسم الكامل')}',
        );
        return false;
      }
      if (isFieldRequired('phone_number') &&
          phoneController.text.trim().isEmpty) {
        showAppSnackbar(
          'تحقق',
          'الرجاء إدخال ${getFieldTitle('phone_number', 'رقم الهاتف')}',
        );
        return false;
      }
      if (isFieldRequired('address') && addressController.text.trim().isEmpty) {
        showAppSnackbar(
          'تحقق',
          'الرجاء إدخال ${getFieldTitle('address', 'العنوان')}',
        );
        return false;
      }
      if (isFieldRequired('description') &&
          descriptionController.text.trim().isEmpty) {
        showAppSnackbar(
          'تحقق',
          'الرجاء إدخال ${getFieldTitle('description', 'الوصف أو التفاصيل')}',
        );
        return false;
      }
      if (isFieldRequired('files') &&
          imageFiles.isEmpty &&
          audioFilePath == null) {
        showAppSnackbar(
          'تحقق',
          'الرجاء إرفاق ${getFieldTitle('files', 'الصور أو الملفات')}',
        );
        return false;
      }
      return true;
    }

    // Default standard validation
    if (fullNameController.text.trim().isEmpty) {
      showAppSnackbar('تحقق', 'الرجاء إدخال الاسم الكامل');
      return false;
    }
    if (phoneController.text.trim().isEmpty) {
      showAppSnackbar('تحقق', 'الرجاء إدخال رقم الهاتف');
      return false;
    }
    if (addressController.text.trim().isEmpty) {
      showAppSnackbar('تحقق', 'الرجاء إدخال العنوان');
      return false;
    }

    final hasDescription = descriptionController.text.trim().isNotEmpty;
    final hasImage = imageFiles.isNotEmpty;
    final hasAudio = audioFilePath != null;

    if (!hasDescription && !hasImage && !hasAudio) {
      showAppSnackbar(
        'تحقق',
        'الرجاء إضافة وصف أو صورة أو تسجيل صوتي واحد على الأقل',
      );
      return false;
    }

    return true;
  }

  // Submit order: multipart/form-data
  Future<void> submitOrder() async {
    if (!validateInputs()) return;

    couponError = null;
    isLoading = true;
    update();

    try {
      String? token = App.prefs.getString('token');
      var uri = Uri.parse(
        'https://www.salhly.lareenmedco.com/api/order/create_maintenance',
      );
      var request = http.MultipartRequest('POST', uri);

      final headers = {
        if (token != null) 'Authorization': 'Bearer $token',
        'Country-Id': '1',
        'Accept': 'application/json',
        'Accept-Language': 'ar',
      };
      request.headers.addAll(headers);

      if (isFieldVisible('full_name') &&
          fullNameController.text.trim().isNotEmpty) {
        request.fields['full_name'] = fullNameController.text.trim();
      }
      if (isFieldVisible('phone_number') &&
          phoneController.text.trim().isNotEmpty) {
        request.fields['phone_number'] = phoneController.text.trim();
      }
      if (isFieldVisible('address') &&
          addressController.text.trim().isNotEmpty) {
        request.fields['address'] = addressController.text.trim();
      }
      request.fields['service_id'] = serviceId.toString();
      if (selectedSubServiceId != null) {
        request.fields['sub_service_id'] = selectedSubServiceId.toString();
      } else if (selectedSubService != null && selectedSubService!.id > 0) {
        request.fields['sub_service_id'] = selectedSubService!.id.toString();
      }
      if (isFieldVisible('description') &&
          descriptionController.text.trim().isNotEmpty) {
        request.fields['description'] = descriptionController.text.trim();
      }

      final couponValue = couponController.text.trim();
      if (couponValue.isNotEmpty) {
        request.fields['coupon'] = couponValue;
      }

      if (isFieldVisible('files')) {
        for (int i = 0; i < imageFiles.length; i++) {
          request.files.add(
            await http.MultipartFile.fromPath('files[$i]', imageFiles[i].path),
          );
        }
        if (audioFilePath != null) {
          final audioIdx = imageFiles.length;
          request.files.add(
            await http.MultipartFile.fromPath(
              'files[$audioIdx]',
              audioFilePath!,
            ),
          );
        }
      }

      // Log cURL for debugging
      final curl = StringBuffer()
        ..writeln("curl --location '$uri' \\")
        ..writeln(
          headers.entries
              .map((e) => "--header '${e.key}: ${e.value}'")
              .join(' \\\n'),
        )
        ..writeln(" \\")
        ..writeln(
          request.fields.entries
              .map((e) => "--form '${e.key}=\"${e.value}\"'")
              .join(' \\\n'),
        );
      for (var f in request.files) {
        curl.writeln(" \\\n--form '${f.field}=@\"${f.filename}\"'");
      }
      print(
        "\n================== cURL [Create Maintenance Order] ==================",
      );
      print(curl.toString());
      print(
        "=====================================================================\n",
      );

      final streamed = await request.send();
      final respStr = await streamed.stream.bytesToString();

      print(
        "\n================== Response [Create Maintenance Order] ==================",
      );
      print("Status Code: ${streamed.statusCode}");
      print("Response Body:\n$respStr");
      print(
        "=========================================================================\n",
      );

      if (streamed.statusCode == 401 || streamed.statusCode == 403) {
        await App.prefs.clear();
        Get.offAll(() => Login());
        return;
      }

      dynamic respJson;
      try {
        respJson = jsonDecode(respStr);
      } catch (_) {
        respJson = null;
      }

      if (streamed.statusCode == 200 || streamed.statusCode == 201) {
        String? couponCode;
        dynamic couponAmount;
        String? couponType;

        if (respJson is Map && respJson['data'] is Map) {
          final data = respJson['data'] as Map;
          couponCode =
              data['coupon_code']?.toString() ??
              (couponController.text.trim().isNotEmpty
                  ? couponController.text.trim()
                  : null);
          couponAmount = data['coupon_amount'];
          couponType = data['coupon_type']?.toString();
        }

        // Save last used address before clearing form
        if (addressController.text.trim().isNotEmpty) {
          App.prefs.setString('user_address', addressController.text.trim());
        }

        // Clear form
        fullNameController.clear();
        phoneController.clear();
        addressController.clear();
        descriptionController.clear();
        couponController.clear();
        couponError = null;
        isCouponScanned = false;
        imageFiles.clear();
        await deleteAudio();

        isLoading = false;
        update();

        // Show creative animated guarantee dialog with coupon discount info if present
        Get.dialog(
          MaintenanceSuccessDialog(
            couponCode: couponCode,
            couponAmount: couponAmount,
            couponType: couponType,
          ),
          barrierDismissible: false,
        );
        return;
      } else {
        String rawMsg = '';
        if (respJson is Map) {
          rawMsg = respJson['message']?.toString() ?? '';
          if (rawMsg.isEmpty && respJson['errors'] is Map) {
            final errors = respJson['errors'] as Map;
            if (errors['coupon'] != null) {
              rawMsg = errors['coupon'] is List
                  ? (errors['coupon'] as List).first.toString()
                  : errors['coupon'].toString();
            } else if (errors.values.isNotEmpty) {
              final firstErr = errors.values.first;
              rawMsg = firstErr is List
                  ? firstErr.first.toString()
                  : firstErr.toString();
            }
          }
        }

        final isCouponInvalid =
            streamed.statusCode == 422 &&
            (rawMsg.toLowerCase().contains('coupon') ||
                rawMsg.toLowerCase().contains('invalid stored coupon') ||
                couponValue.isNotEmpty);

        if (isCouponInvalid ||
            rawMsg.toLowerCase().contains('invalid stored coupon')) {
          final friendlyCouponMsg =
              rawMsg.toLowerCase().contains('invalid stored coupon')
              ? 'كود الكوبون غير صالح أو منتهي الصلاحية'
              : (rawMsg.isNotEmpty ? rawMsg : 'كود الكوبون المدخل غير صالح');
          couponError = friendlyCouponMsg;
          update();
          showAppSnackbar('كوبون غير صالح', friendlyCouponMsg, isError: true);
        } else {
          showAppSnackbar(
            'خطأ',
            rawMsg.isNotEmpty ? rawMsg : 'حدث خطأ أثناء الإرسال',
            isError: true,
          );
        }
      }
    } catch (e) {
      print(e);
      showAppSnackbar('خطأ', 'فشل ارسال الطلب. حاول لاحقًا.', isError: true);
    }

    isLoading = false;
    update();
  }
}
