import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'app_routes.dart';
import '../features/splash/views/splash_screen.dart';
import '../features/welcome/views/welcome_screen.dart';
import '../features/auth/views/auth_screen.dart';
import '../features/auth/views/role_selection_screen.dart';
import '../features/auth/views/student_onboarding_screen.dart';
import '../features/auth/views/faculty_onboarding_screen.dart';
import '../features/auth/views/college_admin_onboarding_screen.dart';
import '../features/auth/views/account_activation_screen.dart';
import '../features/college_registration/views/college_registration_screen.dart';
import '../features/auth/views/status_screens.dart';
import '../features/navigation/views/main_navigation_shell.dart';
import '../features/home/views/home_screen.dart';
import '../features/explore/views/explore_screen.dart';
import '../features/academics/views/academics_screen.dart';
import '../features/events/views/events_screen.dart';
import '../features/chats/views/chats_screen.dart';
import '../features/notifications/views/notifications_screen.dart';
import '../features/profile/views/profile_screen.dart';
import '../features/college_admin/views/college_admin_dashboard_screen.dart';
import '../features/institution_setup/views/campus_hierarchy_designer_page.dart';
import '../features/academic_management/views/section_management_screen.dart';
import '../features/academic_management/views/academic_year_management_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey =
GlobalKey<NavigatorState>(debugLabel: 'root');

final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: AppRoutes.splash,

  // Synchronous, non-blocking redirect evaluation
  redirect: (context, state) {
    final location = state.matchedLocation;
    final currentUser = fb.FirebaseAuth.instance.currentUser;

    // Never intercept initial boot/splash flow
    if (location == AppRoutes.splash) {
      return null;
    }

    // 0. Never let a signed-in (non-anonymous) user land back on Role Selection
    // ("How will you use Universtree?") via back navigation.
    if (location == AppRoutes.roleSelection &&
        currentUser != null &&
        !currentUser.isAnonymous) {
      return AppRoutes.splash;
    }

    // 1. Guard all College Administrator routes (dashboard, setup, sections, academic-years)
    if (location.startsWith('/college-admin/')) {
      if (currentUser == null || currentUser.isAnonymous) {
        return AppRoutes.welcome;
      }
    }

    // 2. Guard general protected student/faculty shell routes
    if (location.startsWith('/app/')) {
      if (currentUser == null || currentUser.isAnonymous) {
        return AppRoutes.welcome;
      }
    }

    // 3. Guard the College Registration application:
    // Requires an active, non-anonymous authenticated admin session.
    // (Phone verification state for both real and test numbers is resolved by
    // StartupResolverService and CollegeAdminOnboardingScreen).
    if (location == AppRoutes.collegeRegister) {
      if (currentUser == null || currentUser.isAnonymous) {
        return AppRoutes.collegeAdminOnboarding;
      }
    }

    return null;
  },

  routes: [
    GoRoute(
      path: AppRoutes.splash,
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: AppRoutes.welcome,
      builder: (context, state) => const WelcomeScreen(),
    ),
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) => const AuthScreen(),
    ),
    GoRoute(
      path: AppRoutes.roleSelection,
      builder: (context, state) => const RoleSelectionScreen(),
    ),
    GoRoute(
      path: AppRoutes.studentOnboarding,
      builder: (context, state) => const StudentOnboardingScreen(),
    ),
    GoRoute(
      path: AppRoutes.facultyOnboarding,
      builder: (context, state) => const FacultyOnboardingScreen(),
    ),
    GoRoute(
      path: AppRoutes.collegeAdminOnboarding,
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: const CollegeAdminOnboardingScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    ),
    GoRoute(
      path: AppRoutes.activateAdmin,
      builder: (context, state) {
        final invitationId = state.uri.queryParameters['invitationId'];
        final token = state.uri.queryParameters['token'];
        final institutionId = state.uri.queryParameters['institutionId'];
        return AccountActivationScreen(
          invitationId: invitationId,
          token: token,
          institutionId: institutionId,
          isFaculty: false,
        );
      },
    ),
    GoRoute(
      path: AppRoutes.activateFaculty,
      builder: (context, state) {
        final invitationId = state.uri.queryParameters['invitationId'];
        final token = state.uri.queryParameters['token'];
        final institutionId = state.uri.queryParameters['institutionId'];
        return AccountActivationScreen(
          invitationId: invitationId,
          token: token,
          institutionId: institutionId,
          isFaculty: true,
        );
      },
    ),
    GoRoute(
      path: AppRoutes.collegeRegister,
      pageBuilder: (context, state) {
        final extra = state.extra is Map ? state.extra as Map : null;
        final initialPhone = extra?['phoneNumber'] as String?;
        final initialEmail = extra?['email'] as String?;
        return CustomTransitionPage(
        key: state.pageKey,
        child: CollegeRegistrationScreen(
          initialPhoneNumber: initialPhone,
          initialEmail: initialEmail,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // 🌟 Professional smooth slide-in from right with a clean fade
          const beginOffset = Offset(1.0, 0.0);
          const endOffset = Offset.zero;
          const curve = Curves.easeOutCubic;

          final slideAnimation = Tween(begin: beginOffset, end: endOffset)
              .chain(CurveTween(curve: curve))
              .animate(animation);

          final fadeAnimation = CurvedAnimation(
            parent: animation,
            curve: const Interval(0.0, 0.8, curve: Curves.easeOut),
          );

          return SlideTransition(
            position: slideAnimation,
            child: FadeTransition(
              opacity: fadeAnimation,
              child: child,
            ),
          );
        },
      );
      },
    ),
    GoRoute(
      path: AppRoutes.facultyVerificationPending,
      builder: (context, state) => const FacultyPendingScreen(),
    ),
    GoRoute(
      path: AppRoutes.collegeRegistrationPending,
      builder: (context, state) => const CollegePendingScreen(),
    ),
    GoRoute(
      path: AppRoutes.collegeRegistrationRejected,
      builder: (context, state) => const CollegeRejectedScreen(),
    ),
    GoRoute(
      path: AppRoutes.accountSuspended,
      builder: (context, state) => const AccountSuspendedScreen(),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return MainNavigationShell(navigationShell: navigationShell);
      },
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
              path: AppRoutes.explore,
              builder: (context, state) => const ExploreScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.academics,
              builder: (context, state) => const AcademicsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.events,
              builder: (context, state) => const EventsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.chats,
              builder: (context, state) => const ChatsScreen(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: AppRoutes.notifications,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const NotificationsScreen(),
    ),
    GoRoute(
      path: AppRoutes.profile,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: AppRoutes.collegeAdminDashboard,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const CollegeAdminDashboardScreen(),
    ),
    GoRoute(
      path: AppRoutes.institutionSetup,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final institutionId = state.uri.queryParameters['institutionId'] ?? '';
        return CampusHierarchyDesignerPage(institutionId: institutionId);
      },
    ),
    GoRoute(
      path: AppRoutes.sectionManagement,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final institutionId = state.uri.queryParameters['institutionId'] ?? '';
        return SectionManagementScreen(institutionId: institutionId);
      },
    ),
    GoRoute(
      path: AppRoutes.academicYearManagement,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final institutionId = state.uri.queryParameters['institutionId'] ?? '';
        return AcademicYearManagementScreen(institutionId: institutionId);
      },
    ),
  ],
);