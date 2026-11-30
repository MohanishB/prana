
import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/workshop_models.dart';
import '../data/workshop_repository.dart';

class WorkshopListState {
 const WorkshopListState({this.loading=false,this.programs=const [],this.progress=const {},this.error});
 final bool loading;
 final List<WorkshopProgram> programs;
 final Map<int,int> progress;
 final String? error;
}
class WorkshopListCubit extends Cubit<WorkshopListState> {
 WorkshopListCubit(this.repository):super(const WorkshopListState());
 final WorkshopRepository repository;
 Future<void> load() async {
   emit(WorkshopListState(loading:true,programs:state.programs));
   try {
     final programs=await repository.getPrograms();
     final progress=<int,int>{};
     // Detail day states, not backend progress_pct, are authoritative.
     await Future.wait(programs.map((program) async {
       try {
         final detail=await repository.getDetail(program.bookingId);
         progress[program.bookingId]=detail.progressPercent;
       } catch (_) {
         // Individual detail errors must not hide the enrolled workshop list.
       }
     }));
     emit(WorkshopListState(programs:programs,progress:progress));
   }
   catch(e){emit(WorkshopListState(programs:state.programs,error:e.toString()));}
 }
}
class WorkshopDetailState {
 const WorkshopDetailState({this.loading=false,this.starting=false,this.pausing=false,this.detail,this.error});
 final bool loading,starting;
 /// A pause or resume request is running.
 final bool pausing;
 final WorkshopDetail? detail;
 final String? error;
}
class WorkshopDetailCubit extends Cubit<WorkshopDetailState> {
 WorkshopDetailCubit(this.repository,this.bookingId):super(const WorkshopDetailState());
 final WorkshopRepository repository;
 final int bookingId;
 Future<void> load() async {
  emit(WorkshopDetailState(loading:true,detail:state.detail));
  try{emit(WorkshopDetailState(detail:await repository.getDetail(bookingId)));}
  catch(e){emit(WorkshopDetailState(detail:state.detail,error:e.toString()));}
 }
 /// "Start Day 1" of a 7-day booking, then reloads the program.
 Future<void> startDayOne() async {
  if(state.starting||state.detail==null)return;
  emit(WorkshopDetailState(starting:true,detail:state.detail));
  try{
   await repository.startDayOne(bookingId);
   emit(WorkshopDetailState(detail:await repository.getDetail(bookingId)));
  }catch(e){emit(WorkshopDetailState(detail:state.detail,error:e.toString()));}
 }
 /// Pauses the 7 Day program, then reloads it.
 Future<void> pauseProgram()=>_changePause(repository.pauseProgram);
 /// Resumes a paused program, then reloads it.
 Future<void> resumeProgram()=>_changePause(repository.resumeProgram);
 Future<void> _changePause(Future<void> Function(int bookingId) action) async {
  if(state.pausing||state.detail==null)return;
  emit(WorkshopDetailState(pausing:true,detail:state.detail));
  try{
   await action(bookingId);
   emit(WorkshopDetailState(detail:await repository.getDetail(bookingId)));
  }catch(e){emit(WorkshopDetailState(detail:state.detail,error:e.toString()));}
 }
}
class WorkshopVideoState {
 const WorkshopVideoState({this.loading=false,this.submitting=false,this.video,this.error,this.marked=false,
  this.reviewSubmitted=false,this.reviewSaving=false,this.reviewOpen=false,this.reviewPrompt=0});
 final bool loading,submitting,marked,reviewSubmitted,reviewSaving,reviewOpen;
 final WorkshopVideo? video;
 final String? error;
 /// Goes up by one every time the review popup should open.
 final int reviewPrompt;
 WorkshopVideoState copyWith({bool? loading,bool? submitting,WorkshopVideo? video,String? error,bool clearError=false,bool? marked,
  bool? reviewSubmitted,bool? reviewSaving,bool? reviewOpen,int? reviewPrompt}) => WorkshopVideoState(
  loading:loading??this.loading,submitting:submitting??this.submitting,video:video??this.video,
  error:clearError?null:(error??this.error),marked:marked??this.marked,
  reviewSubmitted:reviewSubmitted??this.reviewSubmitted,reviewSaving:reviewSaving??this.reviewSaving,
  reviewOpen:reviewOpen??this.reviewOpen,reviewPrompt:reviewPrompt??this.reviewPrompt);
}
class WorkshopVideoCubit extends Cubit<WorkshopVideoState> {
 WorkshopVideoCubit(this.repository,this.itemId):super(const WorkshopVideoState());
 final WorkshopRepository repository;
 final int itemId;
 Future<void> load() async {
  emit(const WorkshopVideoState(loading:true));
  try{
   final video=await repository.getDayVideo(itemId);
   emit(WorkshopVideoState(video:video,marked:video.finished,reviewSubmitted:video.reviewSubmitted));
  }
  catch(e){emit(WorkshopVideoState(error:e.toString()));}
 }
 /// "Mark day as done": saved first, then the review popup opens.
 Future<void> markDone() async {
  if(state.submitting||state.marked||state.video==null)return;
  emit(state.copyWith(submitting:true,clearError:true));
  try{await repository.markDayDone(itemId);
    emit(state.copyWith(submitting:false,marked:true));
    requestReview();
  }catch(e){emit(state.copyWith(submitting:false,error:e.toString()));}
 }
 /// Opens the review popup (after Mark as done, when the video ends, or from "Submit your review").
 /// Nothing happens once a review was submitted or while the popup is already open.
 void requestReview(){
  if(state.video==null||state.reviewSubmitted||state.reviewOpen)return;
  emit(state.copyWith(reviewOpen:true,reviewPrompt:state.reviewPrompt+1,clearError:true));
 }
 void reviewClosed(){
  if(!isClosed&&state.reviewOpen)emit(state.copyWith(reviewOpen:false));
 }
 Future<void> submitReview(String text) async {
  final clean=text.trim();
  if(clean.isEmpty||state.reviewSaving||state.reviewSubmitted||state.video==null)return;
  emit(state.copyWith(reviewSaving:true,clearError:true));
  try{
   await repository.submitReview(itemId,clean);
   // the backend marks the day done while it is open, so the day is done now
   emit(state.copyWith(reviewSaving:false,reviewSubmitted:true,marked:true));
  }catch(e){emit(state.copyWith(reviewSaving:false,error:e.toString()));}
 }
}
