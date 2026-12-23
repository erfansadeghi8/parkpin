// ignore_for_file: unrelated_type_equality_checks, deprecated_member_use

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import 'package:parkpin/screens/HomeScreen/home_screen_controller.dart';
import 'package:parkpin/string_svg.dart';

class HomeScreen extends StatelessWidget {
  HomeScreen({super.key});

  final HomeScreenController controller = Get.put(HomeScreenController());
  static const LatLng _fallbackCenter = LatLng(35.6892, 51.3890);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/icon_app/icon_app.png',
              width: 20,
              height: 20,
              fit: BoxFit.cover,
            ),
            const SizedBox(width: 8),
            const Text(
              "ParkPin",
              style: TextStyle(
                color: Colors.black,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: Obx(() {
        final userPos = controller.currentLocation.value;
        final locError = controller.locationError.value;
        final isLoading = controller.isLoadingLocation.value;
        final currentIndex = controller.index.value;

        final markers = <Marker>[
          // ۱. مارکر موقعیت فعلی کاربر (جدا از مارکر پارک)
          if (userPos != null)
            Marker(
              point: userPos,
              width: 40,
              height: 40,
              alignment: Alignment.center,
              child: SvgPicture.string(StringSvg.my, width: 40, height: 40),
            ),

          // ۲. مارکر محل پارک خودرو
          if (controller.markerLocation.value != null)
            Marker(
              point: controller.markerLocation.value!,
              width: 116,
              height: currentIndex == 1 ? 74 : 48,
              alignment: Alignment.topCenter,
              child: GestureDetector(
                onTap: controller.focusOnarkedLoacation,
                child: currentIndex == 1
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SvgPicture.string(
                            StringSvg.car_pin,
                            width: 40,
                            height: 40,
                          ),
                          const SizedBox(height: 2),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 4,
                                  offset: Offset(0, 1),
                                ),
                              ],
                            ),
                            child: const Text(
                              'خودرو پارک شده',
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                                fontFamily: 'Vazirmatn',
                              ),
                            ),
                          ),
                        ],
                      )
                    : SvgPicture.string(
                        StringSvg.car_pin,
                        width: 40,
                        height: 40,
                        colorFilter: const ColorFilter.mode(
                          Colors.amber,
                          BlendMode.modulate,
                        ),
                      ),
              ),
            ),
        ];

        return Stack(
          children: [
            Positioned.fill(
              child: FlutterMap(
                mapController: controller.mapController,
                options: MapOptions(
                  onPositionChanged: controller.onMapPositionChanged,
                  initialCenter: userPos ?? _fallbackCenter,
                  initialZoom: userPos != null ? 18.0 : 15.5,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.parkpin',
                  ),
                  if (!controller.ispickinOnMap.value &&
                      controller.showRoueLine.value &&
                      controller.routePoints.length >= 2)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: controller.routePoints.toList(),
                          strokeWidth: 4.5,
                          color: const Color.fromARGB(255, 92, 189, 2),
                          pattern: StrokePattern.dashed(segments: [10, 8]),
                        ),
                      ],
                    ),
                  if (markers.isNotEmpty) MarkerLayer(markers: markers),
                  // کلید برای رفتن به لوکیشن من / کارت پایین صفحه دوم
                  currentIndex == 0
                      ? WidgetMyLocation(
                          isLoading: isLoading,
                          controller: controller,
                        )
                      : WidgetSavedCarPageTwo(controller: controller),
                  // کارت‌های پایین برای ثبت جای پارک
                  currentIndex == 0
                      ? WidgetCartSavePark(controller: controller)
                      : const SizedBox.shrink(),
                ],
              ),
            ),

            // کارت آدرس / وضعیت در بالا
            currentIndex == 0
                ? WidgetMyAddress(
                    locError: locError,
                    isLoading: isLoading,
                    controller: controller,
                  )
                : WidgetLengthAsParkToMy(controller: controller),
          ],
        );
      }),
    );
  }
}

class WidgetMyAddress extends StatelessWidget {
  const WidgetMyAddress({
    super.key,
    required this.locError,
    required this.isLoading,
    required this.controller,
  });

  final String locError;
  final bool isLoading;
  final HomeScreenController controller;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 20,
      left: 20,
      right: 20,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: Colors.white,
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            SvgPicture.string(StringSvg.svgpinshode, width: 28, height: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                locError.isNotEmpty
                    ? locError
                    : isLoading
                    ? "در حال دریافت موقعیت فعلی..."
                    : controller.address.value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: locError.isNotEmpty ? Colors.red : Colors.black,
                  fontFamily: 'Vazirmatn',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WidgetCartSavePark extends StatelessWidget {
  const WidgetCartSavePark({super.key, required this.controller});

  final HomeScreenController controller;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 16,
      right: 16,
      bottom: 24,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              color: const Color(0xFF2563EB),
              borderRadius: BorderRadius.circular(8),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () {
                  controller.confirmParkPin();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 14,
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(
                            'assets/icons/car_icon_pin.png',
                            width: 20,
                            height: 20,
                            fit: BoxFit.cover,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'ثبت محل پارک خودرو',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontFamily: 'Vazirmatn',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'برای ذخیره موقعیت فعلی دکمه را بزنید ',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white,
                          fontFamily: 'Vazirmatn',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: controller.ispickinOnMap.value
                  ? controller.confirmParkPin
                  : controller.startPickingOnMap,
              child: Text(
                controller.ispickinOnMap.value
                    ? "ثبت محل پارک"
                    : 'تنظیم دقیق پین روی نقشه',
                style: TextStyle(
                  fontSize: 16,
                  color: controller.ispickinOnMap.value
                      ? Colors.green
                      : Colors.black54,
                  fontFamily: 'Vazirmatn',
                  fontWeight: controller.ispickinOnMap.value
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
            ),
            const SizedBox(height: 10),
            controller.issaveShow.value
                ? InkWell(
                    onTap: () async {
                      controller.index.value = 1;
                      await controller.saveParkSession();
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color.fromARGB(255, 0, 104, 69),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        child: Text(
                          "ثبت محل پارک ",
                          style: TextStyle(
                            color: Color.fromARGB(255, 255, 255, 255),
                            fontFamily: "Vazirmatn",
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ],
        ),
      ),
    );
  }
}

class WidgetMyLocation extends StatelessWidget {
  const WidgetMyLocation({
    super.key,
    required this.isLoading,
    required this.controller,
  });

  final bool isLoading;
  final HomeScreenController controller;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      right: 16,
      bottom: 200,
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(50),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: isLoading ? null : controller.focusOnCurrentLocation,
          child: SizedBox(
            width: 48,
            height: 68,
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    )
                  : const Icon(
                      Icons.my_location,
                      color: Color.fromARGB(255, 15, 115, 255),
                      size: 22,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class WidgetLengthAsParkToMy extends StatelessWidget {
  const WidgetLengthAsParkToMy({super.key, required this.controller});
  final HomeScreenController controller;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 20,
      left: 20,
      right: 20,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: Colors.white,
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            SvgPicture.string(StringSvg.humnaSvg, width: 28, height: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Obx(() {
                if (controller.isLoadingRoute.value) {
                  return const Text(
                    'در حال محاسبه مسیر و فاصله...',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Colors.black,
                      fontFamily: 'Vazirmatn',
                    ),
                  );
                }

                final dist = controller.formattedDistance;
                final time = controller.formattedWalkingTime;

                return Text(
                  time.isEmpty
                      ? 'فاصله تا خودرو : $dist'
                      : 'فاصله تا خودرو : $dist ، $time',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.black,
                    fontFamily: 'Vazirmatn',
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class WidgetSavedCarPageTwo extends StatelessWidget {
  const WidgetSavedCarPageTwo({super.key, required this.controller});

  final HomeScreenController controller;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(12),
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'خودرو پارک شده است ',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                      fontFamily: 'Vazirmatn',
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: const Color.fromARGB(99, 255, 199, 94),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(6.0),
                      child: Obx(
                        () => Text(
                          "ساعت : ${controller.parkedTimeText.value.isEmpty ? '--:--' : controller.parkedTimeText.value}",
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color.fromARGB(255, 0, 0, 0),
                            fontFamily: 'Vazirmatn',
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    // بندانگشتی عکس در صورت وجود
                    Obx(() {
                      final file = controller.imageCarPin.value;
                      if (file == null) return const SizedBox.shrink();

                      return Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: GestureDetector(
                          onTap: () => _openPhotoDialog(file, controller),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              file,
                              width: 40,
                              height: 40,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      );
                    }),
                    // دکمه دوربین
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: const BorderRadius.horizontal(
                          left: Radius.circular(12),
                        ),
                        onTap: () {
                          Get.bottomSheet(
                            Container(
                              color: Colors.white,
                              child: Wrap(
                                children: [
                                  ListTile(
                                    leading: const Icon(Icons.photo_camera),
                                    title: const Text('دوربین'),
                                    onTap: () {
                                      Get.back();
                                      controller.getPhotoCarPin(
                                        fromCamera: true,
                                      );
                                    },
                                  ),
                                  ListTile(
                                    leading: const Icon(Icons.photo_library),
                                    title: const Text('گالری'),
                                    onTap: () {
                                      Get.back();
                                      controller.getPhotoCarPin(
                                        fromCamera: false,
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Obx(() {
                            final hasPhoto =
                                controller.imageCarPin.value != null;
                            return Icon(
                              hasPhoto
                                  ? Icons.photo_camera
                                  : Icons.photo_camera_outlined,
                              color: hasPhoto
                                  ? const Color(0xFF2563EB)
                                  : const Color(0xFF475569),
                              size: 22,
                            );
                          }),
                        ),
                      ),
                    ),
                    // بخش متن یادداشت
                    Expanded(
                      child: InkWell(
                        borderRadius: const BorderRadius.horizontal(
                          right: Radius.circular(12),
                        ),
                        onTap: () {
                          controller.textTitle.value =
                              controller.textYadasht.text;
                          controller.saveParkSession();
                          Get.back();
                          Get.defaultDialog(
                            title: "یادداشت ",
                            content: TextField(
                              controller: controller.textYadasht,
                              decoration: InputDecoration(
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                            textCancel: "انصراف",
                            textConfirm: "تایید",
                            onConfirm: () {
                              controller.textTitle.value =
                                  controller.textYadasht.text;
                              Get.back();
                            },
                          );
                        },
                        child: Obx(() {
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 12,
                            ),
                            child: Text(
                              "یادداشت : ${controller.textTitle.value}",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF475569),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: const BorderSide(
                            color: Color.fromARGB(117, 182, 181, 181),
                            width: 1,
                          ),
                        ),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      onPressed: () {
                        controller.index.value = 0;
                        controller.issaveShow.value = false;
                        controller.routePoints.clear();
                        controller.markerLocation.value = null;
                      },
                      child: const Text(
                        'پایان پارک',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color.fromARGB(255, 2, 2, 2),
                          fontFamily: 'Vazirmatn',
                        ),
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(
                          255,
                          253,
                          156,
                          29,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: const BorderSide(
                            color: Color.fromARGB(117, 182, 181, 181),
                            width: 1,
                          ),
                        ),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      onPressed: () {
                        controller.openExternalNavigationToCar();
                      },
                      child: Row(
                        children: [
                          SvgPicture.string(
                            StringSvg.routerToCar,
                            width: 28,
                            height: 28,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'مسیریابی تا ماشین ',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontFamily: 'Vazirmatn',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _openPhotoDialog(File file, HomeScreenController controller) {
  Get.dialog(
    Dialog(
      backgroundColor: Colors.black,
      insetPadding: const EdgeInsets.all(16),
      child: Stack(
        alignment: Alignment.topLeft,
        children: [
          Center(
            child: InteractiveViewer(
              minScale: 1.0,
              maxScale: 4.0,
              child: Image.file(file, fit: BoxFit.contain),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: Get.back,
                icon: const Icon(Icons.close, color: Colors.white),
              ),
              IconButton(
                onPressed: () {
                  controller.clearPhotoCarPin();
                  Get.back();
                },
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
