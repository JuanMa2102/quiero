import 'package:flutter/material.dart';

class QuieroLogo extends StatelessWidget {
  const QuieroLogo({super.key, this.width = 240});

  final double width;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/brand/quiero-logo.png',
        width: width,
        fit: BoxFit.contain,
        semanticLabel: 'Quiero',
        filterQuality: FilterQuality.medium,
      );
}
