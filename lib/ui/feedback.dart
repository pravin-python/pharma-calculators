import 'package:flutter/material.dart';

/// Snackbar toast, e.g. showToast(context, 'Example data loaded and calculated.').
/// With [actionLabel]/[onAction] it shows an action such as "Undo".
void showToast(BuildContext context, String message, {String? actionLabel, VoidCallback? onAction}) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    width: 460,
    content: Text(message),
    action: actionLabel == null ? null : SnackBarAction(label: actionLabel, onPressed: onAction ?? () {}),
  ));
}

enum BannerKind { info, success, warning, error }

/// Inline coloured message box (info / success / warning / error).
class InfoBanner extends StatelessWidget {
  const InfoBanner(this.text, {super.key, this.kind = BannerKind.info});
  final String text;
  final BannerKind kind;

  @override
  Widget build(BuildContext context) {
    final (Color c, IconData i) = switch (kind) {
      BannerKind.info => (const Color(0xFF1976D2), Icons.info_outline),
      BannerKind.success => (const Color(0xFF2E7D32), Icons.check_circle_outline),
      BannerKind.warning => (const Color(0xFFE65100), Icons.warning_amber_outlined),
      BannerKind.error => (const Color(0xFFC62828), Icons.error_outline),
    };
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.1), border: Border.all(color: c.withValues(alpha: 0.4)), borderRadius: BorderRadius.circular(10)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(i, size: 18, color: c),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: TextStyle(color: c, fontSize: 13))),
      ]),
    );
  }
}
