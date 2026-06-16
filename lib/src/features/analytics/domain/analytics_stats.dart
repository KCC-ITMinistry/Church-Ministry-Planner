class VolunteerStats {
  final String volunteerId;
  final String volunteerName;
  final int serviceCount;

  VolunteerStats({
    required this.volunteerId,
    required this.volunteerName,
    required this.serviceCount,
  });
}

class AnalyticsStats {
  final int totalServices;
  final int totalVolunteers;
  final List<VolunteerStats> topServers;
  final Map<String, int> servicesPerMonth; // e.g. "Jan": 4

  AnalyticsStats({
    required this.totalServices,
    required this.totalVolunteers,
    required this.topServers,
    required this.servicesPerMonth,
  });
}
