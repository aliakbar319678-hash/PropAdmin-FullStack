import 'package:flutter/material.dart';
import 'package:tenant_and_landlord_application/theme/apptheme.dart';

class TLStatusBadge extends StatelessWidget {
  final String status;
  final Color? customColor;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  const TLStatusBadge({
    super.key,
    required this.status,
    this.customColor,
    this.fontSize = 11,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
  });

  Color _resolveColor(String s) {
    if (customColor != null) return customColor!;
    final normalized = s.trim().toLowerCase().replaceAll('_', ' ');

    switch (normalized) {
      case 'active':
      case 'paid':
      case 'approved':
      case 'completed':
      case 'verified':
      case 'resolved':
      case 'accepted':
        return AppColors.success;

      case 'pending':
      case 'in progress':
      case 'under review':
      case 'submitted':
      case 'assigned':
      case 'open':
        return const Color(0xFFE65100); // Orange/Warning

      case 'expired':
      case 'rejected':
      case 'cancelled':
      case 'overdue':
      case 'failed':
      case 'unpaid':
      case 'terminated':
        return AppColors.error;

      case 'draft':
      case 'unverified':
      case 'inactive':
      default:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _resolveColor(status);
    final formattedText = status.isNotEmpty
        ? status[0].toUpperCase() + status.substring(1).replaceAll('_', ' ')
        : '';

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            formattedText,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
