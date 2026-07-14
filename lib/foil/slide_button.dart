import 'package:flutter/material.dart';

/// Shared button styling for the shell screens. Distinct from the native
/// game's wooden buttons — a warm sunset pill with a press-scale reaction.
class SlidePillBtn extends StatefulWidget {
  const SlidePillBtn({
    super.key,
    required this.label,
    required this.onTap,
    this.compact = false,
    this.width,
  });

  final String label;
  final VoidCallback onTap;
  final bool compact;
  final double? width;

  @override
  State<SlidePillBtn> createState() => _SlidePillBtnState();
}

class _SlidePillBtnState extends State<SlidePillBtn> {
  double _scale = 1.0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _scale = 0.94),
      onTapCancel: () => setState(() => _scale = 1.0),
      onTapUp: (_) {
        setState(() => _scale = 1.0);
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 90),
        child: Container(
          width: widget.width,
          height: widget.compact ? 48 : 56,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: <Color>[Color(0xFFFFE066), Color(0xFFFFA630)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: const Color(0xFFB56A0F).withValues(alpha: 0.55),
                offset: const Offset(0, 5),
                blurRadius: 0,
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                offset: const Offset(0, 4),
                blurRadius: 10,
              ),
            ],
          ),
          child: Center(
            child: Text(
              widget.label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: widget.compact ? 16 : 19,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
                height: 1.0,
                shadows: const <Shadow>[
                  Shadow(
                    color: Color(0x80000000),
                    offset: Offset(0, 2),
                    blurRadius: 3,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Muted secondary action — real gradient button, not a text link, so it
/// stays legible on dark artwork (pitfalls §12).
class SlideGhostBtn extends StatefulWidget {
  const SlideGhostBtn({
    super.key,
    required this.label,
    required this.onTap,
    this.compact = false,
    this.width,
  });

  final String label;
  final VoidCallback onTap;
  final bool compact;
  final double? width;

  @override
  State<SlideGhostBtn> createState() => _SlideGhostBtnState();
}

class _SlideGhostBtnState extends State<SlideGhostBtn> {
  double _scale = 1.0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _scale = 0.94),
      onTapCancel: () => setState(() => _scale = 1.0),
      onTapUp: (_) {
        setState(() => _scale = 1.0);
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 90),
        child: Container(
          width: widget.width,
          height: widget.compact ? 46 : 52,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.75),
              width: 2,
            ),
          ),
          child: Center(
            child: Text(
              widget.label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: widget.compact ? 15 : 18,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                height: 1.0,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
