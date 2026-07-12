import 'package:flutter/material.dart';

class TodaySummary extends StatelessWidget {
  final double scale;
  final double Function(double) sp;

  const TodaySummary({super.key, required this.scale, required this.sp});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18 * scale),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8 * scale,
            offset: Offset(0, 4 * scale),
          ),
        ],
      ),
      padding: EdgeInsets.symmetric(
        horizontal: 12 * scale,
        vertical: 12 * scale,
      ),
      child: Column(
        children: [
          _summaryRow(
            scale: scale,
            sp: sp,
            bgColor: const Color(0xFFEAFBF0),
            iconBg: Colors.white,
            iconColor: const Color(0xFF1AAA55),
            textColor: const Color(0xFF1AAA55),
            icon: Icons.check_circle_outline,
            text: '2 site visits planned',
          ),
          SizedBox(height: 8 * scale),
          _summaryRow(
            scale: scale,
            sp: sp,
            bgColor: const Color(0xFFFFECEC),
            iconBg: Colors.white,
            iconColor: const Color(0xFFE53935),
            textColor: const Color(0xFFE53935),
            icon: Icons.error_outline,
            text: '1 urgent issue pending',
          ),
          SizedBox(height: 8 * scale),
          _summaryRow(
            scale: scale,
            sp: sp,
            bgColor: const Color(0xFFEAF4FF),
            iconBg: Colors.white,
            iconColor: const Color(0xFF1A57D8),
            textColor: const Color(0xFF1A57D8),
            icon: Icons.list_alt_outlined,
            text: '4 tickets under review',
          ),
        ],
      ),
    );
  }

  Widget _summaryRow({
    required double scale,
    required double Function(double) sp,
    required Color bgColor,
    required Color iconBg,
    required Color iconColor,
    required Color textColor,
    required IconData icon,
    required String text,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14 * scale),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: 14 * scale,
        vertical: 10 * scale,
      ),
      child: Row(
        children: [
          Container(
            width: 34 * scale,
            height: 34 * scale,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10 * scale),
            ),
            child: Icon(icon, size: 20 * scale, color: iconColor),
          ),
          SizedBox(width: 12 * scale),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: sp(14),
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
