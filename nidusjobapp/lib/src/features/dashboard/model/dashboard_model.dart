class StatItem {
  final int total;
  final int currentMonth;
  final int lastMonth;
  final double percentageChange;
  final String trend; // "up" | "down" | "neutral"

  const StatItem({
    required this.total,
    required this.currentMonth,
    required this.lastMonth,
    required this.percentageChange,
    required this.trend,
  });

  factory StatItem.fromJson(Map<String, dynamic> json) => StatItem(
        total: json['total'] as int? ?? 0,
        currentMonth: json['current_month'] as int? ?? 0,
        lastMonth: json['last_month'] as int? ?? 0,
        percentageChange:
            (json['percentage_change'] as num?)?.toDouble() ?? 0.0,
        trend: json['trend'] as String? ?? 'neutral',
      );
}

class DashboardModel {
  final StatItem totalApplications;
  final StatItem totalInterviews;
  final StatItem profileViews;
  final StatItem rejectedApplications;

  const DashboardModel({
    required this.totalApplications,
    required this.totalInterviews,
    required this.profileViews,
    required this.rejectedApplications,
  });

  factory DashboardModel.fromJson(Map<String, dynamic> json) => DashboardModel(
        totalApplications: StatItem.fromJson(
            json['total_applications'] as Map<String, dynamic>),
        totalInterviews: StatItem.fromJson(
            json['total_interviews'] as Map<String, dynamic>),
        profileViews:
            StatItem.fromJson(json['profile_views'] as Map<String, dynamic>),
        rejectedApplications: StatItem.fromJson(
            json['rejected_applications'] as Map<String, dynamic>),
      );
}
