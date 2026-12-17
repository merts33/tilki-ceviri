import 'package:flutter/material.dart';

class TilkiMaskot extends StatefulWidget {
  final bool ceviriyorMu;
  final VoidCallback? onTap;
  final double size;

  const TilkiMaskot({
    super.key,
    this.ceviriyorMu = false,
    this.onTap,
    this.size = 56,
  });

  @override
  State<TilkiMaskot> createState() => _TilkiMaskotState();
}

class _TilkiMaskotState extends State<TilkiMaskot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _pulse = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    if (widget.ceviriyorMu) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant TilkiMaskot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ceviriyorMu && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.ceviriyorMu && _controller.isAnimating) {
      _controller.stop();
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ScaleTransition(
      scale: _pulse,
      child: Tooltip(
        message: widget.ceviriyorMu
            ? 'Tilki yeni satırları çeviriyor...'
            : 'Tilki Çeviri Hazır',
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(
                color: widget.ceviriyorMu
                    ? colorScheme.primary
                    : colorScheme.primary.withValues(alpha: 0.65),
                width: widget.ceviriyorMu ? 3 : 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: colorScheme.primary.withValues(
                    alpha: widget.ceviriyorMu ? 0.35 : 0.18,
                  ),
                  blurRadius: widget.ceviriyorMu ? 14 : 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/images/tilki.jpg',
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
