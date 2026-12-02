import 'dart:convert';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:salhly/models/user_model.dart';
import '../../../app.dart';
import '../../../core/utils/app_api.dart';
import '../../../core/utils/ui_utils.dart';
import '../../auth/view/login.dart';
import '../../home/controller/home_controller.dart';
import '../../home/view/home_navigation_view.dart';
import '../../home_admin/view/home_admin_view.dart';
import '../../home_worker/controller/home_worker_controller.dart';
import '../../home_worker/view/home_worker_view.dart';

class UserController extends GetxController {
  bool isLoading = false;

  TextEditingController myPhone = TextEditingController();
  TextEditingController myName = TextEditingController();
  TextEditingController myEmail = TextEditingController();
  TextEditingController myCurrentPassword = TextEditingController();
  TextEditingController myNewPassword = TextEditingController();
  TextEditingController myConfirmPassword = TextEditingController();

  File? imageFile;
  String? currentUserImage;

  Future<void> pickImage({ImageSource source = ImageSource.gallery}) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (picked != null) {
        imageFile = File(picked.path);
        update();
      }
    } catch (e) {
      showAppSnackbar(
        "خطأ",
        "تعذر اختيار الصورة، يرجى المحاولة مرة أخرى",
        isError: true,
      );
    }
  }

  void clearSelectedImage() {
    imageFile = null;
    update();
  }

  void populateUserData(UserModel user, {bool notify = true}) {
    myName.text = user.name ?? '';
    myPhone.text = user.phone ?? '';
    myEmail.text = user.email ?? '';
    currentUserImage = user.fullImageUrl;
    imageFile = null;
    isLoading = false;
    if (notify) {
      update();
    }
  }

  Future<void> _refreshControllers() async {
    if (Get.isRegistered<HomeWorkerController>()) {
      try {
        await Get.find<HomeWorkerController>().getUser();
      } catch (_) {}
    }
    if (Get.isRegistered<HomeController>()) {
      try {
        await Get.find<HomeController>().getUser();
      } catch (_) {}
    }
  }

  void _navigateAfterSuccess({bool isFromNav = false}) {
    final userType = App.prefs.getString('type');
    final canPop = Get.key.currentState?.canPop() ?? false;
    if (!isFromNav && canPop) {
      Get.back(result: true);
    } else if (userType == '3') {
      Get.offAll(() => const HomeWorkerView());
    } else if (userType == '1') {
      if (!isFromNav) {
        Get.offAll(() => const HomeAdminView());
      }
    } else if (!isFromNav) {
      Get.offAll(() => const HomeNavigationView());
    }
  }

  Future<void> updateUser({bool isFromNav = false}) async {
    isLoading = true;
    update();

    try {
      String? token = App.prefs.getString('token');
      var headers = {
        'Accept': 'application/json',
        'Accept-Language': 'ar',
        'Authorization': 'Bearer $token',
      };
      var uri = Uri.parse("${AppApi.baseUrl}/user/update_user");

      var request = http.MultipartRequest('POST', uri);

      request.fields['name'] = myName.text.trim();
      request.fields['phone'] = myPhone.text.trim();

      if (imageFile != null && imageFile!.existsSync()) {
        request.files.add(
          await http.MultipartFile.fromPath('image', imageFile!.path),
        );
      }
      request.headers.addAll(headers);
      var response = await request.send();
      var responseBody = await response.stream.bytesToString();

      if (response.statusCode == 403 || response.statusCode == 401) {
        await App.prefs.clear();
        Get.offAll(() => Login());
        return;
      }

      dynamic data;
      try {
        data = jsonDecode(responseBody);
      } catch (_) {
        data = null;
      }

      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 210 ||
          response.statusCode == 220) {
        final previousImage = currentUserImage;
        if (previousImage != null && previousImage.isNotEmpty) {
          await CachedNetworkImage.evictFromCache(previousImage);
        }

        imageFile = null;

        if (data is Map && data['data'] is Map) {
          final updatedUser = UserModel.fromJson(
            Map<String, dynamic>.from(data['data']),
          );
          currentUserImage = updatedUser.fullImageUrl;
          if (currentUserImage != null && currentUserImage!.isNotEmpty) {
            await CachedNetworkImage.evictFromCache(currentUserImage!);
          }
        }

        await _refreshControllers();

        // Sync currentUserImage from refreshed controller if available
        if (Get.isRegistered<HomeWorkerController>()) {
          final workerImg = Get.find<HomeWorkerController>().user?.fullImageUrl;
          if (workerImg != null) currentUserImage = workerImg;
        } else if (Get.isRegistered<HomeController>()) {
          final homeImg = Get.find<HomeController>().user?.fullImageUrl;
          if (homeImg != null) currentUserImage = homeImg;
        }

        isLoading = false;
        update();

        showAppSnackbar("نجاح", "تم تعديل الحساب بنجاح");
        _navigateAfterSuccess(isFromNav: isFromNav);
        return;
      } else {
        showAppSnackbar(
          "خطأ",
          (data is Map ? data['message']?.toString() : null) ?? "حدث خطأ",
          isError: true,
        );
      }
    } catch (e) {
      showAppSnackbar(
        "خطأ",
        "حدث خطأ أثناء الاتصال. حاول لاحقًا.",
        isError: true,
      );
    }

    isLoading = false;
    update();
  }

  Future<void> updatePassword() async {
    isLoading = true;
    update();

    try {
      String? token = App.prefs.getString('token');
      var headers = {
        'Accept': 'application/json',
        'Accept-Language': 'ar',
        'Authorization': 'Bearer $token',
      };
      var uri = Uri.parse("${AppApi.baseUrl}/user/changePassword");

      var request = http.MultipartRequest('POST', uri);

      request.fields['current_password'] = myCurrentPassword.text;
      request.fields['new_password'] = myNewPassword.text;
      request.fields['new_confirm_password'] = myConfirmPassword.text;

      request.headers.addAll(headers);
      var response = await request.send();
      var responseBody = await response.stream.bytesToString();

      if (response.statusCode == 403 || response.statusCode == 401) {
        await App.prefs.clear();
        Get.offAll(() => Login());
        return;
      }

      dynamic data;
      try {
        data = jsonDecode(responseBody);
      } catch (_) {
        data = null;
      }

      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 210 ||
          response.statusCode == 220) {
        await _refreshControllers();
        isLoading = false;
        update();
        showAppSnackbar("نجاح", "تم تعديل كلمة المرور بنجاح");
        _navigateAfterSuccess();
        return;
      } else {
        showAppSnackbar(
          "خطأ",
          (data is Map ? data['message']?.toString() : null) ?? "حدث خطأ",
          isError: true,
        );
      }
    } catch (e) {
      showAppSnackbar(
        "خطأ",
        "حدث خطأ أثناء الاتصال. حاول لاحقًا.",
        isError: true,
      );
    }

    isLoading = false;
    update();
  }

  Future<void> getUser() async {
    isLoading = true;
    update();

    try {
      String? token = App.prefs.getString('token');
      var headers = {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
        'Accept-Language': 'ar',
      };
      var uri = Uri.parse("${AppApi.baseUrl}/user/find");

      var request = http.Request('GET', uri);

      request.headers.addAll(headers);
      var response = await request.send();
      var responseBody = await response.stream.bytesToString();

      if (response.statusCode == 403 || response.statusCode == 401) {
        await App.prefs.clear();
        Get.offAll(() => Login());
        return;
      }

      var data = jsonDecode(responseBody);
      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 210 ||
          response.statusCode == 220) {
        if (data is Map && data['data'] is Map) {
          try {
            UserModel user = UserModel.fromJson(
              Map<String, dynamic>.from(data['data']),
            );
            populateUserData(user);
            return;
          } catch (_) {}
        }
      } else {
        showAppSnackbar(
          "خطأ",
          (data is Map ? data['message']?.toString() : null) ?? "حدث خطأ",
          isError: true,
        );
      }
    } catch (e) {
      showAppSnackbar(
        "خطأ",
        "حدث خطأ أثناء الاتصال. حاول لاحقًا.",
        isError: true,
      );
    }

    isLoading = false;
    update();
  }
}
