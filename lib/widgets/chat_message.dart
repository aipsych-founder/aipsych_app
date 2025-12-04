// lib/widgets/chat_message.dart
import 'dart:ui';
import 'package:flutter/material.dart';
import '../styles.dart';
import '../screens/chat_screen.dart';

class ChatMessageCard extends StatelessWidget {
  final MessageModel message;
  const ChatMessageCard({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final isAI = message.fromAI;
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(16),
      topRight: const Radius.circular(16),
      bottomLeft: Radius.circular(isAI ? 6 : 16),
      bottomRight: Radius.circular(isAI ? 16 : 6),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: isAI ? MainAxisAlignment.start : MainAxisAlignment.end,
        children: [
          ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8.0, sigmaY: 8.0),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 720),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(isAI ? 0.06 : 0.045),
                  borderRadius: radius,
                  border: Border.all(color: Colors.white.withOpacity(0.025)),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.14), blurRadius: 12, offset: const Offset(0, 6)),
                  ],
                ),
                child: Text(message.text, style: messageText),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
