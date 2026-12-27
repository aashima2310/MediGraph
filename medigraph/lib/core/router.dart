import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'routes.dart';
import '../features/home/home_screen.dart';
import '../features/onboarding/onboarding.dart';
import '../features/records/records.dart';
import '../features/records/documents.dart';
import '../features/records/record_explorer.dart';
import '../features/ask/ask.dart';
import '../features/insights/insights.dart';
import '../features/voice/voice.dart';
import '../data/models.dart';
import '../data/providers.dart';
import 'config.dart';
import '../features/family/family.dart';
import '../widgets/status.dart';
import '../widgets/bottom_nav.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final user = ref.watch(authUserProvider).value;
  final router = GoRouter(
    initialLocation: AppConfig.supabaseEnabled && user != null
        ? AppRoutes.home
        : AppRoutes.welcome,
    redirect: (context, state) {
      if (!AppConfig.supabaseEnabled) return null;
      final publicRoute =
          state.matchedLocation == AppRoutes.welcome ||
          state.matchedLocation == AppRoutes.signIn ||
          state.matchedLocation == AppRoutes.enterCode;
      if (user == null && !publicRoute) return AppRoutes.welcome;
      if (user != null && publicRoute) return AppRoutes.home;
      return null;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _NavigationShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.timeline,
                builder: (context, state) => const TimelineScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.ask,
                builder: (context, state) => const AskScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.tasks,
                builder: (context, state) => const RemindersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.family,
                builder: (context, state) => const FamilyScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.signIn,
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: AppRoutes.enterCode,
        builder: (context, state) => const EnterCodeScreen(),
      ),
      GoRoute(
        path: AppRoutes.readingPattern,
        builder: (context, state) =>
            ReadingScreen(jobId: state.pathParameters['jobId']!),
      ),
      GoRoute(
        path: AppRoutes.sourcePattern,
        builder: (context, state) => SourceProofScreen(
          docId: state.pathParameters['docId']!,
          page: int.tryParse(state.uri.queryParameters['page'] ?? '') ?? 1,
          profileId: state.uri.queryParameters['profile'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.documents,
        builder: (context, state) => const DocumentsScreen(),
      ),
      GoRoute(
        path: AppRoutes.deleteReportPattern,
        builder: (context, state) =>
            DeleteReportScreen(docId: state.pathParameters['docId']!),
      ),
      GoRoute(
        path: AppRoutes.addMember,
        builder: (context, state) => const AddMemberScreen(),
      ),
      GoRoute(
        path: AppRoutes.insurance,
        builder: (context, state) =>
            const ProfileDetailsScreen(insurance: true),
      ),
      GoRoute(
        path: AppRoutes.emergencyCard,
        builder: (context, state) =>
            const ProfileDetailsScreen(insurance: false),
      ),
      GoRoute(
        path: AppRoutes.noInternet,
        builder: (context, state) => const StatusScreen(offline: true),
      ),
      GoRoute(
        path: AppRoutes.uploadFailed,
        builder: (context, state) => const StatusScreen(offline: false),
      ),
      GoRoute(
        path: AppRoutes.askChat,
        builder: (context, state) => ChatScreen(
          initialQuestion: state.extra is String ? state.extra as String : null,
          voiceQuestion: state.extra is VoiceQuestion
              ? state.extra as VoiceQuestion
              : null,
        ),
      ),
      GoRoute(
        path: AppRoutes.voice,
        builder: (context, state) => const VoiceScreen(),
      ),
      GoRoute(
        path: AppRoutes.comparePicker,
        builder: (context, state) => const ComparePickerScreen(),
      ),
      GoRoute(
        path: AppRoutes.compare,
        builder: (context, state) =>
            CompareScreen(test: state.uri.queryParameters['test'] ?? ''),
      ),
      GoRoute(
        path: AppRoutes.mediRoute,
        builder: (context, state) => const MediRouteScreen(),
      ),
      GoRoute(
        path: AppRoutes.recordGraph,
        builder: (context, state) => const RecordGraphScreen(),
      ),
      GoRoute(
        path: AppRoutes.conflictReview,
        builder: (context, state) => const ConflictReviewScreen(),
      ),
      GoRoute(
        path: AppRoutes.doctorVisit,
        builder: (context, state) => const DoctorVisitScreen(),
      ),
      GoRoute(
        path: AppRoutes.addDocument,
        builder: (context, state) => const AddDocumentScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

// The shell keeps each tab's navigation state while switching tabs.
class _NavigationShell extends StatelessWidget {
  const _NavigationShell({required this.shell});
  final StatefulNavigationShell shell;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: shell,
    bottomNavigationBar: BottomNav(navigationShell: shell),
  );
}
