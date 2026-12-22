import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:parkpin/screens/HomeScreen/home_creen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SplashController extends GetxController
    with GetSingleTickerProviderStateMixin {
  late final AnimationController animController;
  late final Animation<double> scaleAnimation;
  late final Animation<double> fadeAnimation;

  final RxString statusText = 'در حال آماده‌سازی نقشه و موقعیت...'.obs;

  @override
  void onInit() {
    super.onInit();

    animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    scaleAnimation = CurvedAnimation(
      parent: animController,
      curve: Curves.easeOutBack,
    );

    fadeAnimation = CurvedAnimation(
      parent: animController,
      curve: Curves.easeIn,
    );

    animController.forward();
  }

  @override
  void onReady() {
    super.onReady();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      statusText.value = 'بررسی وضعیت پارک ذخیره‌شده...';
      final prefs = await SharedPreferences.getInstance();
      final hasSavedParking = prefs.getBool('is_parked') ?? false;

      statusText.value = hasSavedParking
          ? 'بازیابی موقعیت خودرو...'
          : 'آماده‌سازی ParkPin...';

      // در مراحل بعدی می‌توانید دریافت مجوز و موقعیت اولیه (Geolocator) را اینجا صدا بزنید
      await Future.delayed(const Duration(milliseconds: 1400));
    } catch (_) {
      await Future.delayed(const Duration(milliseconds: 1000));
    }

    Get.off(
      () => Directionality(
        textDirection: TextDirection.rtl,
        child: HomeScreen(),
      ),
      transition: Transition.fadeIn,
      duration: const Duration(milliseconds: 450),
    );
  }

  @override
  void onClose() {
    animController.dispose();
    super.onClose();
  }
}
