import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../core/bloc/catalog_refresh_cubit.dart';
import '../../../core/localization/app_localizations_x.dart';
import '../../../core/services/dependencies.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/workshop_date_formatter.dart';
import '../../../core/widgets/prana_picture.dart';
import '../../../core/widgets/workshop_section_header.dart';
import '../bloc/workshop_cubit.dart';
import '../data/workshop_models.dart';
import '../../../core/widgets/prana_card.dart';
import '../../../core/theme/card_scope.dart';

/// Loads the student's programs once and hands the two groups to [builder]:
/// ongoing or future ones first, completed ones separately, so the screen can
/// put "Book a program" between them.
class WorkshopList extends StatelessWidget {
  const WorkshopList({required this.builder, super.key});

  final Widget Function(BuildContext context, Widget ongoing, Widget completed)
      builder;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (context) =>
            WorkshopListCubit(context.read<AppDependencies>().workshopRepository)
              ..load(),
        // Reload after a booking or a "Start Day 1" elsewhere in the app.
        child: BlocListener<CatalogRefreshCubit, int>(
          listener: (context, _) => context.read<WorkshopListCubit>().load(),
          child: Builder(
            builder: (context) => builder(
              context,
              const _WorkshopGroup(completed: false),
              const _WorkshopGroup(completed: true),
            ),
          ),
        ),
      );
}

bool _isCompleted(WorkshopProgram program) =>
    program.status.toLowerCase() == 'completed';

class _WorkshopGroup extends StatelessWidget {
  const _WorkshopGroup({required this.completed});

  final bool completed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<WorkshopListCubit, WorkshopListState>(
      builder: (context, state) {
        if (state.loading && state.programs.isEmpty) {
          return completed
              ? const SizedBox.shrink()
              : const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                );
        }
        if (state.error != null && state.programs.isEmpty) {
          return completed
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(children: [
                    const Text('Unable to load workshops'),
                    TextButton(
                      onPressed: context.read<WorkshopListCubit>().load,
                      child: const Text('Retry'),
                    ),
                  ]),
                );
        }
        final programs = [
          for (final p in state.programs)
            if (_isCompleted(p) == completed) p,
        ];
        if (programs.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WorkshopSectionHeader(
              title: completed
                  ? l10n.workshopsCompletedHeading
                  : l10n.workshopsOngoingHeading,
              icon: completed
                  ? Icons.check_circle_outline
                  : Icons.play_circle_outline,
              topGap: completed ? AppSpacing.sm : 0,
            ),
            for (final program in programs) ...[
              _ProgramCard(
                program: program,
                progress: state.progress[program.bookingId],
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (!completed && state.loading) const LinearProgressIndicator(),
          ],
        );
      },
    );
  }
}

class _ProgramCard extends StatelessWidget {
  const _ProgramCard({required this.program, required this.progress});

  final WorkshopProgram program;
  final int? progress;

  @override
  Widget build(BuildContext context) {
    final theme = cardThemeOf(context);
    final scheme = theme.colorScheme;
    final day = program.currentDay;
    final status = day?.displayedState ?? program.status.toLowerCase();
    final active = status == 'open' && !program.paused;
    final statusColor = active ? scheme.primary : scheme.onSurfaceVariant;
    final label = program.notStarted
        ? context.l10n.programNotStarted
        : program.paused
            ? context.l10n.programPaused
        : day == null
            ? program.status
            : 'Day ${day.number} · ${_statusText(status)}';

    return PranaCard(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: .75)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          await context.pushNamed(
            RouteNames.workshopDetail,
            pathParameters: {'bookingId': '${program.bookingId}'},
          );
          if (context.mounted) context.read<WorkshopListCubit>().load();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 166,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PranaPicture(imageUrl: program.imageUrl),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.surface.withValues(alpha: .94),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 8,
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(active ? Icons.play_circle_fill : Icons.event,
                              color: statusColor, size: 15),
                          const SizedBox(width: 6),
                          Text(label,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: scheme.onSurface,
                                fontWeight: FontWeight.w700,
                              )),
                        ]),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(17),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(program.title,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(
                    program.notStarted
                        ? '${program.totalDays}-day workshop · ${context.l10n.programNotStartedHint}'
                        : '${program.totalDays}-day workshop · ${program.status}',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  if (day != null && day.heading.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(day.heading, style: theme.textTheme.bodyMedium),
                  ],
                  if (day == null && program.nextUnlock != null) ...[
                    const SizedBox(height: 5),
                    Text(
                      WorkshopDateFormatter.nextDay(
                        program.nextUnlock!.number,
                        program.nextUnlock!.startsAt,
                      ),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                  if (progress != null) ...[
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: progress! / 100,
                        minHeight: 7,
                        backgroundColor: scheme.primary.withValues(alpha: .12),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$progress% progressed',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(children: [
                    Text('View workshop',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                        )),
                    const SizedBox(width: 6),
                    Icon(Icons.arrow_forward_rounded,
                        color: scheme.primary, size: 18),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _statusText(String status) => switch (status) {
        'open' => 'Open',
        'watched' => 'Watched',
        'over' || 'missed' => 'Over',
        'locked' => 'Locked',
        _ => status,
      };
}
