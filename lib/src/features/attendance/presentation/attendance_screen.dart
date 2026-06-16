import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:collection/collection.dart';
import '../../services/domain/service_event.dart';
import '../../services/data/services_repository.dart';
import '../../scheduling/domain/schedule_assignment.dart';
import '../../scheduling/data/scheduling_repository.dart';
import '../domain/attendance_record.dart';
import '../data/attendance_repository.dart';
import '../../teams/data/teams_repository.dart'; 
import '../../authentication/data/auth_repository.dart';
import '../../authentication/domain/app_user.dart';
import '../../../theme/app_theme.dart';
import '../../../common_widgets/glass_container.dart';

class AttendanceScreen extends ConsumerWidget {
  const AttendanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 1. Get Upcoming Services
    final servicesValue = ref.watch(upcomingServicesProvider);
    final theme = Theme.of(context);

    // 2. Determine services to display (Today's if any, otherwise next upcoming)
    final displayServicesValue = servicesValue.whenData((services) {
        final now = DateTime.now();
        final todaysServices = services.where((s) {
           return s.dateTime.year == now.year && s.dateTime.month == now.month && s.dateTime.day == now.day;
        }).toList();

        if (todaysServices.isNotEmpty) {
           return todaysServices;
        } else if (services.isNotEmpty) {
           return [services.first]; // Return next upcoming service
        }
        return <ServiceEvent>[];
    });

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: displayServicesValue.when(
          data: (services) {
            if (services.isEmpty) {
              return CustomScrollView(
                slivers: [
                   SliverAppBar(
                    title: Text('Attendance Check-in', style: TextStyle(color: theme.colorScheme.onSurface)),
                    backgroundColor: Colors.transparent,
                    surfaceTintColor: Colors.transparent,
                    iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
                    pinned: true,
                  ),
                  SliverFillRemaining(
                    child: Center(child: Text('No Upcoming Services Scheduled', style: TextStyle(color: theme.colorScheme.onSurface, fontSize: 16))),
                  ),
                ],
              );
            }
            return _AttendanceServiceSelector(services: services);
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, st) => Center(child: Text('Error: $e', style: TextStyle(color: theme.colorScheme.error))),
        ),
      ),
    );
  }
}

class _AttendanceServiceSelector extends ConsumerStatefulWidget {
  final List<ServiceEvent> services;
  const _AttendanceServiceSelector({required this.services});

  @override
  ConsumerState<_AttendanceServiceSelector> createState() => _AttendanceServiceSelectorState();
}

class _AttendanceServiceSelectorState extends ConsumerState<_AttendanceServiceSelector> {
  late ServiceEvent _selectedService;

  @override
  void initState() {
    super.initState();
    _selectedService = widget.services.first;
  }

  @override
  void didUpdateWidget(covariant _AttendanceServiceSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.services.any((s) => s.id == _selectedService.id)) {
       if (widget.services.isNotEmpty) {
         _selectedService = widget.services.first;
       }
    }
  }

  @override
  Widget build(BuildContext context) {
    final assignmentsValue = ref.watch(serviceAssignmentsProvider(_selectedService.id));
    final attendanceValue = ref.watch(attendanceProvider(_selectedService.id));
    // Fetch teams allowed for the current user
    final myTeamsValue = ref.watch(teamsListProvider); 
    
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final selectedServiceId = _selectedService.id;
    
    final now = DateTime.now();
    final isServiceToday = _selectedService.dateTime.year == now.year && 
                           _selectedService.dateTime.month == now.month && 
                           _selectedService.dateTime.day == now.day;
    
    // Check-in allowed from 1 hour before service starts
    final checkInAllowedTime = _selectedService.dateTime.subtract(const Duration(hours: 1));
    final isCheckInActive = now.isAfter(checkInAllowedTime) || now.isAtSameMomentAs(checkInAllowedTime);

    return RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            ref.refresh(upcomingServicesProvider.future),
            ref.refresh(teamsListProvider.future), // Refresh teams too
            if (selectedServiceId != null) ...[
               ref.refresh(serviceAssignmentsProvider(selectedServiceId).future),
               ref.refresh(attendanceProvider(selectedServiceId).future),
            ],
          ] as List<Future<dynamic>>);
        },
        color: AppTheme.primaryOrange,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
          SliverAppBar(
              title: Text('Attendance Check-in', style: TextStyle(color: theme.colorScheme.onSurface)),
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
              pinned: true,
              flexibleSpace: Container(
                 decoration: AppTheme.getBackgroundDecoration(context),
              ),
          ),
          if (!isServiceToday)
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryOrange.withValues(alpha: 0.15),
                  border: Border.all(color: AppTheme.primaryOrange.withValues(alpha: 0.3)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: AppTheme.primaryOrange, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'No Service Scheduled Today\nShowing immediate future service.',
                        style: TextStyle(color: theme.colorScheme.onSurface, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: GlassContainer(
                opacity: isDark ? 0.1 : 0.05,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: DropdownButtonFormField<ServiceEvent>(
                  value: _selectedService,
                  dropdownColor: theme.cardColor,
                  decoration: InputDecoration(
                    labelText: 'Select Service',
                    labelStyle: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
                    enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.transparent)),
                    focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.transparent)),
                  ),
                  isExpanded: true,
                  items: widget.services.map((s) {
                    return DropdownMenuItem(value: s, child: Text(s.title, style: TextStyle(color: theme.colorScheme.onSurface)));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedService = val);
                  },
                ),
              ),
            ),
          ),
          SliverFillRemaining(
            child: assignmentsValue.when(
              data: (allAssignments) {
                return attendanceValue.when(
                  data: (attendance) {
                     return myTeamsValue.when(
                        data: (myTeams) {
                           // 1. Filter Assignments based on User's Teams
                           final allowedTeamIds = myTeams.map((t) => t.id).toSet();
                           final assignments = allAssignments.where((a) => allowedTeamIds.contains(a.teamId)).toList();

                           if (assignments.isEmpty) {
                             return Center(child: Text('No volunteers scheduled for your teams', style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.7))));
                           }
                           
                           // 2. Group by Team
                           final grouped = groupBy(assignments, (s) => (s.teamName.isNotEmpty ? s.teamName : 'Unknown Team'));
                           final sortedKeys = grouped.keys.toList()..sort();
                           
                           final presentCount = attendance.where((r) => assignments.any((a) => a.memberId == r.memberId)).length;
                           final totalCount = assignments.length;
                           
                           return Column(
                             children: [
                               Padding(
                                 padding: const EdgeInsets.symmetric(horizontal: 16),
                                 child: Row(
                                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                   children: [
                                     Text('Volunteers: $totalCount', style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface)),
                                     Text('Present: $presentCount', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.accentGreen)),
                                   ],
                                 ),
                               ),
                               Divider(height: 32, color: theme.dividerColor),
                               Expanded(
                                 child: ListView.builder(
                                   padding: const EdgeInsets.only(bottom: 32),
                                   itemCount: sortedKeys.length,
                                   itemBuilder: (context, groupIndex) {
                                      final teamName = sortedKeys[groupIndex];
                                      final teamAssignments = grouped[teamName]!;
                                      
                                      return Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          // Team Header
                                          Padding(
                                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: AppTheme.primaryOrange.withValues(alpha: 0.1),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                (teamName.isEmpty ? 'Unknown Team' : teamName).toUpperCase(),
                                                style: TextStyle(
                                                  color: AppTheme.primaryOrange,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 12,
                                                  letterSpacing: 1.0,
                                                ),
                                              ),
                                            ),
                                          ),
                                          // Assignments in this team
                                           ...teamAssignments.map((assignment) {
                                             final isPresent = attendance.any((r) => r.memberId == assignment.memberId);
                                             final record = isPresent ? attendance.firstWhere((r) => r.memberId == assignment.memberId) : null;
                                             final isCheckedIn = record != null;
                                             final isCheckedOut = record?.checkOutTime != null;
                                             
                                             return Padding(
                                               padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                               child: GlassContainer(
                                                 opacity: isDark ? 0.05 : 0.02,
                                                 padding: EdgeInsets.zero,
                                                 child: ListTile(
                                                   contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                                   leading: CircleAvatar(
                                                     backgroundColor: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                                                     child: Text(assignment.memberName.isNotEmpty ? assignment.memberName[0] : '?', style: TextStyle(color: theme.colorScheme.onSurface)),
                                                   ),
                                                   title: Text(assignment.memberName, style: TextStyle(color: theme.colorScheme.onSurface, fontWeight: FontWeight.bold)),
                                                   subtitle: Column(
                                                     crossAxisAlignment: CrossAxisAlignment.start,
                                                     children: [
                                                       Text(assignment.role, style: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.7))),
                                                       if (isCheckedIn) ...[
                                                         const SizedBox(height: 4),
                                                         Row(
                                                           children: [
                                                             const Icon(Icons.login, size: 12, color: AppTheme.accentGreen),
                                                             const SizedBox(width: 4),
                                                             Text(TimeOfDay.fromDateTime(record.checkInTime).format(context), style: const TextStyle(fontSize: 12, color: AppTheme.accentGreen)),
                                                             if (isCheckedOut) ...[
                                                               const SizedBox(width: 8),
                                                               const Icon(Icons.logout, size: 12, color: AppTheme.primaryOrange),
                                                               const SizedBox(width: 4),
                                                               Text(TimeOfDay.fromDateTime(record.checkOutTime!).format(context), style: const TextStyle(fontSize: 12, color: AppTheme.primaryOrange)),
                                                               if (record.isAutoCheckout)
                                                                 Container(
                                                                   margin: const EdgeInsets.only(left: 4),
                                                                   padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                                                   decoration: BoxDecoration(
                                                                     color: theme.colorScheme.error.withValues(alpha: 0.1),
                                                                     borderRadius: BorderRadius.circular(4),
                                                                   ),
                                                                   child: Text('Auto', style: TextStyle(fontSize: 10, color: theme.colorScheme.error)),
                                                                 ),
                                                             ],
                                                           ],
                                                         ),
                                                       ],
                                                     ],
                                                   ),
                                                   trailing: isCheckedOut
                                                       ? IconButton(
                                                           icon: const Icon(Icons.undo, size: 20),
                                                           color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                                                           tooltip: 'Reset Attendance',
                                                           onPressed: !isCheckInActive ? null : () async {
                                                             await ref.read(attendanceRepositoryProvider).removeCheckIn(_selectedService.id, assignment.memberId);
                                                             ref.invalidate(attendanceProvider(_selectedService.id));
                                                           },
                                                         )
                                                       : ElevatedButton(
                                                           style: ElevatedButton.styleFrom(
                                                             backgroundColor: !isCheckInActive 
                                                                 ? theme.disabledColor 
                                                                 : (isCheckedIn ? AppTheme.primaryOrange : AppTheme.accentGreen),
                                                             foregroundColor: !isCheckInActive 
                                                                 ? theme.colorScheme.onSurface.withValues(alpha: 0.5) 
                                                                 : AppTheme.black,
                                                             padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                                             minimumSize: Size.zero,
                                                           ),
                                                           onPressed: !isCheckInActive ? null : () async {
                                                             if (!isCheckedIn) {
                                                               final newRecord = AttendanceRecord(
                                                                 id: const Uuid().v4(),
                                                                 serviceId: _selectedService.id,
                                                                 memberId: assignment.memberId,
                                                                 checkInTime: DateTime.now(),
                                                               );
                                                               await ref.read(attendanceRepositoryProvider).checkIn(newRecord);
                                                             } else {
                                                               await ref.read(attendanceRepositoryProvider).checkOut(_selectedService.id, assignment.memberId);
                                                             }
                                                             ref.invalidate(attendanceProvider(_selectedService.id));
                                                           },
                                                           child: Text(isCheckedIn ? 'Check Out' : 'Check In', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                                         ),
                                                 ),
                                               ),
                                             );
                                          }),
                                          const SizedBox(height: 8),
                                        ],
                                      );
                                   },
                                 ),
                               ),
                             ],
                           );
                        },
                        loading: () => const Center(child: CircularProgressIndicator()),
                        error: (e, st) => Center(child: Text('Error: $e', style: TextStyle(color: theme.colorScheme.error))),
                     );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, st) => Center(child: Text('Error: $e', style: TextStyle(color: theme.colorScheme.error))),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, st) => Center(child: Text('Error: $e', style: TextStyle(color: theme.colorScheme.error))),
            ),
          ),
        ],
      ),
      );
  }
}


