import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../core/bloc/catalog_refresh_cubit.dart';
import '../../../core/errors/app_error_localization.dart';
import '../../../core/localization/app_localizations_x.dart';
import '../../../core/services/dependencies.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../../core/widgets/prana_app_bar.dart';
import '../../../core/widgets/responsive_content.dart';
import '../bloc/prakriti_quiz_cubit.dart';
import 'prakriti_result_view.dart';

/// The Prakriti (body type) quiz, for signed-in students. A student who already
/// has a result sees it first, with a Retake button. A visitor who is not
/// signed in sees a short message and a Log in button.
class PrakritiQuizScreen extends StatelessWidget {
  const PrakritiQuizScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (context.watch<AuthBloc>().state is AuthGuest) {
      return const _LoginRequired();
    }
    final deps = context.read<AppDependencies>();
    return BlocProvider(
      create: (_) => PrakritiQuizCubit(deps.prakritiRepository)..load(),
      child: const _QuizBody(),
    );
  }
}

class _LoginRequired extends StatelessWidget {
  const _LoginRequired();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: PranaAppBar(
        title: l10n.doshaQuiz,
        showBack: true,
        onBack: () => context.goNamed(RouteNames.account),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.prakritiLoginRequired,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: () =>
                    context.read<AuthBloc>().add(const AuthLoginRequested()),
                child: Text(l10n.signIn),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuizBody extends StatefulWidget {
  const _QuizBody();

  @override
  State<_QuizBody> createState() => _QuizBodyState();
}

class _QuizBodyState extends State<_QuizBody> {
  /// The quiz has no "previous question". While answering, back asks first and
  /// then throws the answers away and shows the start page; from the start page
  /// (or the result) it leaves the quiz for My account.
  Future<void> _onBack() async {
    final cubit = context.read<PrakritiQuizCubit>();
    if (!cubit.hasProgress) {
      context.goNamed(RouteNames.account);
      return;
    }
    final l10n = context.l10n;
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.prakritiLeaveTitle),
        content: Text(l10n.prakritiLeaveBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.prakritiLeaveStay),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.prakritiLeaveConfirm),
          ),
        ],
      ),
    );
    if (leave == true && mounted) cubit.backToStart();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // A new result changes the body type and daily tip on Home: reload Home.
    return BlocListener<PrakritiQuizCubit, PrakritiQuizState>(
      listenWhen: (previous, current) =>
          previous.phase != PrakritiPhase.result &&
          current.phase == PrakritiPhase.result,
      listener: (context, _) => context.read<CatalogRefreshCubit>().refresh(),
      child: BlocBuilder<PrakritiQuizCubit, PrakritiQuizState>(
        builder: (context, state) {
          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _onBack();
            },
            child: Scaffold(
              appBar: PranaAppBar(
                title: l10n.doshaQuiz,
                showBack: true,
                onBack: _onBack,
              ),
              body: _content(context, state),
              bottomNavigationBar: _footer(context, state),
            ),
          );
        },
      ),
    );
  }

  Widget _content(BuildContext context, PrakritiQuizState state) {
    final l10n = context.l10n;
    switch (state.phase) {
      case PrakritiPhase.loading:
        return const Center(child: CircularProgressIndicator());
      case PrakritiPhase.failed:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  state.error?.userMessage(context) ?? l10n.errorGeneric,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  onPressed: () => context.read<PrakritiQuizCubit>().load(),
                  child: Text(l10n.retry),
                ),
              ],
            ),
          ),
        );
      case PrakritiPhase.welcome:
        return _scroll(_welcome(context, state));
      case PrakritiPhase.question:
        return Column(
          children: [
            LinearProgressIndicator(
              value: state.total == 0 ? 0 : state.index / state.total,
              minHeight: 4,
            ),
            Expanded(child: _scroll(_question(context, state))),
          ],
        );
      case PrakritiPhase.closing:
        return _scroll(_closing(context, state));
      case PrakritiPhase.result:
        return SingleChildScrollView(
          child: ResponsiveContent(
            child: PrakritiResultView(
              result: state.result!,
              onRetake: () => context.read<PrakritiQuizCubit>().retake(),
            ),
          ),
        );
    }
  }

  Widget _scroll(Widget child) => SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: ResponsiveContent(child: child),
      );

  Widget _welcome(BuildContext context, PrakritiQuizState state) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final quiz = state.quiz!;
    final tips = _tipsOf(quiz.introText);
    final minutes = (state.total * 9 / 60).ceil().clamp(1, 99);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.versionChanged) ...[
          Text(
            l10n.prakritiVersionChanged,
            style: TextStyle(color: theme.colorScheme.error),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        _QuizHero(
          icon: Icons.spa,
          label: l10n.prakritiHeroLabel,
          title: l10n.prakritiHeroTitle,
          line: l10n.prakritiHeroLine,
        ),
        const SizedBox(height: AppSpacing.md),
        _QuizCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.prakritiBeforeStart,
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (tips != null)
                for (var i = 0; i < tips.length; i++)
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: i == tips.length - 1 ? 0 : AppSpacing.sm,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          const [
                            Icons.calendar_month_outlined,
                            Icons.history,
                            Icons.check_circle_outline,
                            Icons.favorite_border,
                          ][i % 4],
                          size: 20,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            tips[i],
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(height: 1.45),
                          ),
                        ),
                      ],
                    ),
                  )
              else
                Text(
                  quiz.introText,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            _Fact(value: '${quiz.partCount}', label: l10n.prakritiFactParts),
            const SizedBox(width: AppSpacing.sm),
            _Fact(
              value: '${state.total}',
              label: l10n.prakritiFactQuestions,
            ),
            const SizedBox(width: AppSpacing.sm),
            _Fact(value: '~$minutes', label: l10n.prakritiFactMinutes),
          ],
        ),
      ],
    );
  }

  /// The admin's intro text as 2 to 4 short tips (one per sentence), or null
  /// when it does not split cleanly (then it is shown as one paragraph).
  List<String>? _tipsOf(String text) {
    final parts = text
        .trim()
        .split(RegExp(r'(?<=[.!?])\s+'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length < 2 || parts.length > 5) return null;
    if (parts.any((p) => p.length > 200)) return null;
    // Tip 1 is usually "This quiz reveals ..." (shown in the top card already).
    return parts.length > 3 ? parts.sublist(1) : parts;
  }

  Widget _question(BuildContext context, PrakritiQuizState state) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final quiz = state.quiz!;
    final q = state.question;
    if (q == null) return const SizedBox.shrink();
    final chosen = state.chosen;
    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.prakritiPartOf(q.partNo, quiz.partCount),
              style: theme.textTheme.labelMedium?.copyWith(color: muted),
            ),
            Text(
              l10n.prakritiQuestionOf(state.index + 1, state.total),
              style: theme.textTheme.labelMedium?.copyWith(color: muted),
            ),
          ],
        ),
        if (q.firstInPart) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: theme.brightness == Brightness.dark
                  ? AppColors.darkSurface2
                  : AppColors.card2,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: theme.colorScheme.primary,
                  ),
                  child: Icon(
                    Icons.spa,
                    size: 16,
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        q.partTitle,
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      if (q.partIntro.trim().isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xxs),
                        Text(q.partIntro, style: theme.textTheme.bodySmall),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        _QuizCard(
          child: Text(
            q.text,
            style: theme.textTheme.titleLarge?.copyWith(height: 1.35),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final option in q.options) ...[
          _OptionTile(
            label: option.text,
            selected: chosen == option.id,
            onTap: () => context.read<PrakritiQuizCubit>().select(option.id),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (quiz.notSureTip.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, size: 18, color: muted),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  quiz.notSureTip,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: muted, height: 1.45),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _closing(BuildContext context, PrakritiQuizState state) {
    final theme = Theme.of(context);
    final quiz = state.quiz!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _QuizHero(
          icon: Icons.check,
          label: context.l10n.prakritiClosingTitle.toUpperCase(),
          title: quiz.finalScreenText,
        ),
        const SizedBox(height: AppSpacing.md),
        _QuizCard(
          child: Text(
            quiz.disclaimerText,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
          ),
        ),
        if (state.submitError != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            state.submitError!.userMessage(context),
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.colorScheme.error),
          ),
        ],
      ],
    );
  }

  Widget _busy() => const SizedBox.square(
        dimension: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );

  /// Questions move on as soon as an answer is tapped, so only the other
  /// screens have a button.
  Widget? _footer(BuildContext context, PrakritiQuizState state) {
    final l10n = context.l10n;
    final cubit = context.read<PrakritiQuizCubit>();
    final Widget? button;
    switch (state.phase) {
      case PrakritiPhase.welcome:
        button = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton(
              onPressed: state.total == 0 ? null : cubit.start,
              child: Text(l10n.prakritiStart),
            ),
          ],
        );
      case PrakritiPhase.closing:
        button = FilledButton(
          onPressed: state.submitting ? null : cubit.continueFromClosing,
          child: state.submitting ? _busy() : Text(l10n.prakritiSeeResult),
        );
      case PrakritiPhase.loading:
      case PrakritiPhase.failed:
      case PrakritiPhase.question:
      case PrakritiPhase.result:
        button = null;
    }
    if (button == null) return null;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.md),
        child: button,
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return Material(
      color: selected
          ? (dark ? AppColors.darkSurface2 : AppColors.card2)
          : (dark ? AppColors.darkSurface : AppColors.card),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(
          color: selected
              ? scheme.primary
              : (dark ? AppColors.darkSurface2 : AppColors.line),
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? scheme.primary : Colors.transparent,
                  border: Border.all(
                    color: selected ? scheme.primary : AppColors.sage,
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? Icon(Icons.check, size: 14, color: scheme.onPrimary)
                    : null,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    height: 1.4,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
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

/// Green top card used on the start and closing pages.
class _QuizHero extends StatelessWidget {
  const _QuizHero({
    required this.icon,
    required this.label,
    required this.title,
    this.line = '',
  });

  final IconData icon;
  final String label;
  final String title;
  final String line;

  @override
  Widget build(BuildContext context) {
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
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.whiteOverlay,
            ),
            child: Icon(icon, color: AppColors.white),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            label.toUpperCase(),
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium?.copyWith(
              color: AppColors.sage,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(
              color: AppColors.white,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
          if (line.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              line,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.line,
                height: 1.45,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuizCard extends StatelessWidget {
  const _QuizCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: dark ? AppColors.darkSurface : AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: dark ? AppColors.darkSurface2 : AppColors.line,
        ),
      ),
      child: child,
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: dark ? AppColors.darkSurface2 : AppColors.card2,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(label, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
