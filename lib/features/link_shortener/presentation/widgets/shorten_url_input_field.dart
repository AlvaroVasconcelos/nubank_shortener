import 'package:flutter/material.dart';

import '../../../../l10n/l10n.dart';

class ShortenUrlInputField extends StatelessWidget {
  const ShortenUrlInputField({
    required this.controller,
    required this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              key: const Key('urlInputField'),
              controller: controller,
              decoration: InputDecoration(
                hintText: context.l10n.shortenUrlHintText,
                border: InputBorder.none,
              ),
              onSubmitted: (_) => onSubmitted(),
            ),
          ),
          IconButton(
            key: const Key('shortenButton'),
            icon: const Icon(Icons.play_arrow, color: Colors.black),
            onPressed: onSubmitted,
          ),
        ],
      ),
    );
  }
}
