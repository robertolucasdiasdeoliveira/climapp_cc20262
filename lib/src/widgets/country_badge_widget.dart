import 'package:flutter/material.dart';

/// Widget para exibição do código do país acompanhado do emoji da bandeira correspondente
class CountryBadgeWidget extends StatelessWidget {
  const CountryBadgeWidget({
    required this.countryCode,
    this.flagEmoji,
    super.key,
  });

  final String countryCode;
  final String? flagEmoji;

  /// Converte código ISO de 2 letras (ex: 'BR') para o emoji da bandeira (ex: '🇧🇷')
  static String getFlagEmoji(String code) {
    if (code.length != 2) return '🌍';
    final upperCode = code.toUpperCase();
    final firstChar = upperCode.codeUnitAt(0) - 0x41 + 0x1F1E6;
    final secondChar = upperCode.codeUnitAt(1) - 0x41 + 0x1F1E6;
    return String.fromCharCode(firstChar) + String.fromCharCode(secondChar);
  }

  @override
  Widget build(BuildContext context) {
    final cleanCode = countryCode.trim().isEmpty ? 'BR' : countryCode.trim().toUpperCase();
    final emoji = flagEmoji ?? getFlagEmoji(cleanCode);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            emoji,
            style: const TextStyle(fontSize: 18),
          ),
          const SizedBox(width: 8),
          Text(
            cleanCode,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}
