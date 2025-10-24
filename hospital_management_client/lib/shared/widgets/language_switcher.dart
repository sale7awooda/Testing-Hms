import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hospital_management_client/app/theme.dart';
import 'package:hospital_management_client/core/providers/providers.dart';

class LanguageSwitcher extends ConsumerWidget {
  const LanguageSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentLocale = context.locale;
    final isArabic = currentLocale.languageCode == 'ar';

    return Container(
      // padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.grey100,
        borderRadius: AppBorderRadius.borderRadiusMD,
        border: Border.all(color: AppColors.grey200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // English Option
          _LanguageOption(
            language: 'english'.tr(),
            code: 'en',
            flag: '🇺🇸',
            isSelected: !isArabic,
            onTap: () => _changeLanguage(context, ref, 'en'),
          ),
          
          const SizedBox(width: 12),
          
          // Arabic Option
          _LanguageOption(
            language: 'arabic'.tr(),
            code: 'ar',
            flag: '🇸🇦',
            isSelected: isArabic,
            onTap: () => _changeLanguage(context, ref, 'ar'),
          ),
        ],
      ),
    );
  }

  void _changeLanguage(BuildContext context, WidgetRef ref, String languageCode) {
    if (context.locale.languageCode != languageCode) {
      final newLocale = Locale(languageCode);
      ref.read(localeProvider.notifier).setLocale(newLocale);
      context.setLocale(newLocale);
    }
  }
}

class _LanguageOption extends StatelessWidget {
  final String language;
  final String code;
  final String flag;
  final bool isSelected;
  final VoidCallback onTap;

  const _LanguageOption({
    required this.language,
    required this.code,
    required this.flag,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppBorderRadius.borderRadiusSM,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: AppBorderRadius.borderRadiusSM,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              flag,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(width: 6),
            Text(
              language,
              style: AppTextStyles.bodySmall.copyWith(
                color: isSelected ? AppColors.white : AppColors.grey600,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}