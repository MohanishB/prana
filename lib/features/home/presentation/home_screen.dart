import '../../../core/theme/card_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/route_names.dart';
import '../../../core/errors/app_error_localization.dart';
import '../../../core/localization/app_localizations_x.dart';
import '../../../core/services/dependencies.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_error_view.dart';
import '../../../core/widgets/prana_app_bar.dart';
import '../../../core/widgets/prana_picture.dart';
import '../../../core/widgets/responsive_content.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../workshops/data/workshop_models.dart';
import '../bloc/home_cubit.dart';
import '../data/home_models.dart';

/// Home: four panels, top to bottom.
///  1. Health tip of the day + mantra (log in / take the quiz when there is none)
///  2. Ask Dimple (opens Remedies with the search box focused)
///  3. My workshops (what the student has joined; else the 3 Day Gut Reset card)
///  4. This may interest you (horizontal carousel, no prices)
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: const PranaAppBar(),
      body: BlocBuilder<HomeCubit, HomeState>(
        builder: (context, state) {
          final home = state.home;
          final Widget content;
          if (home != null) {
            content = _HomePanels(home: home);
          } else if (state.loading) {
            content = const Padding(
              padding: EdgeInsets.all(AppSpacing.xxxl),
              child: Center(child: CircularProgressIndicator()),
            );
          } else {
            content = AppErrorView(
              message: state.error?.userMessage(context) ?? l10n.errorGeneric,
              retryLabel: l10n.retry,
              onRetry: context.read<HomeCubit>().load,
            );
          }

          return RefreshIndicator(
            onRefresh: context.read<HomeCubit>().load,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ResponsiveContent(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Greeting(),
                    const SizedBox(height: AppSpacing.md),
                    content,
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

/// "Good morning, Name", the body type chip and today's date.
class _Greeting extends StatelessWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final session = context.read<AppDependencies>().sessionManager.current;
    final name = session?.firstName.trim() ?? '';
    final hour = DateTime.now().hour;
    final String greeting;
    if (session == null) {
      greeting = l10n.homeWelcomeGuest;
    } else {
      final shown = name.isEmpty ? l10n.friendFallback : name;
      greeting = hour < 12
          ? l10n.greetingMorning(shown)
          : hour < 17
              ? l10n.greetingAfternoon(shown)
              : l10n.greetingEvening(shown);
    }
    final bodyType =
        context.select<HomeCubit, HomeBodyType?>((c) => c.state.home?.bodyType);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(greeting, style: theme.textTheme.headlineSmall),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (bodyType != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: _isDark(context) ? AppColors.ochre : AppColors.forest,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.spa,
                      size: 16,
                      color: _isDark(context)
                          ? AppColors.greenDeepest
                          : AppColors.ochre,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      bodyType.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: _isDark(context)
                            ? AppColors.greenDeepest
                            : AppColors.white,
                      ),
                    ),
                  ],
                ),
              ),
            Text(
              DateFormat('EEEE, d MMMM').format(DateTime.now()),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ],
    );
  }
}

class _HomePanels extends StatelessWidget {
  const _HomePanels({required this.home});

  final HomeData home;

  @override
  Widget build(BuildContext context) {
    final loggedIn =
        context.read<AppDependencies>().sessionManager.current != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TipPanel(home: home, loggedIn: loggedIn),
        const SizedBox(height: AppSpacing.md),
        const _AskDimplePanel(),
        _WorkshopsPanel(home: home),
        _InterestPanel(home: home),
      ],
    );
  }
}

/// The rounded container every panel sits in.
class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.title, this.onSeeAll});

  final Widget child;
  final String? title;

  /// Shows "See all" at the right of the title when set.
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: dark ? AppColors.cream : AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: dark ? AppColors.cream : AppColors.line),
      ),
      child: _scoped(dark ? CardScope.cream : null, Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    title!,
                    style: _panelTheme(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                if (onSeeAll != null)
                  TextButton(
                    onPressed: onSeeAll,
                    child: Text(context.l10n.seeAll),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          child,
        ],
      )),
    );
  }
}

/// Theme as seen from inside a Home panel (cream look in dark mode).
ThemeData _panelTheme(BuildContext context) => _isDark(context)
    ? scopedThemeOf(context, CardScope.cream)
    : Theme.of(context);

/// Re-colours [child] for [scope]; no change when [scope] is null.
Widget _scoped(CardScope? scope, Widget child) =>
    scope == null ? child : CardScopeTheme(scope: scope, child: child);

// ---------------------------------------------------------------- 1. tip

class _TipPanel extends StatelessWidget {
  const _TipPanel({required this.home, required this.loggedIn});

  final HomeData home;
  final bool loggedIn;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tip = home.tip;

    final Widget body;
    if (!loggedIn) {
      body = _TipMessage(
        text: l10n.homeTipLoggedOut,
        buttonLabel: l10n.homeTipLogIn,
        onPressed: () =>
            context.read<AuthBloc>().add(const AuthLoginRequested()),
      );
    } else if (home.bodyType == null) {
      body = _TipMessage(
        text: l10n.homeTipNoType,
        buttonLabel: l10n.homeTipTakeQuiz,
        onPressed: () => context.pushNamed(RouteNames.prakritiQuiz),
      );
    } else if (tip == null) {
      body = _TipMessage(text: l10n.homeTipUnavailable);
    } else {
      body = _TipContent(
        tip: tip,
        mantra: home.mantra,
        bodyName: home.bodyType!.name,
      );
    }
    // Logged out: just the "log in" card, without the panel title.
    return _Panel(title: loggedIn ? l10n.homeTipTitle : null, child: body);
  }
}

Color _tipCardColor(BuildContext context) => AppColors.forest;

class _TipMessage extends StatelessWidget {
  const _TipMessage({required this.text, this.buttonLabel, this.onPressed});

  final String text;
  final String? buttonLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: _tipCardColor(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            text,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.white,
                  height: 1.4,
                ),
          ),
          if (buttonLabel != null) ...[
            const SizedBox(height: AppSpacing.sm),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.ochre,
                foregroundColor: AppColors.greenDeepest,
              ),
              onPressed: onPressed,
              child: Text(buttonLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

class _TipContent extends StatelessWidget {
  const _TipContent({
    required this.tip,
    required this.mantra,
    required this.bodyName,
  });

  final HomeTip tip;
  final String mantra;
  final String bodyName;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = _panelTheme(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: _tipCardColor(context),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.homeTipForBody(bodyName).toUpperCase(),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.ochre,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                tip.text,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppColors.white,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.ochre,
                    backgroundColor: AppColors.whiteOverlay,
                  ),
                  onPressed: () => SharePlus.instance.share(
                    ShareParams(text: l10n.homeShareTip(tip.text)),
                  ),
                  icon: const Icon(Icons.ios_share, size: 18),
                  label: Text(l10n.share),
                ),
              ),
            ],
          ),
        ),
        if (mantra.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(left: AppSpacing.sm),
            decoration: const BoxDecoration(
              border: Border(
                left: BorderSide(color: AppColors.gold, width: 3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.homeMantraLabel,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  mantra,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontFamily: 'Lora',
                    fontFamilyFallback: const ['Georgia', 'serif'],
                    fontStyle: FontStyle.italic,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ------------------------------------------------------------ 2. Ask Dimple

class _AskDimplePanel extends StatelessWidget {
  const _AskDimplePanel();

  void _open(BuildContext context) {
    // A new value each time so the Remedies screen focuses the box again.
    context.goNamed(
      RouteNames.library,
      queryParameters: {
        'focus': '${DateTime.now().millisecondsSinceEpoch}',
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = _panelTheme(context);
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [AppColors.forest2, AppColors.forest],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Text(
                  'DJ',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: AppColors.ochre,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.homeAskDimpleTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      l10n.homeAskDimpleSubtitle,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () => _open(context),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search, size: 20),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      l10n.homeAskDimpleHint,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.slate,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------- 3. My workshops

class _WorkshopsPanel extends StatelessWidget {
  const _WorkshopsPanel({required this.home});

  final HomeData home;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rows = <Widget>[
      for (final program in home.runningPrograms)
        _WorkshopRow(
          imageUrl: program.imageUrl,
          title: program.title,
          subtitle: _programSubtitle(context, program),
          progress: program.totalDays == 0
              ? null
              : ((program.currentDay?.number ?? 0) / program.totalDays)
                  .clamp(0.0, 1.0),
          buttonLabel: l10n.homeContinue,
          onTap: () => _openProgram(context, program),
        ),
      for (final course in home.bookedCourses)
        _WorkshopRow(
          imageUrl: course.thumbnailUrl,
          title: course.title,
          subtitle: l10n.chapterProgress(
            course.completedChapters,
            course.totalChapters,
          ),
          progress: course.progressPercent.clamp(0, 100) / 100,
          buttonLabel:
              course.completedChapters > 0 ? l10n.resume : l10n.homeContinue,
          onTap: () => context.pushNamed(
            RouteNames.course,
            pathParameters: {'courseId': '${course.id}'},
          ),
        ),
    ];

    // Nothing joined yet: offer the 3 Day and the 7 Day Gut Reset.
    if (rows.isEmpty) {
      final offers = [...home.bookableGutReset]
        ..sort((a, b) => a.days.compareTo(b.days));
      if (offers.isEmpty) return const SizedBox.shrink();
      for (final offer in offers) {
        rows.add(
          _WorkshopRow(
            imageUrl: offer.imageUrl,
            title: offer.title,
            headline: offer.headline,
            subtitle: offer.cardText,
            buttonLabel: l10n.bookNow,
            onTap: () => context.pushNamed(
              RouteNames.programOffer,
              pathParameters: {'type': offer.type},
              extra: offer,
            ),
          ),
        );
      }
    }

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: _Panel(
        title: l10n.homeMyWorkshops,
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.sm),
              rows[i],
            ],
          ],
        ),
      ),
    );
  }

  String _programSubtitle(BuildContext context, WorkshopProgram program) {
    final l10n = context.l10n;
    final day = program.currentDay;
    if (program.paused) return l10n.programPaused;
    if (day != null) return l10n.dayOpenNow(day.number, program.totalDays);
    if (program.notStarted) return l10n.programNotStarted;
    return l10n.programDays(program.totalDays);
  }

  void _openProgram(BuildContext context, WorkshopProgram program) {
    final day = program.currentDay;
    if (day != null && !program.paused) {
      context.pushNamed(
        RouteNames.workshopDayVideo,
        pathParameters: {
          'bookingId': '${program.bookingId}',
          'itemId': '${day.itemId}',
        },
      );
    } else {
      context.pushNamed(
        RouteNames.workshopDetail,
        pathParameters: {'bookingId': '${program.bookingId}'},
      );
    }
  }
}

class _WorkshopRow extends StatelessWidget {
  const _WorkshopRow({
    required this.imageUrl,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onTap,
    this.progress,
    this.headline = '',
  });

  final String? imageUrl;
  final String title;
  final String headline;
  final String subtitle;
  final double? progress;
  final String buttonLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = scopedThemeOf(context, CardScope.green);
    return CardScopeTheme(
      scope: CardScope.green,
      child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.forest,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox.square(
                dimension: 64,
                child: PranaPicture(imageUrl: imageUrl),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (headline.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      headline,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(subtitle, style: theme.textTheme.bodySmall),
                  ],
                  if (progress != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              ),
              onPressed: onTap,
              child: Text(buttonLabel),
            ),
          ],
        ),
      ),
    ));
  }
}

// --------------------------------------------------- 4. This may interest you

class _InterestPanel extends StatelessWidget {
  const _InterestPanel({required this.home});

  final HomeData home;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (home.masterclasses.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: _Panel(
        title: l10n.homeMayInterest,
        onSeeAll: () => context.goNamed(RouteNames.masterclass),
        // Every card is as tall as the tallest one.
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final offer in home.masterclasses) ...[
                  _InterestCard(
                    imageUrl: offer.thumbnailUrl,
                    title: offer.title,
                    heading: offer.headline,
                    onTap: () => context.pushNamed(
                      RouteNames.masterclassOffer,
                      pathParameters: {'courseId': '${offer.courseId}'},
                    ),
                  ),
                  if (offer != home.masterclasses.last)
                    const SizedBox(width: AppSpacing.sm),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InterestCard extends StatelessWidget {
  const _InterestCard({
    required this.imageUrl,
    required this.title,
    required this.heading,
    required this.onTap,
  });

  final String? imageUrl;
  final String title;
  final String heading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = scopedThemeOf(context, CardScope.green);
    return CardScopeTheme(
      scope: CardScope.green,
      child: SizedBox(
      width: 170,
      child: Material(
        color: AppColors.forest,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The picture fills the card width at the masterclass image shape (402 x 448).
              AspectRatio(
                aspectRatio: 402 / 448,
                child: PranaPicture(imageUrl: imageUrl),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (heading.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(heading, style: theme.textTheme.bodySmall),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ));
  }
}
