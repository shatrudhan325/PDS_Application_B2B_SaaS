import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pds_app/features/Location_Get&Finde_Mock/map_view.dart';

class FooterLocation extends StatelessWidget {
  final double scale;

  const FooterLocation({super.key, required this.scale});

  @override
  Widget build(BuildContext context) {
    final bool isMobile = Get.width < 600;
    final double mapHeight = isMobile ? 220 * scale : 260 * scale;

    return Container(
      padding: EdgeInsets.all(12 * scale),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22 * scale),
        boxShadow: [
          BoxShadow(
            blurRadius: 16 * scale,
            offset: Offset(0, 6 * scale),
            color: Colors.black.withOpacity(0.05),
          ),
        ],
      ),
      child: SizedBox(
        height: mapHeight,
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18 * scale),
              child: const MapView(),
            ),
            Positioned(
              left: 10 * scale,
              top: 10 * scale,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 10 * scale,
                  vertical: 6 * scale,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16 * scale),
                ),
                child: Text(
                  '2.5 km away',
                  style: TextStyle(
                    fontSize: 11 * scale,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
