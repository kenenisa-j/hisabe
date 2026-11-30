import 'package:flutter/material.dart';

class FittedCurrencyText extends StatelessWidget {
  final String amount;
  final TextStyle style;
  final int maxLines;

  const FittedCurrencyText({
    super.key,
    required this.amount,
    required this.style,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        amount,
        maxLines: maxLines,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: style,
      ),
    );
  }
}
