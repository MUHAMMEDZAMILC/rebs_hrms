import 'package:rebs_hrms/core/material.dart';

/// Keeps the white status bar icons readable once the dark hero scrolls away.
class StatusBarStrip extends StatefulWidget {
  const StatusBarStrip({super.key, required this.child});

  final Widget child;

  @override
  State<StatusBarStrip> createState() => _StatusBarStripState();
}

class _StatusBarStripState extends State<StatusBarStrip> {
  bool _scrolled = false;

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    final scrolled = n.metrics.pixels > 4;
    if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
    return false;
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: widget.child,
      ),
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: MediaQuery.paddingOf(context).top,
        child: IgnorePointer(
          child: AnimatedOpacity(
            key: const ValueKey('status_bar_strip'),
            opacity: _scrolled ? 1 : 0,
            duration: const Duration(milliseconds: 150),
            child: const ColoredBox(color: Color(0xFF182849)),
          ),
        ),
      ),
    ],
  );
}
