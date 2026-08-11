import 'package:flutter/material.dart';
import 'package:dashboard_pasien/models/patient.dart';

/// Search field + filter chips for queue status.
class FilterChips extends StatefulWidget {
  final QueueStatus? selectedFilter;
  final ValueChanged<QueueStatus?>? onFilterChanged;
  final String searchQuery;
  final ValueChanged<String>? onSearchChanged;

  const FilterChips({
    super.key,
    required this.selectedFilter,
    this.onFilterChanged,
    required this.searchQuery,
    this.onSearchChanged,
  });

  @override
  State<FilterChips> createState() => _FilterChipsState();
}

class _FilterChipsState extends State<FilterChips> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.searchQuery);
  }

  @override
  void didUpdateWidget(covariant FilterChips oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.searchQuery != widget.searchQuery &&
        _controller.text != widget.searchQuery) {
      _controller.text = widget.searchQuery;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const statuses = [
      (QueueStatus.waiting, 'Menunggu'),
      (QueueStatus.called, 'Dipanggil'),
      (QueueStatus.served, 'Dilayani'),
      (QueueStatus.cancelled, 'Batal'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _controller,
          decoration: InputDecoration(
            hintText: 'Cari nama, no HP, atau nomor antrian',
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            filled: true,
            fillColor: scheme.surfaceContainerHighest,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
          onChanged: widget.onSearchChanged,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilterChip(
              label: const Text('Semua'),
              selected: widget.selectedFilter == null,
              onSelected: (_) => widget.onFilterChanged?.call(null),
            ),
            for (final (status, label) in statuses)
              FilterChip(
                label: Text(label),
                selected: widget.selectedFilter == status,
                onSelected: (_) => widget.onFilterChanged?.call(status),
              ),
          ],
        ),
      ],
    );
  }
}
