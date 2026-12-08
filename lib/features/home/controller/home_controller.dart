import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:salhly/features/auth/view/login.dart';
import 'package:salhly/features/home/model/privacy_policy_model.dart';

import '../../../app.dart';
import '../../../core/utils/app_api.dart';
import '../../../main.dart';
import '../../../core/utils/ui_utils.dart';
import 'package:salhly/models/user_model.dart';
import '../../../notifiction_services.dart';
import '../model/about_us_model.dart';
import '../model/bunner_model.dart';
import '../model/contact_us_model.dart';
import '../model/service_model.dart';
import '../model/offer_model.dart';
import '../../notifications/model/notification.dart';
import 'package:salhly/features/notifications/service/notifications_service.dart';
import 'package:salhly/services/exchange_rate_service.dart';

class HomeController extends GetxController {
  static const Duration _apiTimeout = Duration(seconds: 12);
  static const Duration _heavyApiTimeout = Duration(seconds: 20);

  bool isLoading = false;
  bool _isLoadingSecondary = false;
  List<BannerModel> banners = [];
  List<ServicesModel> services = [];
  List<ServicesModel> goldenServices = [];
  List<Offer> offers = [];
  List<Offer> exchangeOffers = [];
  double? usdSypRate;
  String? usdSypLastUpdated;
  bool isLoadingExchangeRate = false;
  TextEditingController myPhone = TextEditingController();
  TextEditingController myPassword = TextEditingController();
  TextEditingController myName = TextEditingController();
  TextEditingController myEmail = TextEditingController();
  AboutUsModel? aboutUsModel;
  ContactUsModel? contactUsModel;

  // current logged user
  UserModel? user;
  PrivacyPolicyModel? privacyPolicyModel;

  Future<void> _forceLogout() async {
    await App.prefs.clear();
    user = null;
    update();
    Get.offAll(() => Login());
  }

  dynamic _tryDecodeBody(String body) {
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  bool _isHtmlResponse(String body) {
    final trimmed = body.trimLeft().toLowerCase();
    return trimmed.startsWith('<!doctype html>') ||
        trimmed.startsWith('<html') ||
        trimmed.contains('<!doctype html>') ||
        trimmed.contains('<html');
  }

  File? imageFile;

  bool _isInitializing = false;
  bool _hasInitialized = false;

  // App appearance values from /api/app-appearance/show
  String appTitle = '';
  String appTopBackground = '';
  String appBottomBackground = '';
  String appTabbarBackground = '';
  String replaceTitle = '';
  String replaceDesc = '';
  String replaceImage = '';
  String buyTitle = '';
  String buyDesc = '';
  String buyImage = '';
  String goldenTitle = '';
  String goldenDesc = '';
  String goldenImage = '';

  String get fullGoldenImage {
    if (goldenImage.isEmpty) return '';
    if (goldenImage.startsWith('http://') || goldenImage.startsWith('https://')) {
      return goldenImage;
    }
    final clean = goldenImage.startsWith('/') ? goldenImage.substring(1) : goldenImage;
    if (clean.startsWith('storage/')) {
      return 'https://www.salhly.lareenmedco.com/$clean';
    }
    return 'https://www.salhly.lareenmedco.com/storage/$clean';
  }

  // Notifications
  List<NotificationModel> notifications = [];
  int unreadNotificationsCount = 0;

  pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) {
      imageFile = File(picked.path);
      update();
    }
  }

  logout() async {
    isLoading = true;
    update();

    try {
      String? token = App.prefs.getString('token');
      var headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      };
      var request = http.Request('GET', Uri.parse('${AppApi.baseUrl}/out'));
      request.headers.addAll(headers);

      http.StreamedResponse response = await request.send();
      var responseBody = await response.stream.bytesToString();

      if (response.statusCode == 403 || response.statusCode == 401) {
        await _forceLogout();
        return;
      }

      var data = _tryDecodeBody(responseBody);

      print(data);
      if (response.statusCode == 200) {
        showAppSnackbar("نجاح", "تم تسجيل الخروج بنجاح");
        await App.prefs.clear();
        // Clear in-memory user and update listeners so UI (drawer) refreshes
        user = null;
        update();
        Get.offAll(() => Login());
      } else {
        showAppSnackbar("خطأ", data?['message'] ?? "حدث خطأ", isError: true);
      }
    } catch (e) {
      print(e);
      showAppSnackbar("خطأ", "حدث خطأ. حاول لاحقًا.", isError: true);
    }

    isLoading = false;
    update();
  }

  deleteAccount() async {
    isLoading = true;
    update();
    try {
      String? token = App.prefs.getString('token');
      var headers = {'Authorization': 'Bearer $token'};
      var request = http.Request(
        'POST',
        Uri.parse('${AppApi.baseUrl}/user/delete'),
      );
      request.headers.addAll(headers);

      http.StreamedResponse response = await request.send();
      var responseBody = await response.stream.bytesToString();

      if (response.statusCode == 403 || response.statusCode == 401) {
        await _forceLogout();
        return;
      }

      var data = _tryDecodeBody(responseBody);

      print(response.statusCode);
      if (response.statusCode.toString().substring(0, 1) == "2") {
        showAppSnackbar("نجاح", "تم حذف الحساب بنجاح");
        await App.prefs.clear();
        // Clear in-memory user and update UI
        user = null;
        update();
        Get.offAll(() => Login());
      } else {
        showAppSnackbar("خطأ", data?['message'] ?? "حدث خطأ", isError: true);
      }
    } catch (e) {
      print(e);
      showAppSnackbar("خطأ", "حدث خطأ. حاول لاحقًا.", isError: true);
    }

    isLoading = false;
    update();
  }

  getAds({bool showError = false}) async {
    try {
      String? token = App.prefs.getString('token');
      var headers = {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
        'Accept-Language': 'ar',
      };
      var uri = Uri.parse("${AppApi.baseUrl}/banner/get");

      var request = http.Request('GET', uri);

      request.headers.addAll(headers);
      var response = await request.send().timeout(_apiTimeout);
      var responseBody =
          await response.stream.bytesToString().timeout(_apiTimeout);

      if (response.statusCode == 403 || response.statusCode == 401) {
        return;
      }

      var data = _tryDecodeBody(responseBody);
      if (_isHtmlResponse(responseBody) || data == null) {
        return;
      }

      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 220) {
        banners = (data['data'] as List)
            .map((e) => BannerModel.fromJson(e))
            .toList();
        update();
      } else {
        if (showError) {
          showAppSnackbar("خطأ", data?['message'] ?? "حدث خطأ", isError: true);
        }
      }
    } catch (e) {
      if (showError) {
        showAppSnackbar(
          "خطأ",
          "حدث خطأ أثناء الاتصال. حاول لاحقًا.",
          isError: true,
        );
      }
    }
  }

  getServices() async {
    try {
      String? token = App.prefs.getString('token');
      var headers = {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
        'Accept-Language': 'ar',
      };
      var uri = Uri.parse("${AppApi.baseUrl}/service/get");

      var request = http.Request('GET', uri);

      request.headers.addAll(headers);
      var response = await request.send().timeout(_apiTimeout);
      var responseBody =
          await response.stream.bytesToString().timeout(_apiTimeout);

      if (response.statusCode == 403 || response.statusCode == 401) {
        return;
      }

      var data = _tryDecodeBody(responseBody);
      if (_isHtmlResponse(responseBody) || data == null) {
        return;
      }
      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 210) {
        services = (data["data"] as List)
            .map((e) => ServicesModel.fromJson(e))
            .toList();
        update();
      }
    } catch (e) {}
  }

  getGoldenServices() async {
    try {
      final token = App.prefs.getString('token');
      final headers = {
        'Accept': 'application/json',
        'Accept-Language': 'ar',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final response = await http
          .get(
            Uri.parse(AppApi.getGoldenServices),
            headers: headers,
          )
          .timeout(_apiTimeout);

      if (response.statusCode == 403 || response.statusCode == 401) {
        return;
      }

      final data = _tryDecodeBody(response.body);
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          data is Map<String, dynamic> &&
          data['data'] is List) {
        goldenServices = (data['data'] as List)
            .map((item) => ServicesModel.fromJson(item))
            .toList();
        update();
      }
    } catch (e) {}
  }

  getContactUs() async {
    try {
      String? token = App.prefs.getString('token');

      var headers = {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
        'Accept-Language': 'ar',
      };

      var uri = Uri.parse("${AppApi.baseUrl}/PrivacyPolicy/ContactUs");
      var request = http.Request('GET', uri);

      request.headers.addAll(headers);
      var response = await request.send().timeout(_apiTimeout);
      var responseBody =
          await response.stream.bytesToString().timeout(_apiTimeout);

      if (response.statusCode == 403 || response.statusCode == 401) {
        return;
      }

      var data = _tryDecodeBody(responseBody);
      if (_isHtmlResponse(responseBody) || data == null) {
        return;
      }

      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 220) {
        contactUsModel = ContactUsModel.fromJson(data["data"]);
        update();
      }
    } catch (e) {}
  }

  getOffers() async {
    try {
      var headers = {'Accept': 'application/json', 'Accept-Language': 'en'};
      var uri = Uri.parse("https://www.salhly.lareenmedco.com/api/offers/get");

      var request = http.Request('GET', uri);
      request.headers.addAll(headers);
      var response = await request.send().timeout(_heavyApiTimeout);
      var responseBody =
          await response.stream.bytesToString().timeout(_heavyApiTimeout);

      if (response.statusCode == 403 || response.statusCode == 401) {
        return;
      }

      var data = _tryDecodeBody(responseBody);

      if (response.statusCode == 200) {
        if (data != null && data['data'] is List) {
          offers = (data['data'] as List)
              .whereType<Map>()
              .map((e) => Offer.fromJson(e))
              .toList();
          update();
        }
      }
    } catch (e) {}
  }

  getExchangeOffers() async {
    try {
      var headers = {'Accept': 'application/json', 'Accept-Language': 'en'};
      var uri = Uri.parse(
        "https://www.salhly.lareenmedco.com/api/offers/get_exchange",
      );

      var request = http.Request('GET', uri);
      request.headers.addAll(headers);
      var response = await request.send().timeout(_heavyApiTimeout);
      var responseBody =
          await response.stream.bytesToString().timeout(_heavyApiTimeout);

      if (response.statusCode == 403 || response.statusCode == 401) {
        return;
      }

      var data = _tryDecodeBody(responseBody);

      if (response.statusCode == 200) {
        if (data != null && data['data'] is List) {
          exchangeOffers = (data['data'] as List)
              .whereType<Map>()
              .map((e) => Offer.fromJson(e))
              .toList();
          update();
        }
      }
    } catch (e) {}
  }

  getAppAppearance() async {
    try {
      String? token = App.prefs.getString('token');
      var headers = {'Accept': 'application/json', 'Accept-Language': 'en'};
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      var uri = Uri.parse(
        'https://www.salhly.lareenmedco.com/api/app-appearance/show',
      );
      var request = http.Request('GET', uri);
      request.headers.addAll(headers);
      var response = await request.send().timeout(_apiTimeout);
      var responseBody =
          await response.stream.bytesToString().timeout(_apiTimeout);

      if (response.statusCode == 403 || response.statusCode == 401) {
        print('HomeController.getAppAppearance: ${response.statusCode}');
        return;
      }

      var data = _tryDecodeBody(responseBody);
      if (_isHtmlResponse(responseBody) || data == null) {
        print('HomeController.getAppAppearance received HTML or invalid JSON');
        return;
      }

      if (response.statusCode == 200 && data != null && data['data'] != null) {
        final appData = data['data'];
        appTitle = appData['title'] ?? '';
        appTopBackground = appData['top_background'] ?? '';
        appBottomBackground = appData['bottom_background'] ?? '';
        appTabbarBackground = appData['tabbar_background'] ?? '';

        replaceTitle = appData['replace']?['title'] ?? '';
        replaceDesc = appData['replace']?['desc'] ?? '';
        replaceImage = appData['replace']?['image'] ?? '';

        buyTitle = appData['buy']?['title'] ?? '';
        buyDesc = appData['buy']?['desc'] ?? '';
        buyImage = appData['buy']?['image'] ?? '';

        goldenTitle = appData['golden']?['title'] ?? '';
        goldenDesc = appData['golden']?['desc'] ?? '';
        goldenImage = appData['golden']?['image'] ?? '';

        await App.prefs.setString('app_title', appTitle);
        await App.prefs.setString('app_top_background', appTopBackground);
        await App.prefs.setString('app_bottom_background', appBottomBackground);
        await App.prefs.setString('app_tabbar_background', appTabbarBackground);
        await App.prefs.setString('app_replace_title', replaceTitle);
        await App.prefs.setString('app_replace_desc', replaceDesc);
        await App.prefs.setString('app_replace_image', replaceImage);
        await App.prefs.setString('app_buy_title', buyTitle);
        await App.prefs.setString('app_buy_desc', buyDesc);
        await App.prefs.setString('app_buy_image', buyImage);
        await App.prefs.setString('app_golden_title', goldenTitle);
        await App.prefs.setString('app_golden_desc', goldenDesc);
        await App.prefs.setString('app_golden_image', goldenImage);

        update();
      } else {
        print(
          'Error loading app appearance: ${response.statusCode} ${data?['message'] ?? ''}',
        );
      }
    } catch (e) {
      print('Exception loading app appearance: $e');
    }
  }

  getAboutUs() async {
    try {
      String? token = App.prefs.getString('token');

      var headers = {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
        'Accept-Language': 'ar',
      };

      var uri = Uri.parse("${AppApi.baseUrl}/PrivacyPolicy/About_us");
      var request = http.Request('GET', uri);

      request.headers.addAll(headers);
      var response = await request.send().timeout(_apiTimeout);
      var responseBody =
          await response.stream.bytesToString().timeout(_apiTimeout);

      if (response.statusCode == 403 || response.statusCode == 401) {
        return;
      }

      var data = _tryDecodeBody(responseBody);
      if (_isHtmlResponse(responseBody) || data == null) {
        return;
      }

      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 220) {
        aboutUsModel = AboutUsModel.fromJson(data["data"]);
        update();
      }
    } catch (e) {}
  }

  getUser() async {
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
      var response = await request.send().timeout(_apiTimeout);
      var responseBody =
          await response.stream.bytesToString().timeout(_apiTimeout);

      var data = _tryDecodeBody(responseBody);
      if (response.statusCode == 403 || response.statusCode == 401) {
        return;
      }

      if (_isHtmlResponse(responseBody) || data == null) {
        return;
      }

      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 210 ||
          response.statusCode == 220) {
        if (data is Map && data['data'] is Map) {
          user = UserModel.fromJson(Map<String, dynamic>.from(data['data']));
          update();
        }
      }
    } catch (e) {}
  }

  Future<NotificationsResponse?> getNotifications({
    int page = 1,
    int perPage = 10,
    bool reset = true,
  }) async {
    try {
      final response = await NotificationsService().getNotifications(
        page: page,
        perPage: perPage,
      );
      if (response != null) {
        if (reset) {
          notifications = response.data;
        } else {
          notifications.addAll(response.data);
        }
        unreadNotificationsCount = response.unreadCount;
        update();
      }
      return response;
    } catch (e) {
      print('Error fetching notifications: $e');
      return null;
    }
  }

  getPrivacyPolicy() async {
    isLoading = true;
    update();

    try {
      String? token = App.prefs.getString('token');

      var headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
        'Accept-Language': 'ar',
      };

      var uri = Uri.parse("${AppApi.baseUrl}/PrivacyPolicy/get");
      var request = http.Request('GET', uri);

      request.headers.addAll(headers);
      var response = await request.send();
      var responseBody = await response.stream.bytesToString();

      if (response.statusCode == 403 || response.statusCode == 401) {
        print('HomeController.getPrivacyPolicy: ${response.statusCode}');
        return;
      }

      var data = _tryDecodeBody(responseBody);
      if (_isHtmlResponse(responseBody) || data == null) {
        print('HomeController.getPrivacyPolicy received HTML or invalid JSON');
        return;
      }
      print(data ?? responseBody);

      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 220) {
        privacyPolicyModel = PrivacyPolicyModel.fromJson(data["data"]);
      } else {
        //  showAppSnackbar("خطأ", data?['message'] ?? "حدث خطأ", isError: true);
      }
    } catch (e) {
      print(e);
      /*showAppSnackbar(
        "خطأ",
        "حدث خطأ أثناء الاتصال. حاول لاحقًا.",
        isError: true,
      );*/
    }

    isLoading = false;
    update();
  }

  @override
  void onInit() {
    appTitle = App.prefs.getString('app_title') ?? '';
    appTopBackground = App.prefs.getString('app_top_background') ?? '';
    appBottomBackground = App.prefs.getString('app_bottom_background') ?? '';
    appTabbarBackground = App.prefs.getString('app_tabbar_background') ?? '';
    replaceTitle = App.prefs.getString('app_replace_title') ?? '';
    replaceDesc = App.prefs.getString('app_replace_desc') ?? '';
    replaceImage = App.prefs.getString('app_replace_image') ?? '';
    buyTitle = App.prefs.getString('app_buy_title') ?? '';
    buyDesc = App.prefs.getString('app_buy_desc') ?? '';
    buyImage = App.prefs.getString('app_buy_image') ?? '';
    goldenTitle = App.prefs.getString('app_golden_title') ?? '';
    goldenDesc = App.prefs.getString('app_golden_desc') ?? '';
    goldenImage = App.prefs.getString('app_golden_image') ?? '';
    initializeHome();
    super.onInit();
  }

  Future<void> _timedCall(
    String name,
    Future<dynamic> Function() action,
    Map<String, int> timingsMs,
  ) async {
    final sw = Stopwatch()..start();
    try {
      await action();
      sw.stop();
      timingsMs[name] = sw.elapsedMilliseconds;
      print('[HOME_PERF] ✅ $name: ${sw.elapsedMilliseconds} ms');
    } catch (e) {
      sw.stop();
      timingsMs[name] = sw.elapsedMilliseconds;
      print('[HOME_PERF] ❌ $name FAILED (${sw.elapsedMilliseconds} ms): $e');
    }
  }

  // Initialize home data:
  // Stage 1 loads ONLY the critical Home UI APIs (ads, services, golden services)
  // so the Home screen opens fast without blocking on heavy/secondary APIs.
  // Stage 2 loads the remaining APIs in small staggered background batches.
  Future<void> initializeHome({bool force = false}) async {
    if (!force && _hasInitialized) {
      return;
    }
    if (_isInitializing) {
      return;
    }

    _isInitializing = true;
    // Show full loading skeleton only on first load (not when pulling to refresh existing data)
    final shouldShowFullLoader = services.isEmpty && banners.isEmpty;
    if (shouldShowFullLoader) {
      isLoading = true;
      update();
    }

    final stage1Sw = Stopwatch()..start();
    final Map<String, int> stage1Timings = {};

    print('[HOME_PERF] ================================================');
    print('[HOME_PERF] 🚀 Stage 1 (Critical Home UI) start (force=$force)');

    final String? userType = App.prefs.getString('type');
    final bool isAdminOrWorker = userType == '1' || userType == '3';

    try {
      // Stage 1: Only the 3 APIs required to render the Home Page immediately
      await Future.wait<void>([
        _timedCall('getAds (/banner/get)', () => getAds(), stage1Timings),
        _timedCall(
          'getServices (/service/get)',
          () => getServices(),
          stage1Timings,
        ),
        _timedCall(
          'getGoldenServices (/service/is_golden)',
          () => getGoldenServices(),
          stage1Timings,
        ),
      ]);
      _hasInitialized = true;
    } catch (e) {
      print('[HOME_PERF] ❌ Stage 1 error: $e');
    } finally {
      stage1Sw.stop();
      isLoading = false;
      _isInitializing = false;
      update();
      print(
        '[HOME_PERF] 🏁 Stage 1 READY (Home visible): ${stage1Sw.elapsedMilliseconds} ms',
      );
    }

    // Stage 2: Load remaining APIs in small staggered background batches (non-blocking)
    _loadSecondaryHomeData(isAdminOrWorker: isAdminOrWorker);
  }

  Future<void> _loadSecondaryHomeData({required bool isAdminOrWorker}) async {
    if (_isLoadingSecondary) return;
    _isLoadingSecondary = true;

    final stage2Sw = Stopwatch()..start();
    final Map<String, int> timingsMs = {};

    try {
      // Batch A: User profile, notifications & appearance (max 3 requests)
      await Future.wait<void>([
        if (!isAdminOrWorker)
          _timedCall('getUser (/user/find)', () => getUser(), timingsMs),
        if (!isAdminOrWorker)
          _timedCall(
            'getNotifications (/notifications)',
            () => getNotifications(),
            timingsMs,
          ),
        _timedCall(
          'getAppAppearance (/app-appearance)',
          () => getAppAppearance(),
          timingsMs,
        ),
      ]);

      // Batch B: Contact, About, external Exchange Rate & FCM token
      await Future.wait<void>([
        _timedCall(
          'getContactUs (/PrivacyPolicy/ContactUs)',
          () => getContactUs(),
          timingsMs,
        ),
        _timedCall(
          'getAboutUs (/PrivacyPolicy/About_us)',
          () => getAboutUs(),
          timingsMs,
        ),
        _timedCall(
          'getExchangeRate (multi-api)',
          () => getExchangeRate(),
          timingsMs,
        ),
        _timedCall(
          'FCM getDeviceToken',
          () => NotificationServices().getDeviceToken().timeout(_apiTimeout),
          timingsMs,
        ),
      ]);

      // Batch C: Heavier catalog APIs (offers & used products)
      await Future.wait<void>([
        _timedCall(
          'getExchangeOffers (/offers/get_exchange)',
          () => getExchangeOffers(),
          timingsMs,
        ),
        _timedCall('getOffers (/offers/get)', () => getOffers(), timingsMs),
      ]);
    } finally {
      stage2Sw.stop();
      _isLoadingSecondary = false;
      final sorted = timingsMs.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      print('[HOME_PERF] --- Stage 2 Background Summary (Slowest First) ---');
      for (final entry in sorted) {
        print('[HOME_PERF] ⏱️ ${entry.key} -> ${entry.value} ms');
      }
      print(
        '[HOME_PERF] 🏁 Stage 2 Background DONE: ${stage2Sw.elapsedMilliseconds} ms',
      );
      print('[HOME_PERF] ================================================');
    }
  }

  Future<void> getExchangeRate() async {
    if (isLoadingExchangeRate) return;
    if (usdSypRate == null) {
      final cached = ExchangeRateService.getCachedRate();
      if (cached != null) {
        usdSypRate = cached.highestRate;
        usdSypLastUpdated = cached.lastUpdated;
        update();
      }
    }

    isLoadingExchangeRate = true;
    update();

    try {
      final rateData = await ExchangeRateService.fetchUsdSypHighestRate();
      if (rateData != null) {
        usdSypRate = rateData.highestRate;
        usdSypLastUpdated = rateData.lastUpdated;
      }
    } finally {
      isLoadingExchangeRate = false;
      update();
    }
  }

  bool isReordering = false;

  Future<bool> reorderServices(List<int> serviceIds) async {
    isReordering = true;
    update();
    try {
      String? token = App.prefs.getString('token');
      var headers = {
        'Accept': 'application/json',
        'Accept-Language': 'ar',
        'Content-Type': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      var uri = Uri.parse('${AppApi.baseUrl}/service/reorder');

      // Master list of all database service IDs required by the backend
      const List<int> masterServiceIds = [
        2, 1, 3, 8, 10, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 35, 37, 39, 44, 46, 47, 48, 49
      ];

      // 1. Start with the ordered regular IDs chosen by the admin
      final List<int> fullIdsList = List<int>.from(serviceIds);

      // 2. Append any dynamic services loaded
      for (final s in services) {
        if (!fullIdsList.contains(s.id)) {
          fullIdsList.add(s.id);
        }
      }
      for (final s in goldenServices) {
        if (!fullIdsList.contains(s.id)) {
          fullIdsList.add(s.id);
        }
      }

      // 3. Append any remaining IDs from the master list (such as 2, 37, 49)
      for (final id in masterServiceIds) {
        if (!fullIdsList.contains(id)) {
          fullIdsList.add(id);
        }
      }

      final requestBody = jsonEncode({'service_ids': fullIdsList});

      print('========== [REORDER SERVICES API CALL] ==========');
      print('🚀 URL: $uri');
      print('📋 Method: POST');
      print('🔑 Headers: $headers');
      print('📦 Request Body: $requestBody');
      print('📊 Total IDs: ${fullIdsList.length}');
      print('================================================');

      var response = await http.post(uri, headers: headers, body: requestBody);

      var data = _tryDecodeBody(response.body);
      print('========== [REORDER SERVICES API RESPONSE] ==========');
      print('📥 Status Code: ${response.statusCode}');
      print('📄 Response Body: ${response.body}');
      print('====================================================');

      if (response.statusCode == 200 || response.statusCode == 201) {
        String successMsg = 'تم حفظ ترتيب الخدمات بنجاح.';
        if (data is Map) {
          if (data['data'] is String) {
            successMsg = data['data'];
          } else if (data['message'] is String) {
            successMsg = data['message'];
          }
        }
        showAppSnackbar('نجاح', successMsg);
        await getServices();
        await getGoldenServices();
        isReordering = false;
        update();
        return true;
      } else {
        String errorMsg = 'فشل تحديث الترتيب';
        if (data is Map) {
          if (data['message'] is String) {
            errorMsg = data['message'];
          } else if (data['data'] is String) {
            errorMsg = data['data'];
          }
        }
        showAppSnackbar('خطأ', errorMsg, isError: true);
      }
    } catch (e) {
      print('❌ Exception reordering services: $e');
      showAppSnackbar('خطأ', 'حدث خطأ أثناء الاتصال', isError: true);
    }
    isReordering = false;
    update();
    return false;
  }
}
