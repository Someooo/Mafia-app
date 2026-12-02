import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';

class PrivacyPolicySheet extends StatelessWidget {
  const PrivacyPolicySheet({super.key});

  static const String appVersion = '2.0.0+2';
  static const String supportEmail = 'samialmuhurse@gmail.com';

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.obsidianCanvas,
      barrierColor: AppColors.backdropScrim,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      ),
      builder: (_) => const PrivacyPolicySheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double maxHeight = MediaQuery.sizeOf(context).height * 0.88;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.obsidianCanvas,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.xl),
            ),
            border: Border(
              top: BorderSide(
                color: AppColors.borderRaised,
                width: AppElevation.borderWidth,
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.margin,
                  AppSpacing.md,
                  AppSpacing.margin,
                  AppSpacing.sm,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.borderRaised,
                          borderRadius: AppRadius.fullAll,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.crimsonOverlay,
                            borderRadius: AppRadius.mdAll,
                            border: Border.all(
                              color: AppColors.syndicateCrimson,
                              width: AppElevation.borderWidth,
                            ),
                          ),
                          child: const Icon(
                            Icons.privacy_tip_outlined,
                            color: AppColors.syndicateCrimson,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'سياسة الخصوصية وشروط الاستخدام',
                                style: AppTypography.headlineSmall,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Wrap(
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.xs,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'مافيا — لعبة الذكاء والشك',
                                    style: AppTypography.bodySmall,
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.crimsonOverlay,
                                      borderRadius: AppRadius.fullAll,
                                      border: Border.all(
                                        color: AppColors.syndicateCrimson,
                                        width: AppElevation.borderWidth,
                                      ),
                                    ),
                                    child: Text(
                                      'v$appVersion',
                                      textDirection: TextDirection.ltr,
                                      style: AppTypography.labelSmall.copyWith(
                                        color: AppColors.pureWhite,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppColors.mutedSlateSilver,
                          ),
                          tooltip: 'إغلاق',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(
                height: 1,
                color: AppColors.rosterDivider,
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.margin,
                    AppSpacing.md,
                    AppSpacing.margin,
                    AppSpacing.md,
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _PolicySectionCard(
                        icon: Icons.badge_outlined,
                        title: 'البيانات التي نجمعها',
                        bullets: [
                          'معرّف مصادقة مجهول (Anonymous Firebase UID) يُنشأ تلقائياً دون الحاجة لبريد إلكتروني أو رقم هاتف.',
                          'الاسم الظاهر الذي تختاره بنفسك (2 إلى 20 حرفاً) ورمز اللاعب المكون من 6 أحرف (#playerTag).',
                          'قائمة الأصدقاء وطلبات الصداقة وقائمة المحظورين والبلاغات، بالإضافة إلى بيانات غرف اللعب الجماعي المؤقتة ودعواتها.',
                        ],
                      ),
                      SizedBox(height: AppSpacing.sm),
                      _PolicySectionCard(
                        icon: Icons.camera_alt_outlined,
                        title: 'إذن الكاميرا (مسح رمز QR)',
                        bullets: [
                          'تُستخدم الكاميرا حصرياً لمسح رمز QR المكون من 6 أرقام للانضمام السريع إلى غرف اللعب الجماعي.',
                          'لا يقوم التطبيق بالتقاط أو تخزين أو رفع أي صور أو مقاطع فيديو على الإطلاق.',
                        ],
                      ),
                      SizedBox(height: AppSpacing.sm),
                      _PolicySectionCard(
                        icon: Icons.mic_none_outlined,
                        title: 'إذن الميكروفون (صوت الليدر المحلي)',
                        bullets: [
                          'يُستخدم الميكروفون حصرياً لتسجيل صوت الليدر الاختياري في الليلة الأولى لجلسات اللعب المحلية.',
                          'يُحفظ التسجيل محلياً على جهازك فقط ولا يتم رفعه أو مشاركته مع أي خادم أو طرف ثالث.',
                        ],
                      ),
                      SizedBox(height: AppSpacing.sm),
                      _PolicySectionCard(
                        icon: Icons.shield_outlined,
                        title: 'الخدمات الخارجية وعدم التتبع',
                        bullets: [
                          'يعتمد التطبيق على Google Firebase (Authentication وCloud Firestore) حصرياً لتشغيل اللعب الجماعي وحفظ الأصدقاء.',
                          'لا يحتوي التطبيق على أي إعلانات أو أدوات تتبع إعلانية، ولا نبيع أو نشارك بياناتك مع أي جهات تسويقية.',
                        ],
                      ),
                      SizedBox(height: AppSpacing.sm),
                      _PolicySectionCard(
                        icon: Icons.gavel_outlined,
                        title: 'سلامة المجتمع وشروط الاستخدام',
                        bullets: [
                          'يلتزم اللاعبون باختيار أسماء لائقة واحترام جميع المشاركين في غرف اللعب.',
                          'يمكنك حظر أي مستخدم أو الإبلاغ عنه فوراً من قائمة الأصدقاء أو البحث أو دعوات الغرف.',
                        ],
                      ),
                      SizedBox(height: AppSpacing.sm),
                      _PolicySectionCard(
                        icon: Icons.delete_forever_outlined,
                        title: 'حذف الحساب والبيانات نهائياً',
                        highlightBorder: true,
                        bullets: [
                          'يمكنك حذف حسابك وجميع بياناتك فوراً ونهائياً من داخل التطبيق عبر زر «حذف حسابي وبياناتي نهائياً» في نافذة تعديل الاسم.',
                          'كما يمكنك طلب الحذف اليدوي أو التواصل معنا لأي استفسار عبر البريد: $supportEmail',
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(
                height: 1,
                color: AppColors.rosterDivider,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.margin,
                  AppSpacing.sm,
                  AppSpacing.margin,
                  AppSpacing.md,
                ),
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.syndicateCrimson,
                      foregroundColor: AppColors.pureWhite,
                    ),
                    child: const Text('فهمت، إغلاق'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PolicySectionCard extends StatelessWidget {
  const _PolicySectionCard({
    required this.icon,
    required this.title,
    required this.bullets,
    this.highlightBorder = false,
  });

  final IconData icon;
  final String title;
  final List<String> bullets;
  final bool highlightBorder;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: highlightBorder
              ? AppColors.charcoalCardTier2
              : AppColors.charcoalCardTier1,
          borderRadius: AppRadius.lgAll,
          border: Border.all(
            color: highlightBorder
                ? AppColors.syndicateCrimson
                : AppColors.borderResting,
            width: AppElevation.borderWidth,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: AppColors.syndicateCrimson,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    title,
                    style: AppTypography.labelLarge.copyWith(
                      color: AppColors.pureWhite,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            for (int index = 0; index < bullets.length; index++) ...[
              if (index > 0) const SizedBox(height: AppSpacing.xs),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: const BoxDecoration(
                        color: AppColors.syndicateCrimson,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      bullets[index],
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.onSurface,
                        height: 1.65,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
