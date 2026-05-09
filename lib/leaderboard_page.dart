import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'models/subject_model.dart';
import 'services/auth_service.dart';
import 'services/leaderboard_service.dart';
import 'services/subject_service.dart';
import 'theme.dart';
import 'widgets/sci_fi_background.dart';

class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({super.key});

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage>
    with TickerProviderStateMixin {
  TabController? _tabController;
  List<SubjectModel> _subjects = [];

  @override
  void initState() {
    super.initState();
    _loadSubjects();
  }

  void _loadSubjects() async {
    SubjectService.getSubjects().listen((subjects) {
      if (mounted) {
        _tabController?.dispose();
        setState(() {
          _subjects = subjects;
          _tabController = TabController(
            length: subjects.length + 1,
            vsync: this,
          );
        });
      }
    });
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  Color _rankColor(int rank) {
    switch (rank) {
      case 1:
        return const Color(0xFFFFC107);
      case 2:
        return const Color(0xFF90A4AE);
      case 3:
        return const Color(0xFFCD853F);
      default:
        return AppColors.textMuted;
    }
  }

  Widget _rankingList(Stream<List<Map<String, dynamic>>> stream) {
    final currentUid = AuthService.currentUid;

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final rankings = snapshot.data ?? [];

        if (rankings.isEmpty) {
          return const Center(
            child: Text(
              "No rankings yet",
              style: TextStyle(color: AppColors.textSecondary),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: rankings.length,
          itemBuilder: (context, index) {
            final entry = rankings[index];
            final isMe = entry['uid'] == currentUid;
            final rank = index + 1;
            final rankClr = _rankColor(rank);

            return Container(
              margin: const EdgeInsets.symmetric(vertical: 5),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadii.md),
                color: isMe
                    ? AppColors.primary.withValues(alpha: 0.1)
                    : AppColors.surface,
                border: Border.all(
                  color: isMe ? AppColors.primary : AppColors.border,
                  width: isMe ? 1.5 : 1,
                ),
                boxShadow: AppShadows.subtle,
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: rank <= 3
                          ? rankClr.withValues(alpha: 0.18)
                          : AppColors.surfaceMuted,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      "$rank",
                      style: GoogleFonts.poppins(
                        color: rank <= 3 ? rankClr : AppColors.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      entry['displayName'] ?? entry['uid'] ?? 'Unknown',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: isMe ? FontWeight.w700 : FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    "${entry['xp']} XP",
                    style: GoogleFonts.poppins(
                      color: AppColors.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (entry['level'] != null) ...[
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: AppColors.surfaceMuted,
                      ),
                      child: Text(
                        "Lv${entry['level']}",
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Leaderboard"),
        bottom: _tabController == null
            ? null
            : TabBar(
                controller: _tabController!,
                isScrollable: true,
                indicatorColor: AppColors.primary,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textSecondary,
                tabs: [
                  const Tab(text: "Global"),
                  ..._subjects.map((s) => Tab(text: s.name)),
                ],
              ),
      ),
      body: SciFiBackground(
        child: _tabController == null
            ? _rankingList(LeaderboardService.getGlobalLeaderboard())
            : TabBarView(
                controller: _tabController!,
                children: [
                  _rankingList(LeaderboardService.getGlobalLeaderboard()),
                  ..._subjects.map(
                    (s) => _rankingList(
                      LeaderboardService.getSubjectLeaderboard(s.id),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
