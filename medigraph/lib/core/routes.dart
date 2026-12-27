abstract final class AppRoutes {
  static const home = '/home';
  static const timeline = '/timeline';
  static const ask = '/ask';
  static const tasks = '/tasks';
  static const family = '/family';
  static const welcome = '/welcome';
  static const signIn = '/sign-in';
  static const enterCode = '/enter-code';
  static const readingPattern = '/reading/:jobId';
  static const sourcePattern = '/source/:docId';
  static const documents = '/documents';
  static const deleteReportPattern = '/delete-report/:docId';
  static const addMember = '/add-member';
  static const insurance = '/insurance';
  static const emergencyCard = '/emergency-card';
  static const noInternet = '/no-internet';
  static const uploadFailed = '/upload-failed';
  static const askChat = '/ask-chat';
  static const voice = '/voice';
  static const comparePicker = '/compare-picker';
  static const compare = '/compare';
  static const mediRoute = '/mediroute';
  static const recordGraph = '/record-graph';
  static const conflictReview = '/conflict-review';
  static const doctorVisit = '/doctor-visit';
  static const addDocument = '/add-document';
  static const settings = '/settings';

  static String reading(String jobId) =>
      '/reading/${Uri.encodeComponent(jobId)}';
  static String source(String docId, int page, String profileId) =>
      '/source/${Uri.encodeComponent(docId)}?page=$page&profile=${Uri.encodeQueryComponent(profileId)}';
  static String deleteReport(String docId) =>
      '/delete-report/${Uri.encodeComponent(docId)}';
  static String compareTest(String test) =>
      '/compare?test=${Uri.encodeQueryComponent(test)}';
}
