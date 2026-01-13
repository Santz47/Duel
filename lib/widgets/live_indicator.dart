import 'package:flutter/material.dart';

class LiveIndicator extends StatefulWidget {
  final bool isConnected;

  const LiveIndicator({
    super.key,
    this.isConnected = true,
  });

  @override
  State<LiveIndicator> createState() => _LiveIndicatorState();
}

class _LiveIndicatorState extends State<LiveIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: widget.isConnected
                ? Colors.red.withOpacity(_animation.value * 0.3)
                : Colors.grey.withOpacity(0.3),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: widget.isConnected
                  ? Colors.red.withOpacity(_animation.value)
                  : Colors.grey,
              width: 2,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.isConnected ? Colors.red : Colors.grey,
                  boxShadow: widget.isConnected
                      ? [
                          BoxShadow(
                            color: Colors.red.withOpacity(_animation.value),
                            blurRadius: 8,
                            spreadRadius: 2,
                          ),
                        ]
                      : null,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                widget.isConnected ? 'LIVE' : 'OFFLINE',
                style: TextStyle(
                  color: widget.isConnected ? Colors.red : Colors.grey,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
