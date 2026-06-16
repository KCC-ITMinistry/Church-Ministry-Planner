import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../theme/app_theme.dart';
import '../../../common_widgets/glass_container.dart';
import 'package:go_router/go_router.dart';
import '../../authentication/data/auth_repository.dart';
import '../../authentication/domain/app_user.dart';
import 'members_controller.dart';
import 'edit_member_dialog.dart';

class MembersScreen extends ConsumerStatefulWidget {
  const MembersScreen({super.key});

  @override
  ConsumerState<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends ConsumerState<MembersScreen> {
  final TextEditingController _searchController = TextEditingController();
  AppRole? _selectedRole;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final membersAsync = ref.watch(membersListProvider);
    ref.watch(authStateChangesProvider); // Use the provider to rebuild when auth changes
    final currentUser = ref.watch(authRepositoryProvider).currentUser;
    final theme = Theme.of(context);
    
    return Container(
      decoration: AppTheme.getBackgroundDecoration(context),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        resizeToAvoidBottomInset: true,
        extendBodyBehindAppBar: true,
        body: membersAsync.when(
          data: (members) {
            
            // Filter Logic
            final filteredMembers = members.where((member) {
              // 1. Hide IT Admins from non-IT Admins
              if (member.role == AppRole.itAdmin && currentUser?.role != AppRole.itAdmin) {
                return false;
              }
              
              // 2. Role Filter
              if (_selectedRole != null && member.role != _selectedRole) {
                return false;
              }
              
              // 3. Search Filter
              if (_searchController.text.isNotEmpty) {
                final query = _searchController.text.toLowerCase();
                return member.name.toLowerCase().contains(query) || 
                       member.email.toLowerCase().contains(query);
              }
              
              return true;
            }).toList();

            return RefreshIndicator(
              onRefresh: () async {
                 return ref.refresh(membersListProvider.future);
              },
              color: AppTheme.primaryOrange,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverAppBar(
                    title: Text('Members Management', style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
                    backgroundColor: Colors.transparent, 
                    surfaceTintColor: Colors.transparent,
                    elevation: 0,
                    pinned: true,
                    iconTheme: IconThemeData(color: Theme.of(context).colorScheme.onSurface),
                    flexibleSpace: Container(
                       decoration: AppTheme.getBackgroundDecoration(context),
                    ),
                  ),
                  
                  // Search and Filter Header
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Column(
                        children: [
                          // Search Bar
                          GlassContainer(
                            opacity: 0.1,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: TextField(
                              controller: _searchController,
                              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                              decoration: InputDecoration(
                                hintText: 'Search members...',
                                hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                                border: InputBorder.none,
                                icon: Icon(Icons.search, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                                suffixIcon: _searchController.text.isNotEmpty 
                                  ? IconButton(
                                      icon: Icon(Icons.clear, color: Theme.of(context).colorScheme.onSurface),
                                      onPressed: () => setState(() => _searchController.clear()),
                                    )
                                  : null,
                              ),
                              onChanged: (val) => setState(() {}),
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Role Filters
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                FilterChip(
                                  label: const Text('All'),
                                  selected: _selectedRole == null,
                                  onSelected: (selected) => setState(() => _selectedRole = null),
                                  backgroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1),
                                  selectedColor: AppTheme.primaryOrange,
                                  labelStyle: TextStyle(color: _selectedRole == null ? AppTheme.black : Theme.of(context).colorScheme.onSurface),
                                  checkmarkColor: AppTheme.black,
                                ),
                                const SizedBox(width: 8),
                                ...AppRole.values.where((r) {
                                  // Hide IT Admin filter if user is not IT Admin
                                  return r != AppRole.itAdmin || currentUser?.role == AppRole.itAdmin;
                                }).map((role) {
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: FilterChip(
                                      label: Text(
                                        role == AppRole.volunteer ? 'VOLUNTEER' : 
                                        role == AppRole.coLeader ? 'CO-LEADER' : 
                                        role == AppRole.keyLeader ? 'KEY LEADER' :
                                        role == AppRole.impactLeader ? 'IMPACT LEADER' :
                                        role.name.toUpperCase()
                                      ),
                                      selected: _selectedRole == role,
                                      onSelected: (selected) => setState(() => _selectedRole = selected ? role : null),
                                      backgroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1),
                                      selectedColor: AppTheme.primaryOrange,
                                      labelStyle: TextStyle(
                                        color: _selectedRole == role ? AppTheme.black : Theme.of(context).colorScheme.onSurface
                                      ),
                                      checkmarkColor: AppTheme.black,
                                    ),
                                  );
                                }).toList(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SliverSafeArea(
                    top: false,
                    bottom: true,
                    sliver: SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final member = filteredMembers[index];
                            final isDark = theme.brightness == Brightness.dark;
                            
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: GlassContainer(
                                opacity: isDark ? 0.12 : 0.05,
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: _getRoleColor(member.role),
                                    child: Text(
                                      member.name.isNotEmpty ? member.name[0].toUpperCase() : '?',
                                      style: const TextStyle(color: AppTheme.white, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  title: Text(member.name, style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
                                  subtitle: Text(member.email, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7))),
                                  trailing: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                       color: _getRoleColor(member.role).withValues(alpha: 0.2),
                                       borderRadius: BorderRadius.circular(12),
                                       border: Border.all(color: _getRoleColor(member.role)),
                                    ),
                                    child: Text(
                                      member.role == AppRole.volunteer ? 'VOLUNTEER' : 
                                      member.role == AppRole.coLeader ? 'CO-LEADER' : 
                                      member.role == AppRole.keyLeader ? 'KEY LEADER' :
                                      member.role == AppRole.impactLeader ? 'IMPACT LEADER' :
                                      member.role.name.toUpperCase(),
                                      style: TextStyle(color: _getRoleColor(member.role), fontSize: 10, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  onTap: () {
                                     showDialog(
                                       context: context,
                                       builder: (_) => EditMemberDialog(member: member),
                                     );
                                  },
                                ),
                              ),
                            );
                          },
                          childCount: filteredMembers.length,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(child: Text('Error: $err', style: TextStyle(color: Theme.of(context).colorScheme.onSurface))),
        ),
        floatingActionButton: ref.watch(authRepositoryProvider).currentUser?.role == AppRole.itAdmin
            ? FloatingActionButton(
                backgroundColor: AppTheme.primaryOrange,
                foregroundColor: AppTheme.black,
                onPressed: () => context.push('/members/create'),
                child: const Icon(Icons.add),
              )
            : null,
      ),
    );
  }

  Color _getRoleColor(AppRole role) {
    switch (role) {
      case AppRole.itAdmin:
        return Colors.purpleAccent; 
      case AppRole.admin:
        return AppTheme.errorRed; // Using errorRed as admin color for consistency with badges/alerts
      case AppRole.keyLeader:
        return AppTheme.primaryOrange;
      case AppRole.impactLeader:
        return Colors.deepOrangeAccent; // Distinct from Key Leader
      case AppRole.coLeader:
        return AppTheme.accentBlue; // Using blue for Co-Leader
      case AppRole.volunteer:
        return AppTheme.accentGreen;
    }
  }
}
