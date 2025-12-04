import 'package:flutter/material.dart';
import 'dart:math';

class VoiceOrb extends StatefulWidget {
  final bool isListening;

  const VoiceOrb({
    super.key,
    required this.isListening,
  });

  @override
  State<VoiceOrb> createState() => _VoiceOrbState();
}

class _VoiceOrbState extends State<VoiceOrb>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _pulse = Tween<double>(begin: 0.85, end: 1.15).animate(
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
    final bool active = widget.isListening;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: active ? 140 : 120,
      width: active ? 140 : 120,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (_, child) {
          return Transform.scale(
            scale: active ? _pulse.value : 1.0,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: active
                      ? [
                          Colors.greenAccent.withOpacity(0.9),
                          Colors.green.withOpacity(0.5),
                          Colors.black.withOpacity(0.2),
                        ]
                      : [
                          Colors.white.withOpacity(0.3),
                          Colors.white.withOpacity(0.1),
                        ],
                  stops: const [0.0, 0.6, 1.0],
                ),
                boxShadow: active
                    ? [
                        BoxShadow(
                          color: Colors.greenAccent.withOpacity(0.8),
                          blurRadius: 30,
                          spreadRadius: 8,
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 10,
                          spreadRadius: 2,
                        )
                      ],
              ),
              child: const Icon(
                Icons.mic,
                size: 60,
                color: Colors.white,
              ),
            ),
          );
        },
      ),
    );
  }
}
