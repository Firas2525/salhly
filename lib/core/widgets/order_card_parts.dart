import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Payment status banner used inside expanded order tickets.
class OrderPaymentBanner extends StatelessWidget {
  final bool isPaid;
  final String? amount;

  const OrderPaymentBanner({super.key, required this.isPaid, this.amount});

  @override
  Widget build(BuildContext context) {
    final color = isPaid ? const Color(0xFF16A34A) : const Color(0xFFEA580C);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(
              isPaid ? Icons.check_rounded : Icons.hourglass_bottom_rounded,
              color: Colors.white,
              size: 17,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'حالة الدفع',
                  style: GoogleFonts.cairo(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF64748B),
                    height: 1.1,
                  ),
                ),
                Text(
                  isPaid ? 'تم الدفع' : 'لم يتم الدفع بعد',
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: color,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          if (amount != null && amount!.isNotEmpty)
            Text(
              '$amount ل.س',
              style: GoogleFonts.cairo(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: const Color(0xFF0F172A),
              ),
            ),
        ],
      ),
    );
  }
}

/// Solid primary action button for order tickets.
class OrderActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final Color color;
  final bool outlined;

  const OrderActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.color = const Color(0xFF0F172A),
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: outlined ? color : Colors.white),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: outlined ? color : Colors.white,
          ),
        ),
      ],
    );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(13),
    );

    if (outlined) {
      return OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: color.withValues(alpha: 0.5), width: 1.3),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          backgroundColor: Colors.white,
          shape: shape,
        ),
        child: child,
      );
    }
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        shape: shape,
      ),
      child: child,
    );
  }
}

