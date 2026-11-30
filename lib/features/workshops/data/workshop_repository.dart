
import '../../../core/network/api_client.dart';
import '../../../core/network/api_constants.dart';
import 'workshop_models.dart';

abstract interface class WorkshopRepository {
 Future<List<WorkshopProgram>> getPrograms();
 Future<WorkshopDetail> getDetail(int bookingId);
 Future<WorkshopVideo> getDayVideo(int itemId);
 Future<void> markDayDone(int itemId);
 /// Saves the day's review (the backend also marks the day done while it is open).
 Future<void> submitReview(int itemId,String text);
 /// 7-day program: opens Day 1 now (the other days open every 24 hours after).
 Future<void> startDayOne(int bookingId);
 /// 7 Day program: freezes the whole program (the open day keeps its time left).
 Future<void> pauseProgram(int bookingId);
 /// Continues a paused program; the open day gets its remaining time back and later days move.
 Future<void> resumeProgram(int bookingId);
}
final class ApiWorkshopRepository implements WorkshopRepository {
 ApiWorkshopRepository(this._api);
 final ApiClient _api;
 @override
 Future<List<WorkshopProgram>> getPrograms() async {
   final response=await _api.get(ApiConstants.workshopPrograms);
   final data=workshopMap(response['data']);
   return ((data['programs'] as List?)??const []).whereType<Map>()
    .map((e)=>WorkshopProgram.fromJson(workshopMap(e))).toList(growable:false);
 }
 @override
 Future<WorkshopDetail> getDetail(int bookingId) async {
   final response=await _api.get(ApiConstants.workshopDetail,query:{'gut_reset_workshop_booking_id':bookingId});
   return WorkshopDetail.fromJson(workshopMap(response['data']));
 }
 @override
 Future<WorkshopVideo> getDayVideo(int itemId) async {
   final response=await _api.get(ApiConstants.workshopDayVideo,query:{'gut_reset_workshop_booking_item_id':itemId});
   return WorkshopVideo.fromJson(workshopMap(response['data']));
 }
 @override
 Future<void> startDayOne(int bookingId) async {
   await _api.post(ApiConstants.workshopStartDayOne,body:{'gut_reset_workshop_booking_id':bookingId});
 }
 @override
 Future<void> pauseProgram(int bookingId) async {
   await _api.post(ApiConstants.workshopPause,body:{'gut_reset_workshop_booking_id':bookingId});
 }
 @override
 Future<void> resumeProgram(int bookingId) async {
   await _api.post(ApiConstants.workshopResume,body:{'gut_reset_workshop_booking_id':bookingId});
 }
 @override
 Future<void> markDayDone(int itemId) async {
   await _api.postForm(ApiConstants.workshopMarkDayDone,body:{'gut_reset_workshop_booking_item_id':itemId});
 }
 @override
 Future<void> submitReview(int itemId,String text) async {
   await _api.postForm(ApiConstants.workshopSubmitReview,body:{'gut_reset_workshop_booking_item_id':itemId,'review_text':text,'source':'app'});
 }
}
