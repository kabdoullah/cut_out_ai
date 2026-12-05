import 'package:material_ui/material_ui.dart';

/// What a toast confirms or warns about. Each kind has its own mark, so the
/// meaning never rests on color alone.
enum ToastKind { success, warning, error }

/// The bottom confirmation of the design system: a dark ink bar with a round
/// mark, one short sentence and at most one action. Disappears on its own.
class AppToast {
  AppToast._();

  static const _ink = Color(0xFF17131F);

  static void show(
    BuildContext context, {
    required String message,
    ToastKind kind = ToastKind.success,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    final (dot, mark) = switch (kind) {
      ToastKind.success => (const Color(0xFF4ADE80), Icons.check_rounded),
      ToastKind.warning => (
        const Color(0xFFFBBF24),
        Icons.priority_high_rounded,
      ),
      ToastKind.error => (const Color(0xFFF87171), Icons.priority_high_rounded),
    };

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: _ink,
          duration: const Duration(milliseconds: 3500),
          padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
          content: Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                child: Icon(mark, size: 16, color: _ink),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(message)),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () {
                    messenger.hideCurrentSnackBar();
                    onAction();
                  },
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Text(actionLabel),
                ),
              ],
            ],
          ),
        ),
      );
  }
}
