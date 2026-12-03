import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';

import '../../../../app/theme.dart';
import '../../data/company_mock_data.dart';

import '../../domain/models/company_profile.dart';
import '../../domain/models/company_job.dart';
import '../widgets/company_app_bar.dart';
import '../widgets/company_bottom_navbar.dart';
import '../widgets/tabs/candidates_tab.dart';
import '../widgets/tabs/company_home_tab.dart';
import '../widgets/tabs/company_profile_tab.dart';
import '../widgets/tabs/post_job_tab.dart';

class CompanyDashboardPage extends StatefulWidget {
  const CompanyDashboardPage({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<CompanyDashboardPage> createState() => _CompanyDashboardPageState();
}

class _CompanyDashboardPageState extends State<CompanyDashboardPage> {
  late int _currentIndex;

  late CompanyProfile _companyProfile;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;

    _companyProfile = CompanyMockData.getInitialCompanyProfile();
  }

  void _onTabSelected(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  void _handleJobCreated(CompanyJob newJob) {
    setState(() => _currentIndex = 0);
  }

  void _handleProfileUpdated(CompanyProfile updatedProfile) {
    setState(() {
      _companyProfile = updatedProfile;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profil perusahaan berhasil diperbarui'),
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // ponytail: Keep this portal light until its fixed surfaces support dark mode.
    final theme = AppTheme.lightTheme;
    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(
          primary: const Color(0xFF206BDF),
        ),
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: CompanyAppBar(
          companyName: _companyProfile.companyName,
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
            CompanyProfileTab(
              profile: _companyProfile,
              onProfileUpdated: _handleProfileUpdated,
            ),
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
