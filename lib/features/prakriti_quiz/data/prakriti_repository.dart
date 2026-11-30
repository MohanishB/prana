import '../../../core/network/api_client.dart';
import '../../../core/network/api_constants.dart';
import '../../../core/network/api_data.dart';
import '../../../core/session/session_manager.dart';
import 'prakriti_models.dart';

/// The Prakriti (body type) quiz needs a signed-in student: every call sends the
/// token, the saved profile is used and the result is kept on the account.
abstract interface class PrakritiRepository {
  Future<PrakritiQuiz> getQuiz();

  /// The signed-in student's latest result, or null .
  Future<PrakritiResult?> myResult();

  Future<PrakritiResult> submit({
    required int versionId,
    required Map<int, int> answers,
  });
}

final class ApiPrakritiRepository implements PrakritiRepository {
  ApiPrakritiRepository(this._api, this._sessionManager);

  final ApiClient _api;
  final SessionManager _sessionManager;

  bool get _loggedIn => _sessionManager.current != null;

  @override
  Future<PrakritiQuiz> getQuiz() async {
    final data = await fetchData(
      _api,
      ApiConstants.prakritiQuestions,
      authenticated: true,
    );
    return parseData(() => PrakritiQuiz.fromJson(data));
  }

  @override
  Future<PrakritiResult?> myResult() async {
    if (!_loggedIn) return null;
    final data = await fetchData(
      _api,
      ApiConstants.prakritiMyResult,
      authenticated: true,
    );
    final raw = data['result'];
    if (raw is! Map<String, dynamic>) return null;
    return parseData(() => PrakritiResult.fromJson(raw));
  }

  @override
  Future<PrakritiResult> submit({
    required int versionId,
    required Map<int, int> answers,
  }) async {
    final data = await postData(
      _api,
      ApiConstants.prakritiSubmit,
      authenticated: true,
      body: {
        'version_id': versionId,
        'answers': {
          for (final e in answers.entries) '${e.key}': e.value,
        },
      },
    );
    return parseData(() => PrakritiResult.fromJson(data));
  }
}
