
import 'package:flutter/material.dart';
import '../features/authentication/domain/app_user.dart'; // Or wherever TeamMember/AppUser is defined
import '../theme/app_theme.dart';
import 'glass_container.dart';

/// A reusable dialog for selecting an item from a list.
/// Features:
/// - Search bar
/// - Alphabetical sorting
/// - Customizable title and display
class SearchableSelectionDialog<T> extends StatefulWidget {
  final List<T> items;
  final String title;
  final String Function(T) getName;
  final String Function(T)? getSubtitle;
  final Function(T) onSelected;

  const SearchableSelectionDialog({
    super.key,
    required this.items,
    required this.onSelected,
    required this.getName,
    this.title = 'Select Item',
    this.getSubtitle,
  });

  @override
  State<SearchableSelectionDialog<T>> createState() => _SearchableSelectionDialogState<T>();
}

class _SearchableSelectionDialogState<T> extends State<SearchableSelectionDialog<T>> {
  final TextEditingController _searchController = TextEditingController();
  List<T> _filteredItems = [];

  @override
  void initState() {
    super.initState();
    _filteredItems = List.from(widget.items);
    _sortItems();
    
    _searchController.addListener(_filterItems);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _sortItems() {
    _filteredItems.sort((a, b) {
      return widget.getName(a).toLowerCase().compareTo(widget.getName(b).toLowerCase());
    });
  }

  void _filterItems() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredItems = List.from(widget.items);
      } else {
        _filteredItems = widget.items.where((item) {
          final name = widget.getName(item).toLowerCase();
          final subtitle = widget.getSubtitle?.call(item).toLowerCase() ?? '';
          return name.contains(query) || subtitle.contains(query);
        }).toList();
      }
      _sortItems();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
       backgroundColor: Colors.transparent,
       insetPadding: const EdgeInsets.all(24),
       child: GlassContainer(
         borderRadius: BorderRadius.circular(28),
         padding: const EdgeInsets.all(24),
         child: Column(
           mainAxisSize: MainAxisSize.min,
           crossAxisAlignment: CrossAxisAlignment.start,
           children: [
             // Header
             Text(
               widget.title, 
               style: Theme.of(context).textTheme.titleLarge?.copyWith(
                 color: Theme.of(context).colorScheme.onSurface, 
                 fontWeight: FontWeight.bold
               )
             ),
             const SizedBox(height: 16),
             
             // Search Bar
             TextField(
               controller: _searchController,
               style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
               decoration: InputDecoration(
                 hintText: 'Search...',
                 hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                 prefixIcon: Icon(Icons.search, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                 filled: true,
                 fillColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.05),
                 border: OutlineInputBorder(
                   borderRadius: BorderRadius.circular(12),
                   borderSide: BorderSide.none,
                 ),
                 contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
               ),
             ),
             const SizedBox(height: 16),
             
             // List
             Flexible(
               child: Container(
                 constraints: BoxConstraints(
                   maxHeight: MediaQuery.of(context).size.height * 0.5, // Max half screen height
                 ),
                 child: _filteredItems.isEmpty 
                   ? Center(
                       child: Padding(
                         padding: const EdgeInsets.all(16.0),
                         child: Text(
                           'No result found', 
                           style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5))
                         ),
                       )
                     )
                   : ListView.separated(
                       shrinkWrap: true,
                       itemCount: _filteredItems.length,
                       separatorBuilder: (context, index) => Divider(
                         height: 1, 
                         color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.1)
                       ),
                       itemBuilder: (context, index) {
                         final item = _filteredItems[index];
                         return ListTile(
                           contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                           title: Text(
                             widget.getName(item),
                             style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontWeight: FontWeight.bold),
                           ),
                           subtitle: widget.getSubtitle != null 
                             ? Text(
                                 widget.getSubtitle!(item),
                                 style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
                               )
                             : null,
                           onTap: () {
                             widget.onSelected(item);
                             Navigator.pop(context);
                           },
                         );
                       },
                     ),
               ),
             ),
             
             const SizedBox(height: 16),
             Align(
               alignment: Alignment.centerRight,
               child: TextButton(
                 onPressed: () => Navigator.pop(context),
                 child: Text('Cancel', style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6))),
               ),
             ),
           ],
         ),
       ),
    );
  }
}

/// A widget that looks like a dropdown but triggers the SearchableSelectionDialog.
class SearchableDropdown<T> extends StatelessWidget {
  final T? value;
  final List<T> items;
  final String label;
  final String hint;
  final String Function(T) getName;
  final String Function(T)? getSubtitle;
  final Function(T) onChanged;
  final bool enabled;

  const SearchableDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.getName,
    this.label = 'Select Item',
    this.hint = 'Select',
    this.getSubtitle,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? () {
        showDialog(
          context: context,
          builder: (context) => SearchableSelectionDialog<T>(
            items: items,
            title: label,
            getName: getName,
            getSubtitle: getSubtitle,
            onSelected: onChanged,
          ),
        );
      } : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label.isNotEmpty) ...[
            Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7), fontSize: 12)),
             const SizedBox(height: 8),
          ],
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 0),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.24))),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    value != null ? getName(value as T) : hint,
                    style: TextStyle(
                      color: value != null 
                          ? Theme.of(context).colorScheme.onSurface 
                          : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3), // Hint color
                      fontSize: 16,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(Icons.arrow_drop_down, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
