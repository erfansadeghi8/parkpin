// ignore_for_file: depend_on_referenced_packages, avoid_print
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class HomeScreenController extends GetxController {
  final MapController mapController = MapController();
  final Geocoding geocoding = Geocoding();

  final Rx<LatLng?> currentLocation = Rx<LatLng?>(null);
  final Rx<LatLng?> markerLocation = Rx<LatLng?>(null);
  static const LatLng _fallbackCenter = LatLng(35.6892, 51.3890);
  final Distance _distance = const Distance();
  final RxList<LatLng> routePoints = <LatLng>[].obs;
  final TextEditingController textYadasht = TextEditingController();
  final Rx<File?> imageCarPin = Rx<File?>(null);
  final ImagePicker _imagePicker = ImagePicker();
  final RxString textTitle = "".obs;

  final RxDouble routeDistanceMeters = 0.0.obs;
  final RxDouble routeDurationSeconds = 0.0.obs;
  final RxInt index = 0.obs;

  final RxBool isLoadingLocation = false.obs;
  final RxBool ispickinOnMap = false.obs;
  final RxBool showRoueLine = true.obs;
  final RxBool isLoadingRoute = false.obs;
  final RxBool issaveShow = false.obs;

  final RxString locationError = ''.obs;
  final RxString address = ''.obs;

  bool _hasCenteredOnce = false;

  static const String _parkSessionKey = 'parkpin_active_session_v1';
  final RxString parkedTimeText = ''.obs;

  @override
  void onInit() {
    super.onInit();
    ever<LatLng?>(currentLocation, (loc) {
      if (loc != null && !_hasCenteredOnce) {
        _hasCenteredOnce = true;
        _safeMove(loc, 18.0);
      }
    });
    fetchCurrentLocation();
    loadParkSession();
  }

  void _safeMove(LatLng target, double zoom) {
    try {
      mapController.move(target, zoom);
    } catch (_) {}
  }

  void focusOnCurrentLocation() {
    final loc = currentLocation.value;
    if (loc != null) {
      _safeMove(loc, 18.0);
    } else {
      fetchCurrentLocation();
    }
  }

  void focusOnarkedLoacation() {
    final parked = markerLocation.value;
    if (parked != null) {
      _safeMove(parked, 18.0);
    }
  }

  /// دریافت موقعیت مکانی فعلی کاربر و تبدیل آن به آدرس خوانا
  Future<void> fetchCurrentLocation() async {
    isLoadingLocation.value = true;
    locationError.value = '';

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        locationError.value = 'لطفاً GPS گوشی را روشن کنید';
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          locationError.value = 'مجوز دسترسی به موقعیت مکانی رد شد';
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        locationError.value =
            'مجوز لوکیشن برای همیشه رد شده؛ از تنظیمات اپ فعال کنید';
        await Geolocator.openLocationSettings();
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final latLng = LatLng(position.latitude, position.longitude);
      currentLocation.value = latLng;
      if (markerLocation.value != null && !ispickinOnMap.value) {
        fetchRoutePoints();
      }
      await getAddressFromCoordinates(position.latitude, position.longitude);
    } finally {
      isLoadingLocation.value = false;
    }
  }

  Future<void> getAddressFromCoordinates(
    double latitude,
    double longitude,
  ) async {
    try {
      final url = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': latitude.toString(),
        'lon': longitude.toString(),
        'accept-language': 'fa',
      });

      final response = await http.get(
        url,
        headers: {'User-Agent': 'MyFlutterMapApp/1.0'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final addressData = data['address'];

        final street =
            addressData['road'] ??
            addressData['pedestrian'] ??
            addressData['residential'] ??
            '';

        final city =
            addressData['city'] ??
            addressData['town'] ??
            addressData['village'] ??
            addressData['municipality'] ??
            '';

        final province = addressData['state'] ?? '';

        final parts = <String>[
          province,
          city,
          street,
        ].where((e) => e.toString().trim().isNotEmpty).toList();

        address.value = parts.isNotEmpty ? parts.join('، ') : 'آدرس یافت نشد';

        print('Address: ${address.value}');
      } else {
        address.value = 'خطا در دریافت آدرس';
        print('API Error: ${response.statusCode}');
      }
    } catch (e) {
      address.value = 'امکان دریافت آدرس وجود ندارد';
      print('Address Error: $e');
    }
  }

  void startPickingOnMap() {
    ispickinOnMap.value = true;
    showRoueLine.value = false;
    issaveShow.value = false;

    routePoints.clear();
    routeDistanceMeters.value = 0.0;
    routeDurationSeconds.value = 0.0;

    final initiaPin =
        markerLocation.value ?? currentLocation.value ?? _fallbackCenter;
    markerLocation.value = initiaPin;
    _safeMove(initiaPin, 18.0);
  }

  void onMapPositionChanged(MapCamera camera, bool hasGesturs) {
    if (!ispickinOnMap.value || !hasGesturs) return;
    markerLocation.value = camera.center;
  }

  Future<void> confirmParkPin() async {
    if (ispickinOnMap.value) {
      final selected = markerLocation.value ?? mapController.camera.center;
      markerLocation.value = selected;
      ispickinOnMap.value = false;
      showRoueLine.value = true;
      issaveShow.value = true;
      if (parkedTimeText.value.isEmpty) {
        parkedTimeText.value = newData();
      }
      fetchRoutePoints();
      return;
    }

    final current = currentLocation.value;
    if (current == null) {
      Get.snackbar("خطا", "موقعیت فعلی در دسترس نیست");
      return;
    }

    markerLocation.value = current;
    showRoueLine.value = true;
    fetchRoutePoints();
    _safeMove(current, 18.0);
    issaveShow.value = true;

    if (parkedTimeText.value.isEmpty) {
      parkedTimeText.value = newData();
    }
  }

  double? get distanceToParkedMesters {
    final start = currentLocation.value;
    final end = markerLocation.value;
    if (start == null || end == null) return null;
    return _distance.as(LengthUnit.Meter, start, end);
  }

  Future<void> fetchRoutePoints() async {
    final start = currentLocation.value;
    final end = markerLocation.value;

    if (start == null || end == null || ispickinOnMap.value) {
      routePoints.clear();
      routeDistanceMeters.value = 0.0;
      routeDurationSeconds.value = 0.0;
      return;
    }

    isLoadingRoute.value = true;
    try {
      // OSRM عمومی: فرمت longitude,latitude است
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/foot/'
        '${start.longitude},${start.latitude};${end.longitude},${end.latitude}'
        '?overview=full&geometries=geojson',
      );

      final response = await http.get(
        url,
        headers: {'User-Agent': 'ParkPinFlutterApp/1.0'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final routes = data['routes'] as List?;
        if (routes != null && routes.isNotEmpty) {
          final firstRoute = routes.first as Map<String, dynamic>;
          routeDistanceMeters.value =
              (firstRoute['distance'] as num?)?.toDouble() ?? 0.0;
          routeDurationSeconds.value =
              (firstRoute['duration'] as num?)?.toDouble() ?? 0.0;

          final coords = firstRoute['geometry']['coordinates'] as List;
          final points = coords.map<LatLng>((c) {
            final lon = (c[0] as num).toDouble();
            final lat = (c[1] as num).toDouble();
            return LatLng(lat, lon);
          }).toList();

          if (points.isNotEmpty) {
            points.first = start;
            points.last = end;
          }
          routePoints.assignAll(points);
          return;
        }
      }

      // fallback در صورت خطای شبکه یا نبودن مسیر
      routeDistanceMeters.value = 0.0;
      routeDurationSeconds.value = 0.0;
      routePoints.assignAll([start, end]);
    } catch (_) {
      routeDistanceMeters.value = 0.0;
      routeDurationSeconds.value = 0.0;
      routePoints.assignAll([start, end]);
    } finally {
      isLoadingRoute.value = false;
    }
  }

  Future<void> endParkSession() async {
    index.value = 0;
    issaveShow.value = false;
    parkedTimeText.value = '';
    textTitle.value = '';
    textYadasht.clear();
    markerLocation.value = null;
    routePoints.clear();
    routeDistanceMeters.value = 0.0;
    routeDurationSeconds.value = 0.0;
    _deleteStoredPhotoIfAny();
    imageCarPin.value = null;
    await clearParkSession();
  }

  String newData() {
    final now = DateTime.now();
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    final result = '$hour:$minute';
    debugPrint(result);
    return result;
  }

  Future<void> getPhotoCarPin({required bool fromCamera}) async {
    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 80,
      );

      if (picked == null) return;
      final savedPath = await _persistPhotoLocally(File(picked.path));
      imageCarPin.value = savedPath != null
          ? File(savedPath)
          : File(picked.path);
      await saveParkSession();
    } catch (e) {
      debugPrint('getPhotoCarPin error: $e');
    }
  }

  void _deleteStoredPhotoIfAny() {
    final currentFile = imageCarPin.value;
    if (currentFile != null &&
        currentFile.path.contains('park_photos') &&
        currentFile.existsSync()) {
      try {
        currentFile.deleteSync();
      } catch (_) {}
    }
  }

  Future<void> clearPhotoCarPin() async {
    _deleteStoredPhotoIfAny();
    imageCarPin.value = null;
    await saveParkSession();
  }

  String get formattedDistance {
    final meters = routeDistanceMeters.value > 0
        ? routeDistanceMeters.value
        : (distanceToParkedMesters ?? 0.0);

    if (meters <= 0) return 'در حال محاسبه...';
    if (meters < 1000) {
      return '${meters.round()} متر';
    }
    return '${(meters / 1000).toStringAsFixed(1)} کیلومتر';
  }

  /// محاسبه زمان تقریبی پیاده‌روی
  String get formattedWalkingTime {
    double seconds = routeDurationSeconds.value;

    // اگر OSRM زمان نداد، بر اساس سرعت متوسط پیاده‌روی (حدود ۱.۳ متر بر ثانیه) تخمین می‌زند
    if (seconds <= 0) {
      final meters = distanceToParkedMesters ?? 0.0;
      if (meters <= 0) return '';
      seconds = meters / 1.3;
    }

    final minutes = (seconds / 60).ceil();
    return '$minutes دقیقه پیاده‌روی';
  }

  Future<String?> _persistPhotoLocally(File sourceFile) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final photosDir = Directory('${appDir.path}/park_photos');
      if (!await photosDir.exists()) {
        await photosDir.create(recursive: true);
      }

      final fileName = 'park_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final savedFile = await sourceFile.copy('${photosDir.path}/$fileName');
      return savedFile.path;
    } catch (e) {
      debugPrint('persistPhoto error: $e');
      return sourceFile.path;
    }
  }

  Future<void> saveParkSession() async {
    final parked = markerLocation.value;
    if (parked == null) return;

    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode({
      'lat': parked.latitude,
      'lng': parked.longitude,
      'timeText': parkedTimeText.value.isNotEmpty
          ? parkedTimeText.value
          : newData(),
      'note': textTitle.value,
      'photoPath': imageCarPin.value?.path,
      'index': index.value,
    });

    await prefs.setString(_parkSessionKey, payload);
  }

  Future<void> loadParkSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_parkSessionKey);
    if (raw == null || raw.isEmpty) return;

    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final lat = (map['lat'] as num?)?.toDouble();
      final lng = (map['lng'] as num?)?.toDouble();
      if (lat == null || lng == null) return;

      markerLocation.value = LatLng(lat, lng);
      parkedTimeText.value = map['timeText'] as String? ?? '';
      textTitle.value = map['note'] as String? ?? '';
      textYadasht.text = textTitle.value;

      final photoPath = map['photoPath'] as String?;
      if (photoPath != null && photoPath.isNotEmpty) {
        final file = File(photoPath);
        if (await file.exists()) {
          imageCarPin.value = file;
        }
      }

      issaveShow.value = true;
      showRoueLine.value = true;
      index.value = (map['index'] as int?) ?? 1;

      if (currentLocation.value != null) {
        fetchRoutePoints();
      }
    } catch (e) {
      debugPrint('loadParkSession error: $e');
    }
  }

  Future<void> clearParkSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_parkSessionKey);
    await clearPhotoCarPin();

  }

  Future<void> openExternalNavigationToCar() async {
  final parked = markerLocation.value;
  if (parked == null) {
    Get.snackbar('خطا', 'محل پارک خودرو ثبت نشده است');
    return;
  }

  // هم‌زمان مسیر داخلی را هم به‌روز نگه می‌داریم
  focusOnarkedLoacation();
  await fetchRoutePoints();

  final origin = currentLocation.value;
  final Uri googleMapsUrl = Uri.parse(
    origin != null
        ? 'https://www.google.com/maps/dir/?api=1'
            '&origin=${origin.latitude},${origin.longitude}'
            '&destination=${parked.latitude},${parked.longitude}'
            '&travelmode=walking'
        : 'https://www.google.com/maps/dir/?api=1'
            '&destination=${parked.latitude},${parked.longitude}'
            '&travelmode=walking',
  );

  try {
    final launched = await launchUrl(
      googleMapsUrl,
      mode: LaunchMode.externalApplication,
    );
    if (!launched) {
      Get.snackbar('توجه', 'امکان باز کردن اپلیکیشن نقشه وجود ندارد');
    }
  } catch (e) {
    debugPrint('openExternalNavigationToCar error: $e');
    Get.snackbar('خطا', 'خطا در اجرای مسیریابی خارجی');
  }
}

  @override
  void onClose() async {
    textYadasht.dispose();
    mapController.dispose();
    // ignore: unrelated_type_equality_checks
    if(index == 0) {
     await clearParkSession();
    }
    super.onClose();
  }
}
