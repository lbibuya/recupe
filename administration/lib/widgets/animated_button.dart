import 'package:flutter/material.dart';

class AnimatedButton extends StatefulWidget {
  const AnimatedButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.successText = 'Réussi !',
    this.errorText = 'Réessayer',
  });
  final String text;
  final String successText;
  final String errorText;
  final Future<bool> Function() onPressed;

  @override
  State<AnimatedButton> createState() => _AnimatedButtonState();
}

class _AnimatedButtonState extends State<AnimatedButton>
    with TickerProviderStateMixin {
  String state = 'idle';
  late final AnimationController shake;

  @override
  void initState() {
    super.initState();
    shake = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    shake.dispose();
    super.dispose();
  }

  Future<void> press() async {
    if (state != 'idle') return;
    setState(() => state = 'loading');
    bool ok = false;
    try {
      ok = await widget.onPressed();
    } catch (_) {}
    if (!mounted) return;
    setState(() => state = ok ? 'success' : 'error');
    if (!ok) shake.forward(from: 0);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => state = 'idle');
  }

  @override
  Widget build(BuildContext context) {
    final success = state == 'success';
    final error = state == 'error';
    final loading = state == 'loading';
    final color = success
        ? const Color(0xFF00C853)
        : error
            ? const Color(0xFFFF3B30)
            : const Color(0xFFFF6B00);
    final label = loading
        ? 'Chargement...'
        : success
            ? widget.successText
            : error
                ? widget.errorText
                : widget.text;
    return AnimatedBuilder(
      animation: shake,
      builder: (_, child) => Transform.translate(
        offset: Offset(
          error
              ? (shake.value * 8 * (((shake.value * 6).floor() % 2) * 2 - 1))
              : 0,
          0,
        ),
        child: child,
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        height: 54,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: .25),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: loading ? null : press,
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Row(
                  key: ValueKey(state),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (loading)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                    if (success)
                      const Icon(Icons.check_circle, color: Colors.white),
                    if (loading || success) const SizedBox(width: 9),
                    Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
