import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../services/domain/service_event.dart';
import '../../services/data/services_repository.dart';
import '../../../theme/app_theme.dart';
import '../../../common_widgets/glass_container.dart';

class CreateServiceScreen extends ConsumerStatefulWidget {
  final ServiceEvent? serviceToEdit;

  const CreateServiceScreen({super.key, this.serviceToEdit});

  @override
  ConsumerState<CreateServiceScreen> createState() => _CreateServiceScreenState();
}

class _CreateServiceScreenState extends ConsumerState<CreateServiceScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;

  @override
  void initState() {
    super.initState();
    final service = widget.serviceToEdit;
    if (service != null) {
      _titleController = TextEditingController(text: service.title);
      _descriptionController = TextEditingController(text: service.description ?? '');
      _selectedDate = service.dateTime;
      _selectedTime = TimeOfDay.fromDateTime(service.dateTime);
    } else {
       _titleController = TextEditingController();
       _descriptionController = TextEditingController();
       _selectedDate = DateTime.now().add(const Duration(days: 1));
       _selectedTime = const TimeOfDay(hour: 9, minute: 0);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_formKey.currentState!.validate()) {
      final dateTime = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

      final router = GoRouter.of(context);
      
      if (widget.serviceToEdit != null) {
        // Update existing
        final updatedService = widget.serviceToEdit!.copyWith(
          title: _titleController.text,
          dateTime: dateTime,
          description: _descriptionController.text.isNotEmpty ? _descriptionController.text : null,
        );
        await ref.read(servicesRepositoryProvider).updateService(updatedService);
      } else {
        // Create new
        final newService = ServiceEvent(
          id: const Uuid().v4(),
          title: _titleController.text,
          dateTime: dateTime,
          description: _descriptionController.text.isNotEmpty ? _descriptionController.text : null,
        );
        await ref.read(servicesRepositoryProvider).createService(newService);
      }
      
      // Invalidate list provider to refresh
      ref.invalidate(upcomingServicesProvider);
      
      if (mounted) {
        router.pop();
      }
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.serviceToEdit != null;
    return Scaffold(
      extendBodyBehindAppBar: true, 
      body: Container(
        decoration: AppTheme.getBackgroundDecoration(context),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              title: Text(isEditing ? 'Edit Service' : 'New Service', style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold)),
              centerTitle: true,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              pinned: true,
              iconTheme: IconThemeData(color: Theme.of(context).colorScheme.onSurface),
              flexibleSpace: Container(
                 decoration: AppTheme.getBackgroundDecoration(context),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                child: GlassContainer(
                  opacity: 0.1,
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _titleController,
                          style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                          decoration: InputDecoration(
                            labelText: 'Service Title',
                            labelStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
                              borderRadius: BorderRadius.circular(12),
                            ),
                             focusedBorder: OutlineInputBorder(
                              borderSide: const BorderSide(color: AppTheme.primaryOrange),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            
                          ),
                          validator: (value) =>
                              (value == null || value.isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: _pickDate,
                                child: InputDecorator(
                                  decoration: InputDecoration(
                                    labelText: 'Date',
                                    labelStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                                    enabledBorder: OutlineInputBorder(
                                      borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: Text(
                                    DateFormat.yMMMd().format(_selectedDate),
                                    style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: InkWell(
                                onTap: _pickTime,
                                child: InputDecorator(
                                  decoration: InputDecoration(
                                    labelText: 'Time',
                                     labelStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                                    enabledBorder: OutlineInputBorder(
                                      borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: Text(
                                    _selectedTime.format(context),
                                    style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _descriptionController,
                          style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                          decoration: InputDecoration(
                            labelText: 'Description (Optional)',
                             labelStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: const BorderSide(color: AppTheme.primaryOrange),
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          maxLines: 3,
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _submit,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              backgroundColor: AppTheme.primaryOrange,
                              foregroundColor: AppTheme.black,
                            ),
                            child: Text(isEditing ? 'Save Changes' : 'Create Service'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
             SliverPadding(padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 20)),
          ],
        ),
      ),
    );
  }
}
