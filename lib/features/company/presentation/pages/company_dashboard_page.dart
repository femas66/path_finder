import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/router.dart';

import '../../../../app/theme.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../providers/company_profile_provider.dart';

import '../../domain/models/company_job.dart';
import '../widgets/company_app_bar.dart';
import '../widgets/company_bottom_navbar.dart';
import '../widgets/tabs/candidates_tab.dart';
import '../widgets/tabs/company_home_tab.dart';
import '../widgets/tabs/company_profile_tab.dart';
import '../widgets/tabs/post_job_tab.dart';

class CompanyDashboardPage extends ConsumerStatefulWidget {
  const CompanyDashboardPage({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  ConsumerState<CompanyDashboardPage> createState() =>
      _CompanyDashboardPageState();
}

class _CompanyDashboardPageState extends ConsumerState<CompanyDashboardPage> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _onTabSelected(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  void _handleJobCreated(CompanyJob newJob) {
    setState(() => _currentIndex = 0);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(companyProfileProvider);
    final user = ref.watch(authControllerProvider).asData?.value?.user;
    final name = user?.isMitra == true ? user!.name.trim() : '';
    // ponytail: Keep this portal light until its fixed surfaces support dark mode.
    return Theme(
      data: AppTheme.lightTheme,
      child: Scaffold(
        appBar: CompanyAppBar(
          companyName: name.isEmpty ? 'Portal Mitra' : name,
          onNotificationTap: () =>
              context.push(AppRoutePaths.companyNotifications),
        ),
        body: IndexedStack(
          index: _currentIndex,
          children: [
            CompanyHomeTab(
              onNavigateToPostJob: () => _onTabSelected(1),
              onNavigateToCandidates: () => _onTabSelected(2),
            ),
            PostJobTab(onJobCreated: _handleJobCreated),
            const CandidatesTab(),
            const CompanyProfileTab(),
          ],
        ),
        bottomNavigationBar: CompanyBottomNavbar(
          currentIndex: _currentIndex,
          onTap: _onTabSelected,
        ),
      ),
    );
  }
}
