import 'package:flutter/material.dart';

import 'package:pds_app/core/ui/ui.dart';
import 'package:pds_app/features/Location_Get&Finde_Mock/map_view.dart';

/// Current Location footer — embeds the existing MapView, unchanged.
class FooterLocationCard extends StatelessWidget {
  const FooterLocationCard({super.key});

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final mapHeight = isMobile ? 220.0 : 260.0;

    return PdsCard(
      child: SizedBox(
        height: mapHeight,
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: PdsRadius.mdBr,
              child: const MapView(),
            ),
            Positioned(
              left: PdsSpacing.sm,
              top: PdsSpacing.sm,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: PdsSpacing.sm + 2,
                  vertical: PdsSpacing.xs + 2,
                ),
                decoration: BoxDecoration(
                  color: PdsColors.card,
                  borderRadius: PdsRadius.pill,
                ),
                child: const Text(
                  '2.5 km away',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
