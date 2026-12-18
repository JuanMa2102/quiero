import 'package:flutter/material.dart';
import 'package:vendo/app/theme/vendo_tokens.dart';
import 'package:vendo/shared/widgets/quiero_logo.dart';

const quieroSectionBackground = Color(0xFFEDF4FC);

AppBar quieroSectionHeader(
  BuildContext context, {
  String? title,
  String? storeLabel,
  List<Widget>? actions,
}) {
  final theme = Theme.of(context);
  final scale = MediaQuery.textScalerOf(context);
  return AppBar(
    backgroundColor: quieroSectionBackground,
    shape: const Border(),
    title: const ColorFiltered(
      colorFilter:
          ColorFilter.mode(quieroSectionBackground, BlendMode.multiply),
      child: QuieroLogo(width: 122),
    ),
    actions: actions,
    bottom: title == null
        ? null
        : PreferredSize(
            preferredSize:
                Size.fromHeight(scale.scale(storeLabel == null ? 41 : 62)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        )),
                    if (storeLabel != null)
                      Text(storeLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: VendoColors.textSecondary)),
                  ],
                ),
              ),
            ),
          ),
  );
}
