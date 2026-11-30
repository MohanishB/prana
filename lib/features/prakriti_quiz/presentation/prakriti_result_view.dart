import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../core/localization/app_localizations_x.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/prakriti_models.dart';

/// The Prakriti result: a green card with the body type, the three dosha bars,
/// the text sections as cards (strengths and watch-outs as tags), the doshas
/// explanation, the doctors' contact lines and a way to book a consultation.
class PrakritiResultView extends StatelessWidget {
  const PrakritiResultView({
    required this.result,
    required this.onRetake,
    super.key,
  });

  final PrakritiResult result;
  final VoidCallback onRetake;

  String? _date(BuildContext context) {
    final parsed = DateTime.tryParse(result.takenAt.replaceFirst(' ', 'T'));
    if (parsed == null) return null;
    return MaterialLocalizations.of(context).formatMediumDate(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final taken = _date(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _HeroCard(result: result, taken: taken),
        const SizedBox(height: AppSpacing.md),
        _CardBox(
          child: Column(
            children: [
              _Bar(
                label: l10n.prakritiVata,
                percent: result.vata,
                color: AppColors.gold,
                highlight: _isMain('VATA'),
              ),
              _Bar(
                label: l10n.prakritiPitta,
                percent: result.pitta,
                color: AppColors.terra,
                highlight: _isMain('PITTA'),
              ),
              _Bar(
                label: l10n.prakritiKapha,
                percent: result.kapha,
                color: dark ? AppColors.sage : AppColors.forest2,
                highlight: _isMain('KAPHA'),
                last: true,
              ),
            ],
          ),
        ),
        if (result.elements.trim().isNotEmpty ||
            result.summary.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          _CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (result.elements.trim().isNotEmpty)
                  Text(
                    _cap(result.elements),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.45,
                    ),
                  ),
                if (result.elements.trim().isNotEmpty &&
                    result.summary.trim().isNotEmpty)
                  const SizedBox(height: AppSpacing.xs),
                if (result.summary.trim().isNotEmpty)
                  Text(
                    _cap(result.summary),
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                  ),
              ],
            ),
          ),
        ],
        _Section(
          icon: Icons.check_circle_outline,
          heading: l10n.prakritiStrengths,
          body: result.strengths,
          tags: true,
          tagColor: AppColors.success,
        ),
        _Section(
          icon: Icons.warning_amber_rounded,
          heading: l10n.prakritiWatchOuts,
          body: result.watchOuts,
          tags: true,
          tagColor: AppColors.amber,
        ),
        _Section(
          icon: Icons.restaurant_outlined,
          heading: l10n.prakritiFood,
          body: result.food,
        ),
        _Section(
          icon: Icons.wb_twilight,
          heading: l10n.prakritiRoutine,
          body: result.routine,
        ),
        _Section(
          icon: Icons.self_improvement,
          heading: l10n.prakritiMovementMind,
          body: result.movementMind,
        ),
        _Section(
          icon: Icons.auto_awesome,
          heading: l10n.prakritiPranaPlan,
          body: result.pranaPlan,
          highlight: true,
        ),
        if (result.doshasText.trim().isNotEmpty ||
            result.footerText.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: _CardBox(
              padding: EdgeInsets.zero,
              child: Theme(
                // No divider lines inside the expandable card.
                data: theme.copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  childrenPadding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    0,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  title: Text(
                    l10n.prakritiWhatAreDoshas,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  children: [
                    if (result.doshasText.trim().isNotEmpty)
                      Text(
                        _cap(result.doshasText),
                        style:
                            theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                      ),
                    if (result.footerText.trim().isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        result.footerText,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        _CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                result.adviceHeading,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                result.adviceNote,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: AppSpacing.xs),
              SelectableText(result.adviceEmail),
              SelectableText(result.advicePhone),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: () => context.goNamed(RouteNames.consult),
                child: Text(l10n.bookConsultation),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton(onPressed: onRetake, child: Text(l10n.prakritiRetake)),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }

  /// The dosha(s) the result is named after, e.g. KAPHA, or VATA_PITTA.
  bool _isMain(String dosha) => result.typeCode.toUpperCase().contains(dosha);
}

/// Texts are saved as fragments ("earth and water. Qualities…"): start with a capital.
String _cap(String text) {
  final t = text.trim();
  if (t.isEmpty) return t;
  return t[0].toUpperCase() + t.substring(1);
}

/// Splits "a, b, c." into tags; null when it does not look like a plain list.
List<String>? _tagsOf(String text) {
  final cleaned = text.trim().replaceAll(RegExp(r'[.\s]+$'), '');
  if (cleaned.isEmpty) return null;
  final parts = cleaned
      .split(RegExp(r'[,;]'))
      .map((p) => p.trim())
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.length < 3 || parts.any((p) => p.length > 40)) return null;
  return [for (final p in parts) _cap(p)];
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.result, required this.taken});

  final PrakritiResult result;
  final String? taken;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        gradient: const LinearGradient(
          colors: [AppColors.forest2, AppColors.forest],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          Text(
            l10n.prakritiYourBodyType.toUpperCase(),
            style: theme.textTheme.labelMedium?.copyWith(
              color: AppColors.sage,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            result.displayName,
            textAlign: TextAlign.center,
            style: theme.textTheme.displaySmall?.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (result.title.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              result.title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: AppColors.white,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          if (taken != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xxs,
              ),
              decoration: BoxDecoration(
                color: AppColors.whiteOverlay,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                l10n.prakritiTakenOn(taken!),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.white,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CardBox extends StatelessWidget {
  const _CardBox({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.color,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? (dark ? AppColors.darkSurface : AppColors.card),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: dark ? AppColors.darkSurface2 : AppColors.line,
        ),
      ),
      child: child,
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.heading,
    required this.body,
    this.tags = false,
    this.tagColor,
    this.highlight = false,
  });

  final IconData icon;
  final String heading;
  final String body;
  final bool tags;
  final Color? tagColor;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    if (body.trim().isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final list = tags ? _tagsOf(body) : null;
    final accent = tagColor ?? theme.colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: _CardBox(
        color: highlight
            ? (dark ? AppColors.darkSurface2 : AppColors.card2)
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: accent),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    heading,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (list != null)
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final tag in list)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xxs + 2,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: dark ? 0.22 : 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        tag,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: dark ? AppColors.darkText : null,
                        ),
                      ),
                    ),
                ],
              )
            else
              Text(
                _cap(body),
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
              ),
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.label,
    required this.percent,
    required this.color,
    this.highlight = false,
    this.last = false,
  });

  final String label;
  final int percent;
  final Color color;
  final bool highlight;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
              Text(
                '$percent%',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (percent.clamp(0, 100)) / 100,
              minHeight: highlight ? 12 : 8,
              color: color,
              backgroundColor: color.withValues(alpha: 0.18),
            ),
          ),
        ],
      ),
    );
  }
}
