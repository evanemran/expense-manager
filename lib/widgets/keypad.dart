import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class NumericKeypad extends StatelessWidget {
  const NumericKeypad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.showDecimal = true,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final bool showDecimal;

  @override
  Widget build(BuildContext context) {
    const keys = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['.', '0', '⌫'],
    ];
    return Column(
      children: [
        for (final row in keys)
          Expanded(
            child: Row(
              children: [
                for (final key in row)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: _Key(
                        label: key,
                        enabled: key != '.' || showDecimal,
                        onTap: () {
                          if (key == '⌫') {
                            onBackspace();
                          } else if (key == '.' && !showDecimal) {
                            return;
                          } else {
                            onDigit(key);
                          }
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({
    required this.label,
    required this.onTap,
    this.enabled = true,
  });

  final String label;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: enabled ? AppColors.card : AppColors.creamDeep,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(14),
        child: Center(
          child: label == '⌫'
              ? Icon(
                  Icons.backspace_outlined,
                  size: 22,
                  color: enabled ? AppColors.ink : AppColors.muted,
                )
              : Text(
                  label,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: enabled ? AppColors.ink : AppColors.muted,
                  ),
                ),
        ),
      ),
    );
  }
}

class AmountHero extends StatelessWidget {
  const AmountHero({
    super.key,
    required this.symbol,
    required this.amountText,
    this.onTap,
  });

  final String symbol;
  final String amountText;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final display = amountText.isEmpty ? '0' : amountText;
    final child = FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              symbol,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            display,
            style: const TextStyle(
              fontSize: 56,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
              height: 1.05,
              letterSpacing: -1.2,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return child;
    return GestureDetector(onTap: onTap, child: child);
  }
}
