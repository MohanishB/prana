
import '../../../core/theme/card_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/route_names.dart';
import '../../../core/bloc/catalog_refresh_cubit.dart';
import '../../../core/files/downloadable_file.dart';
import '../../../core/localization/app_localizations_x.dart';
import '../../../core/services/dependencies.dart';
import '../../../core/utils/workshop_date_formatter.dart';
import '../../../core/widgets/downloadable_file_tile.dart';
import '../../../core/widgets/prana_app_bar.dart';
import '../../../core/widgets/responsive_content.dart';
import '../bloc/workshop_cubit.dart';
import '../data/workshop_models.dart';
import '../../../core/widgets/prana_card.dart';

class WorkshopDetailScreen extends StatelessWidget {
 const WorkshopDetailScreen({required this.bookingId,super.key});
 final int bookingId;
 @override
 Widget build(BuildContext context)=>BlocProvider(
  create:(context)=>WorkshopDetailCubit(context.read<AppDependencies>().workshopRepository,bookingId)..load(),
  child:const _DetailBody());
}
class _DetailBody extends StatelessWidget {
 const _DetailBody();
 @override
 Widget build(BuildContext context)=>BlocConsumer<WorkshopDetailCubit,WorkshopDetailState>(
 listenWhen:(a,b)=>a.error!=b.error&&b.error!=null&&b.detail!=null,
 listener:(context,state)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(context.l10n.errorGeneric))),
 builder:(context,state)=>Scaffold(
  appBar:PranaAppBar(title:state.detail?.program.title??'Workshop',showBack:true),
  body:state.detail==null
   ? Center(child:state.loading?const CircularProgressIndicator():Column(mainAxisSize:MainAxisSize.min,children:[
      Text(state.error??'Unable to load workshop'),
      TextButton(onPressed:context.read<WorkshopDetailCubit>().load,child:const Text('Retry')),
     ]))
   : RefreshIndicator(onRefresh:context.read<WorkshopDetailCubit>().load,
     child:ResponsiveContent(child:_DetailContent(detail:state.detail!))),
 ));
}
class _DetailContent extends StatelessWidget {
 const _DetailContent({required this.detail});
 final WorkshopDetail detail;
 @override
 Widget build(BuildContext context){
 final theme=Theme.of(context);
 final deps=context.read<AppDependencies>();
 return DefaultTabController(length:2,child:ListView(padding:const EdgeInsets.symmetric(horizontal:12,vertical:20),children:[
  Row(children:[
    Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(detail.program.notStarted?context.l10n.programNotStarted.toUpperCase():detail.program.paused?context.l10n.programPaused.toUpperCase():'DAY ${detail.currentDayNumber} OF ${detail.totalDays}',style:theme.textTheme.labelSmall?.copyWith(color:theme.colorScheme.primary)),
      const SizedBox(height:8),
      Text('Your workshop journey',style:theme.textTheme.titleLarge),
    ])),
    SizedBox(width:72,height:72,child:Stack(fit:StackFit.expand,children:[
     CircularProgressIndicator(value:detail.progressPercent/100,strokeWidth:6,
       backgroundColor:theme.colorScheme.surfaceContainerHighest),
     Center(child:Text('${detail.progressPercent}%',style:theme.textTheme.titleMedium)),
    ])),
  ]),
  const SizedBox(height:16),
  if(detail.program.notStarted)...[
   _StartDayOneCard(),
   const SizedBox(height:16),
  ],
  if(detail.program.paused)...[
   _PausedCard(pause:detail.program.pause!),
   const SizedBox(height:16),
  ] else if(detail.program.canPause)...[
   const _PauseButton(),
   const SizedBox(height:16),
  ],
  TabBar(tabs:const [Tab(text:'Daily videos'),Tab(text:'Notes & PDFs')],labelColor:theme.colorScheme.primary),
  // One page scroll only: the tab content is not a second scrolling list (a fixed-height inner list fought with the page scroll and pull-to-refresh).
  Builder(builder:(context){
   final tabs=DefaultTabController.of(context);
   return AnimatedBuilder(animation:tabs.animation!,builder:(context,_)=>
    tabs.index==0
     ? Padding(padding:const EdgeInsets.symmetric(vertical:12),child:Column(children:[
        for(final day in detail.days)_DayTile(day:day,pause:detail.program.pause),
       ]))
     : Column(children:[
       for(final note in detail.notes)
        if(note.available&&(note.downloadUrl.isNotEmpty||note.fileUrl.isNotEmpty))
         DownloadableFileTile(
          file:DownloadableFile(
            id:'workshop_${detail.program.bookingId}_${note.scope}_${note.itemId??0}',
            title:note.title,remoteUrl:note.downloadUrl.isNotEmpty?note.downloadUrl:note.fileUrl,
            folder:'workshop_${detail.program.bookingId}'),
          service:deps.fileDownloadService),
       if(!detail.notes.any((n)=>n.available&&(n.fileUrl.isNotEmpty||n.downloadUrl.isNotEmpty)))
        const Padding(padding:EdgeInsets.all(18),child:Text('Your notes appear here once Day 1 starts, and stay for life.')),
      ]));
  }),
 ]));
 }
}
/// "5 h 20 min" / "45 min" for the time left on the open day.
String _timeLeftText(int seconds){
  final minutes=(seconds/60).ceil();
  final d=minutes~/1440,h=(minutes%1440)~/60,m=minutes%60;
  if(d>0)return h==0?'$d d':'$d d $h h';
  if(h>0)return m==0?'$h h':'$h h $m min';
  return '$m min';
}
/// Paused program: the line under a day. The open day shows what is left; a later day shows when it opens
/// counted from the moment the student resumes (open day's time left + 24 h for each day in between).
String? _pausedDayLine(BuildContext context,WorkshopDay day,WorkshopPause pause){
  final l10n=context.l10n;
  if(day.paused&&day.displayedState=='open'){
    return pause.remainingSeconds>0?l10n.pausedDayLeftLine(_timeLeftText(pause.remainingSeconds)):null;
  }
  if(day.displayedState!='locked')return null;
  if(pause.openDayNumber<=0||day.number<=pause.openDayNumber)return l10n.opensRightAfterResume;
  final seconds=pause.remainingSeconds+(day.number-pause.openDayNumber-1)*86400;
  return seconds<60?l10n.opensRightAfterResume:l10n.opensAfterResume(_timeLeftText(seconds));
}
/// Running 7 Day program: the student can pause it.
class _PauseButton extends StatelessWidget {
  const _PauseButton();
  @override
  Widget build(BuildContext context)=>BlocBuilder<WorkshopDetailCubit,WorkshopDetailState>(
   builder:(context,state)=>Align(alignment:Alignment.centerLeft,child:OutlinedButton.icon(
    onPressed:state.pausing?null:()=>_pause(context),
    icon:state.pausing
      ? const SizedBox.square(dimension:18,child:CircularProgressIndicator(strokeWidth:2))
      : const Icon(Icons.pause_circle_outline_rounded),
    label:Text(context.l10n.pauseProgram))));

  Future<void> _pause(BuildContext context) async {
    final l10n=context.l10n;
    final cubit=context.read<WorkshopDetailCubit>();
    final refresh=context.read<CatalogRefreshCubit>();
    final ok=await showDialog<bool>(
      context:context,
      builder:(dialog)=>AlertDialog(
        title:Text(l10n.pauseConfirmTitle),
        content:Text(l10n.pauseConfirmBody),
        actions:[
          TextButton(onPressed:()=>Navigator.of(dialog).pop(false),child:Text(l10n.cancel)),
          FilledButton(onPressed:()=>Navigator.of(dialog).pop(true),child:Text(l10n.pauseProgram)),
        ],
      ),
    );
    if(ok!=true)return;
    await cubit.pauseProgram();
    refresh.refresh();
  }
}
/// Paused 7 Day program: what is on hold and the Resume button.
class _PausedCard extends StatelessWidget {
  const _PausedCard({required this.pause});
  final WorkshopPause pause;
  @override
  Widget build(BuildContext context){
    final l10n=context.l10n;
    final theme=cardThemeOf(context);
    return PranaCard(child:Padding(padding:const EdgeInsets.all(16),child:Column(
      crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Row(children:[
          Icon(Icons.pause_circle_filled_rounded,color:cardThemeOf(context).colorScheme.primary),
          const SizedBox(width:8),
          Expanded(child:Text(l10n.programPausedTitle,style:cardThemeOf(context).textTheme.titleMedium)),
        ]),
        const SizedBox(height:8),
        Text(l10n.programPausedBody,style:cardThemeOf(context).textTheme.bodyMedium),
        if(pause.openDayNumber>0&&pause.remainingSeconds>0)...[
          const SizedBox(height:6),
          Text(l10n.programPausedDayLeft(pause.openDayNumber,_timeLeftText(pause.remainingSeconds)),
            style:cardThemeOf(context).textTheme.bodyMedium?.copyWith(fontWeight:FontWeight.w700)),
        ],
        const SizedBox(height:12),
        BlocBuilder<WorkshopDetailCubit,WorkshopDetailState>(builder:(context,state)=>FilledButton.icon(
          onPressed:state.pausing?null:()=>_resume(context),
          icon:state.pausing
            ? const SizedBox.square(dimension:18,child:CircularProgressIndicator(strokeWidth:2))
            : const Icon(Icons.play_arrow_rounded),
          label:Text(l10n.resumeProgram))),
      ])));
  }
  Future<void> _resume(BuildContext context) async {
    final cubit=context.read<WorkshopDetailCubit>();
    final refresh=context.read<CatalogRefreshCubit>();
    await cubit.resumeProgram();
    refresh.refresh();
  }
}

/// 7-day program waiting to start: the student opens Day 1 when ready.
class _StartDayOneCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = cardThemeOf(context);
    return PranaCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.programNotStartedHint, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            BlocBuilder<WorkshopDetailCubit, WorkshopDetailState>(
              builder: (context, state) => FilledButton.icon(
                onPressed: state.starting ? null : () => _start(context),
                icon: state.starting
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.play_arrow_rounded),
                label: Text(l10n.startDayOne),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _start(BuildContext context) async {
    final l10n = context.l10n;
    final cubit = context.read<WorkshopDetailCubit>();
    final refresh = context.read<CatalogRefreshCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l10n.startDayOneConfirmTitle),
        content: Text(l10n.startDayOneConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: Text(l10n.startDayOne),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await cubit.startDayOne();
    refresh.refresh();
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({required this.day,this.pause});

  final WorkshopDay day;
  /// Set while the program is paused: the day lines then count from the resume moment.
  final WorkshopPause? pause;

  @override
  Widget build(BuildContext context) => CardScopeTheme(
        scope: defaultCardScope(context),
        child: Builder(builder: _buildTile),
      );

  Widget _buildTile(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final status = day.displayedState;
    final playable = day.canPlay && status == 'open';
    final watched = status == 'watched';
    final expired = status == 'over';
    final accent = playable
        ? scheme.primary
        : watched
            ? (scheme.brightness == Brightness.dark
                ? const Color(0xFF7FD1A0)
                : const Color(0xFF2E7D52))
            : scheme.onSurfaceVariant;
    final statusLabel = switch (status) {
      'open' => day.paused ? context.l10n.programPaused : 'Open',
      'locked' => 'Locked',
      'not_started' => context.l10n.programNotStarted,
      'watched' => 'Watched',
      'over' => 'Over',
      _ => status,
    };
    final icon = watched
        ? Icons.check_rounded
        : (day.paused && status == 'open')
            ? Icons.pause_rounded
        : playable
            ? Icons.play_arrow_rounded
            : expired
                ? Icons.history_rounded
                : Icons.lock_outline_rounded;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: playable
              ? scheme.primaryContainer
              : scheme.surface,
          border: Border.all(
            color: playable
                ? scheme.primary.withValues(alpha: .68)
                : scheme.outlineVariant.withValues(alpha: .8),
            width: playable ? 1.3 : 1,
          ),
          borderRadius: BorderRadius.circular(19),
        ),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, size: 21, color: accent),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Day ${day.number} · ${day.heading}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          day.title,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 7),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: .11),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(
                      statusLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              if (playable) ...[
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () async {
                    await context.pushNamed(
                      RouteNames.workshopDayVideo,
                      pathParameters: {
                        'bookingId':
                            '${context.read<WorkshopDetailCubit>().bookingId}',
                        'itemId': '${day.itemId}',
                      },
                    );
                    if (context.mounted) {
                      context.read<WorkshopDetailCubit>().load();
                    }
                  },
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text('Play Day ${day.number}'),
                ),
              ] else if (pause != null && _pausedDayLine(context, day, pause!) != null) ...[
                const SizedBox(height: 12),
                Row(children: [
                  Icon(status == 'open' ? Icons.pause_circle_outline_rounded : Icons.schedule_rounded,
                      size: 16, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _pausedDayLine(context, day, pause!)!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ]),
              ] else if (status == 'locked' && day.startsAt.isNotEmpty) ...[
                const SizedBox(height: 12),
                Row(children: [
                  Icon(Icons.schedule_rounded,
                      size: 16, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Unlocks ${WorkshopDateFormatter.unlock(day.startsAt)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ]),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
