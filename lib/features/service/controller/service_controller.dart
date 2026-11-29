import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../../../app.dart';
import '../../../core/utils/app_api.dart';
import '../../../core/utils/ui_utils.dart';
import '../../auth/view/login.dart';
import '../model/service_model.dart';

class ServiceController extends GetxController {
  // Loading state
  bool isLoading = false;

  // Service IDs
  int serviceId = 0;
  int? selectedSubServiceId;

  // Subservices list
  List<SubServiceModel> subServices = [];

  // Image
  File? imageFile;

  // Fetch sub-services for a service id
  Future<void> getService(int id) async {
    serviceId = id;
    isLoading = true;
    update();

    try {
      String? token = App.prefs.getString('token');
      var headers = {
        'Content-Type': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'Accept-Language': 'ar',
      };
      var uri = Uri.parse("${AppApi.baseUrl}/service/get_SubService?service_id=$id");

      print("\n================== [GET SubServices] ==================");
      print("URL: $uri");

      var response = await http.get(uri, headers: headers);
      print("Status Code: ${response.statusCode}");
      print("Response Body:\n${response.body}");
      print("========================================================\n");

      if (response.statusCode == 403 || response.statusCode == 401) {
        await App.prefs.clear();
        Get.offAll(() => Login());
        return;
      }

      var data = jsonDecode(response.body);
      final dynamic rawList =
          data is Map ? (data['data'] ?? data['sub_services']) : data;

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (rawList is List) {
          subServices =
              rawList.map((e) => SubServiceModel.fromJson(e)).toList();
        } else if (rawList is Map) {
          subServices = [SubServiceModel.fromJson(rawList)];
        } else if (data is Map &&
            (data.containsKey('title') ||
                data.containsKey('name') ||
                data.containsKey('order_fields') ||
                data.containsKey('order_field_titles') ||
                data.containsKey('is_golden') ||
                data.containsKey('id'))) {
          subServices = [SubServiceModel.fromJson(data)];
        } else {
          subServices = [];
        }
      } else {
        subServices = [];
        showAppSnackbar(
          "خطأ",
          data is Map ? (data['message'] ?? "حدث خطأ") : "حدث خطأ",
        );
      }
    } catch (e, stack) {
      print("Error in getService: $e\n$stack");
      subServices = [];
      showAppSnackbar("خطأ", "حدث خطأ أثناء الاتصال. حاول لاحقًا.");
    }

    isLoading = false;
    update();
  }

  @override
  void onInit() {
    if (Get.arguments != null && Get.arguments is Map) {
      final args = Get.arguments as Map;
      if (args['serviceId'] != null) {
        serviceId = args['serviceId'] is int
            ? args['serviceId'] as int
            : int.tryParse(args['serviceId'].toString()) ?? 0;
        if (serviceId > 0) {
          getService(serviceId);
        }
      }
    }
    super.onInit();
  }
}
