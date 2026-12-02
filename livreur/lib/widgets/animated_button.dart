import 'dart:math' as math;
import 'package:flutter/material.dart';

enum AnimatedButtonState { idle, loading, success, error }

class AnimatedButton extends StatefulWidget {
  const AnimatedButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.loadingText = 'Chargement...',
    this.successText = 'Reussi !',
    this.errorText = 'Reessayer',
    this.backgroundColor = const Color(0xFFFF6B00),
    this.icon,
  });

  final String text;
  final Future<bool> Function() onPressed;
  final String loadingText;
  final String successText;
  final String errorText;
  final Color backgroundColor;
  final IconData? icon;

  @override
  State<AnimatedButton> createState() => _AnimatedButtonState();
}

class _AnimatedButtonState extends State<AnimatedButton>
    with TickerProviderStateMixin {
  AnimatedButtonState state = AnimatedButtonState.idle;
  late final AnimationController shakeController;

  @override
  void initState() {
    super.initState();
    shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    shakeController.dispose();
    super.dispose();
  }

  Future<void> press() async {
    if (state != AnimatedButtonState.idle) return;
    setState(() => state = AnimatedButtonState.loading);
    final ok = await widget.onPressed();
    if (!mounted) return;
    setState(() =>
        state = ok ? AnimatedButtonState.success : AnimatedButtonState.error);
    if (!ok) {
      shakeController.forward(from: 0);
      await Future<void>.delayed(const Duration(seconds: 2));
    } else {
      await Future<void>.delayed(const Duration(seconds: 2));
    }
    if (mounted) setState(() => state = AnimatedButtonState.idle);
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = state == AnimatedButtonState.loading;
    final isSuccess = state == AnimatedButtonState.success;
    final isError = state == AnimatedButtonState.error;
    final color = isSuccess
        ? const Color(0xFF00C853)
        : isError
            ? const Color(0xFFFF3B30)
            : widget.backgroundColor;
    final label = isLoading
        ? widget.loadingText
        : isSuccess
            ? widget.successText
            : isError
                ? widget.errorText
                : widget.text;
    final IconData? currentIcon = isSuccess
        ? Icons.check_circle
        : isError
            ? Icons.error_outline
            : isLoading
                ? null
                : widget.icon;

    return AnimatedBuilder(
      animation: shakeController,
      builder: (context, child) {
        final offset = isError
            ? math.sin(shakeController.value * math.pi * 6) *
                8 *
                (1 - shakeController.value)
            : 0.0;
        return Transform.translate(
          offset: Offset(offset, 0),
          child: child,
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        constraints: const BoxConstraints(minHeight: 54),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.24),
              blurRadius: isLoading ? 8 : 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: isLoading ? null : press,
            splashColor: Colors.white24,
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, animation) =>
                    ScaleTransition(scale: animation, child: child),
                child: Row(
                  key: ValueKey(state),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isLoading)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                    if (currentIcon != null)
                      Icon(currentIcon, color: Colors.white),
                    if (isLoading || currentIcon != null)
                      const SizedBox(width: 9),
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
