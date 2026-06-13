import 'package:flutter/material.dart';
import '../models/destination.dart';
import '../utils/constants.dart';

class DestinationCard extends StatelessWidget {
  final Destination destination;
  final int index;
  final VoidCallback onDelete;
  final VoidCallback onToggleVisited;
  final Key cardKey;

  const DestinationCard({
    required this.destination,
    required this.index,
    required this.onDelete,
    required this.onToggleVisited,
    required this.cardKey,
  }) : super(key: cardKey);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Set colors depending on destination type
    Color markerColor = AppColors.primary;
    IconData markerIcon = Icons.location_on_outlined;

    if (destination.isHome) {
      markerColor = AppColors.homeMarker;
      markerIcon = Icons.home_outlined;
    } else if (destination.isVisited) {
      markerColor = AppColors.visited;
      markerIcon = Icons.check_circle_outlined;
    } else {
      markerColor = AppColors.pending;
      markerIcon = Icons.schedule_outlined;
    }

    return Card(
      key: ValueKey(destination.id),
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        onTap: destination.isHome ? null : onToggleVisited,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              // Reorder handle (for reorderable lists)
              if (!destination.isHome)
                const Padding(
                  padding: EdgeInsets.only(right: AppSpacing.sm),
                  child: Icon(
                    Icons.drag_indicator,
                    color: Colors.grey,
                  ),
                ),

              // Status Icon / Stop Number
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: markerColor.withOpacity(isDark ? 0.15 : 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  markerIcon,
                  color: markerColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.md),

              // Destination Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            destination.name,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              decoration: destination.isVisited
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: destination.isVisited
                                  ? (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight)
                                  : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (destination.isHome)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.homeMarker.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'HOME BASE',
                              style: TextStyle(
                                color: AppColors.homeMarker,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${destination.latitude.toStringAsFixed(4)}, ${destination.longitude.toStringAsFixed(4)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              // Actions
              if (!destination.isHome) ...[
                IconButton(
                  icon: Icon(
                    destination.isVisited
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: destination.isVisited ? AppColors.visited : Colors.grey,
                  ),
                  tooltip: destination.isVisited ? 'Mark Pending' : 'Mark Visited',
                  onPressed: onToggleVisited,
                ),
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.redAccent,
                  ),
                  tooltip: 'Delete Stop',
                  onPressed: onDelete,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
