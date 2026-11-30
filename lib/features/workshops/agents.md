# Workshops agent notes

- Keep Workshops integrated under the Masterclass segmented control; Masterclass flow unchanged.
- Use existing AppDependencies/ApiClient session student_id, bearer and temporary base URL.
- Endpoints: gut_reset/my_programs.php, program_detail.php, day_video.php (GET), mark_day_done.php (PHP form POST).
- Backend `state` controls labels and `can_play` playback access; map legacy `missed` to `over`.
- Mark-as-Done persists via backend; disable duplicate submissions and reload detail on return.
- Ignore watched_days, progress_pct, video_finished and video_finish_date_time for progress.
- Progress percentage calculated in Flutter as round(100*(over+watched)/total_days) from detail day states.
- Workshop list queries detail for each enrollment to calculate progress; cross-device parity follows backend day states.
- Day video renders sub_description and description_html (Today's practice); do not show 'Closes in'.
- Reuse core VideoPlayerFactory with `main_video_url` for Vimeo/MP4 and DownloadableFileTile for notes.
- Keep Bloc/Cubit only, no setState, maintain light/dark and tablet responsiveness.


## Workshop UI refinement (2026-10-23)
- Keep existing Masterclass and Library behavior unchanged.
- Use high-contrast, surface-based rounded cards and accessible status pills in Workshop list/detail.
- Day state is backend-authoritative; `missed` is displayed as `over`; `can_play` gates navigation.
- Format workshop unlocking times via `core/utils/workshop_date_formatter.dart` (Today/Tomorrow/date at 12-hour time). Never display raw API date strings.
- Render `description_html` directly with `HtmlRichText` after workshop-local empty-wrapper/whitespace normalization; do not add a duplicate "Today's practice" heading or alter the shared HTML parser.
- Workshop video fullscreen copies Masterclass's fullscreen scaffold, immersive landscape orientation and restoration in dispose; player adapter selection still comes from `main_video_url` and the shared factory.
- Mark as Done persists through the API; completion state remains backend-authoritative, while circular progress is calculated from `over` and `watched` day counts.
- No `setState`; only a StatefulWidget for platform UI cleanup, as in Masterclass.

## Added in Steps 4–7
- Workshops are the Gut Reset programmes of the student (`gut_reset/my_programs.php`, `program_detail.php`). Statuses: not_started (7-day until "Start Day 1"), upcoming, running, completed.
- "Start Day 1" calls `gut_reset/start_day_one.php` after a confirm dialog; lists reload through `CatalogRefreshCubit`.
- A push/inbox message with route `program:<booking id>` opens `RouteNames.workshopDetail`.

## Resume (Step 12, 2026-10-29)
- `WorkshopPlaybackCubit` now takes the shared `VideoProgressStore` (key `workshop_<itemId>`), same rules as the Masterclass player: save about every 5 s and on pause/seek/leaving, jump to the saved spot once the player reports its length, forget it at 95%.
- Saves are skipped until the saved spot has been applied, so opening a video and leaving at once cannot overwrite the saved position with 0:00.
- Resume is stored on the phone only (not synced across devices); server-side tracking is a later step.

## Watch report (Step 13)
- `WorkshopPlaybackCubit` also takes a `VideoWatchTracker` (type `gut_reset`, ref = booking item id) so the admin Video Watch Report sees Gut Reset watching. Flushed when the cubit closes.

## Added in Module 1 (day review)
- Mark Day as done saves first, then opens the review popup ("What did you learn, how was your experience?", optional, can be closed). While no review is submitted: before marking, button "Mark Day N as done"; after marking (or from the backend `video_finished`), button "Submit your review" opens the same popup; after a review (`review_submitted`) no button is shown.
- The popup also opens when the video ends, until a review is submitted. In fullscreen landscape the screen goes back to portrait about 6 seconds before the end (`WorkshopPlaybackState.nearEnd`).
- `POST gut_reset/submit_review.php` (form POST); the backend marks the day done while the day is open.
- Resume position is forgotten at 98% (Masterclass and Workshops), matching the server's "completed" rule.

## Pause (Module 2)
- 7 Day program only. Backend returns `paused` + `pause {paused_at, remaining_seconds, open_day_number}` on my_programs, home and program_detail; days carry `paused`/`can_play=false` while paused. `WorkshopProgram.canPause` = 7DAY + status running + not paused.
- Detail screen: "Pause program" button (confirm dialog) while running; while paused a card shows what is on hold, the open day's time left and "Resume program". `WorkshopDetailCubit.pauseProgram/resumeProgram` (state flag `pausing`), then reload detail + `CatalogRefreshCubit.refresh()`.
- Endpoints: `gut_reset/pause_program.php`, `gut_reset/resume_program.php` (JSON POST like start_day_one).
- Paused: no Play button (can_play false), day pill says "Paused", list/home cards say "Paused", home opens the detail screen instead of the day video. Server also refuses day_video / mark done / review with PROGRAM_PAUSED.
- Workshop notes stay open while paused.
