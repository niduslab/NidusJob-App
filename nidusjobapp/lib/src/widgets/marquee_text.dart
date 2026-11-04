import 'package:flutter/material.dart';

/// LED-banner style text: renders statically if it fits the available width,
/// otherwise loops a continuous horizontal scroll so the full string is
/// eventually readable without wasting layout space.
class MarqueeText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final Duration pauseAtStart;
  final double pixelsPerSecond;
  final double gap;

  const MarqueeText(
    this.text, {
    super.key,
    this.style,
    this.pauseAtStart = const Duration(seconds: 1),
    this.pixelsPerSecond = 30,
    this.gap = 40,
  });

  @override
  State<MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<MarqueeText>
    with SingleTickerProviderStateMixin {
  final _scrollCtrl = ScrollController();
  AnimationController? _ctrl;

  @override
  void dispose() {
    _ctrl?.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _startLoop(double distance) {
    if (_ctrl != null) return;
    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(
          milliseconds: (distance / widget.pixelsPerSecond * 1000).round()),
    )..addListener(() {
        if (_scrollCtrl.hasClients) {
          _scrollCtrl.jumpTo(_ctrl!.value * distance);
        }
      });
    Future.delayed(widget.pauseAtStart, () {
      if (mounted) _ctrl!.repeat();
    });
  }

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(widget.style);
    return LayoutBuilder(builder: (context, constraints) {
      final painter = TextPainter(
        text: TextSpan(text: widget.text, style: style),
        maxLines: 1,
        textDirection: TextDirection.ltr,
      )..layout();

      if (painter.width <= constraints.maxWidth) {
        return Text(widget.text,
            style: style, maxLines: 1, overflow: TextOverflow.ellipsis);
      }

      final distance = painter.width + widget.gap;
      WidgetsBinding.instance.addPostFrameCallback((_) => _startLoop(distance));

      return SizedBox(
        height: painter.height,
        child: ClipRect(
          child: SingleChildScrollView(
            controller: _scrollCtrl,
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            child: Row(
              children: [
                Text(widget.text, style: style, maxLines: 1),
                SizedBox(width: widget.gap),
                Text(widget.text, style: style, maxLines: 1),
                SizedBox(width: widget.gap),
              ],
            ),
          ),
        ),
      );
    });
  }
}
