import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/location.dart';
import '../services/route_provider.dart';
import '../widgets/location_card.dart';
import '../widgets/route_timeline.dart';
import '../widgets/add_location_dialog.dart';
import '../widgets/google_map_widget.dart';
import '../utils/constants.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _homePromptShown = false;

  @override
  void initState() {
    super.initState();
    // 3 Tabs: Map, Stops List, Directions
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _showHomeChoiceDialog(BuildContext context) async {
    final provider = Provider.of<RouteProvider>(context, listen: false);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          icon: const Icon(Icons.home_outlined, size: 40, color: AppColors.homeMarker),
          title: const Text('Set Home Location'),
          content: const Text(
            'To start optimizing routes, please set your starting home location.',
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.center,
          actionsOverflowButtonSpacing: 8,
          actions: [
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(220, 44),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              icon: const Icon(Icons.gps_fixed),
              label: const Text('Use Current Location'),
              onPressed: () async {
                Navigator.of(dialogContext).pop(); // Close choice dialog
                
                // Show loading indicator
                showDialog<void>(
                  context: context,
                  barrierDismissible: false,
                  builder: (loadingContext) => const Center(
                    child: CircularProgressIndicator(),
                  ),
                );

                final success = await provider.setHomeToCurrentLocation();
                
                if (mounted) {
                  Navigator.of(context).pop(); // Close loading indicator
                  ScaffoldMessenger.of(context).clearSnackBars();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(success ? 'Home updated from current location.' : 'Unable to get current location.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                  if (!success) {
                    // Reopen search dialog on failure so they can type it
                    _showAddLocationDialog(context, isSettingHome: true);
                  }
                }
              },
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(220, 44),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              icon: const Icon(Icons.search),
              label: const Text('Type & Search Address'),
              onPressed: () {
                Navigator.of(dialogContext).pop(); // Close choice dialog
                _showAddLocationDialog(context, isSettingHome: true);
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _showAddLocationDialog(BuildContext context, {bool isSettingHome = false}) async {
    final result = await showDialog<Location>(
      context: context,
      builder: (context) => AddLocationDialog(isSettingHome: isSettingHome),
    );

    if (result != null && mounted) {
      final provider = Provider.of<RouteProvider>(context, listen: false);
      if (isSettingHome) {
        await provider.updateHome(result);
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Home location updated successfully!'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        await provider.addStop(result);
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('"${result.name}" added to route stops.'),
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Optimize',
              onPressed: () => provider.optimizeRoute(),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ShaderMask(
              shaderCallback: (bounds) => AppColors.primaryGradient.createShader(bounds),
              child: const Icon(Icons.alt_route, size: 28, color: Colors.white),
            ),
            const SizedBox(width: AppSpacing.sm),
            const Text('RouteWise'),
          ],
        ),
        actions: [
          // Theme Toggle
          Consumer<RouteProvider>(
            builder: (context, provider, child) => IconButton(
              icon: Icon(
                provider.isDarkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              ),
              tooltip: provider.isDarkMode ? 'Light Mode' : 'Dark Mode',
              onPressed: () => provider.toggleTheme(),
            ),
          ),
          
          // Overflow Menu
          PopupMenuButton<String>(
            onSelected: (value) {
              final provider = Provider.of<RouteProvider>(context, listen: false);
              if (value == 'clear') {
                provider.clearStops();
              } else if (value == 'home') {
                _showAddLocationDialog(context, isSettingHome: true);
              }
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
              const PopupMenuItem<String>(
                value: 'home',
                child: Row(
                  children: [
                    Icon(Icons.home_outlined, size: 20),
                    SizedBox(width: 8),
                    Text('Edit Home Location'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem<String>(
                value: 'clear',
                child: Row(
                  children: [
                    Icon(Icons.delete_sweep_outlined, color: Colors.redAccent, size: 20),
                    SizedBox(width: 8),
                    Text('Clear Stops', style: TextStyle(color: Colors.redAccent)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Consumer<RouteProvider>(
        builder: (context, provider, child) {
          if (provider.isInitialized && !_homePromptShown && provider.home.id == 'unset_home') {
            _homePromptShown = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _showHomeChoiceDialog(context);
              }
            });
          }

          final activeRoute = provider.activeRoute;
          final home = provider.home;
          final isOptimized = provider.isOptimized;
          final totalDistance = provider.routePolylines.isNotEmpty ? provider.routeDistanceKm : provider.totalDistance;
          final totalTime = provider.routePolylines.isNotEmpty ? provider.routeDuration : null;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Dashboard Metrics Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? [AppColors.surfaceDark, const Color(0xFF1E293B)]
                          : [Colors.white, const Color(0xFFF1F5F9)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                    border: Border.all(
                      color: isDark ? AppColors.borderDark : AppColors.borderLight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: Column(
                    children: [
                      // Home Base indicator row
                      Row(
                        children: [
                          const Icon(Icons.home, color: AppColors.homeMarker, size: 18),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Home: ${home.name}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                icon: const Icon(Icons.gps_fixed, size: 14, color: AppColors.primary),
                                label: const Text('Use Current', style: TextStyle(fontSize: 12, color: AppColors.primary)),
                                onPressed: () async {
                                  // Show loading indicator
                                  showDialog<void>(
                                    context: context,
                                    barrierDismissible: false,
                                    builder: (context) => const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  );

                                  final provider = Provider.of<RouteProvider>(context, listen: false);
                                  final success = await provider.setHomeToCurrentLocation();
                                  
                                  if (mounted) {
                                    Navigator.of(context).pop(); // Close loading indicator
                                    ScaffoldMessenger.of(context).clearSnackBars();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(success ? 'Home updated from current location.' : 'Unable to get current location.'),
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  }
                                },
                              ),
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                icon: const Icon(Icons.edit, size: 14, color: AppColors.primary),
                                label: const Text('Change', style: TextStyle(fontSize: 12, color: AppColors.primary)),
                                onPressed: () => _showAddLocationDialog(context, isSettingHome: true),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Divider(height: AppSpacing.md),

                      // Metrics layout
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildMetric(
                            context,
                            title: 'STOPS',
                            value: '${activeRoute.length}',
                            icon: Icons.location_on_outlined,
                            color: AppColors.secondary,
                          ),
                          _buildMetric(
                            context,
                            title: 'ROAD DISTANCE',
                            value: '${totalDistance.toStringAsFixed(1)} km',
                            icon: Icons.directions_car_outlined,
                            color: AppColors.primary,
                          ),
                          _buildMetric(
                            context,
                            title: 'TRAVEL TIME',
                            value: totalTime != null ? _formatDuration(totalTime) : _formatEstTime(totalDistance),
                            icon: Icons.speed_outlined,
                            color: AppColors.accent,
                          ),
                        ],
                      ),

                      // Optimization button/banner
                      if (activeRoute.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        if (!isOptimized)
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
                              ),
                            ).copyWith(
                              elevation: WidgetStateProperty.all(0),
                            ),
                            icon: const SizedBox.shrink(),
                            label: Ink(
                              decoration: BoxDecoration(
                                gradient: AppColors.primaryGradient,
                                borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
                              ),
                              child: Container(
                                alignment: Alignment.center,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.auto_awesome, color: Colors.white),
                                    SizedBox(width: 8),
                                    Text(
                                      'Optimize Route Sequence',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            onPressed: () {
                              provider.optimizeRoute();
                              ScaffoldMessenger.of(context).clearSnackBars();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Route optimized! Home-to-Home route created.'),
                                  behavior: SnackBarBehavior.floating,
                                  backgroundColor: AppColors.visited,
                                ),
                              );
                            },
                          )
                        else
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.verified, color: AppColors.visited, size: 16),
                              const SizedBox(width: 6),
                              Text(
                                'Sequence Optimized (Shortest Loop)',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppColors.visited,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ],
                  ),
                ),
              ),

              // TabBar Navigation
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : Colors.black.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    labelColor: Colors.white,
                    unselectedLabelColor: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    tabs: const [
                      Tab(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.map_outlined, size: 16), SizedBox(width: 6), Text('Map')])),
                      Tab(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.format_list_bulleted, size: 16), SizedBox(width: 6), Text('Stops')])),
                      Tab(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.timeline, size: 16), SizedBox(width: 6), Text('Timeline')])),
                    ],
                  ),
                ),
              ),

              // Tab contents
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    // Tab 1: Map Visualizer
                    _buildMapTab(context, home, activeRoute, isDark),

                    // Tab 2: Stops List (Reorderable)
                    _buildStopsTab(context, activeRoute, provider),

                    // Tab 3: Route Timeline
                    _buildTimelineTab(context, home, activeRoute),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddLocationDialog(context),
        tooltip: 'Add Stop',
        child: const Icon(Icons.add_location_alt),
      ),
    );
  }

  Widget _buildMetric(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 6),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          title,
          style: TextStyle(
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            fontSize: 10,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  String _formatEstTime(double distanceKm) {
    if (distanceKm == 0) return '0m';
    // Assume average transit speed of 40 km/h
    final totalHours = distanceKm / 40.0;
    final totalMinutes = (totalHours * 60).round();

    if (totalMinutes < 60) {
      return '${totalMinutes}m';
    } else {
      final hours = totalMinutes ~/ 60;
      final mins = totalMinutes % 60;
      return mins > 0 ? '${hours}h ${mins}m' : '${hours}h';
    }
  }

  String _formatDuration(Duration duration) {
    if (duration.inMinutes < 60) {
      return '${duration.inMinutes}m';
    }
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    return minutes > 0 ? '${hours}h ${minutes}m' : '${hours}h';
  }

  Widget _buildMapTab(
    BuildContext context,
    Location home,
    List<Location> activeRoute,
    bool isDark,
  ) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        clipBehavior: Clip.hardEdge,
            child: Stack(
          children: [
            // Google Maps Visualizer
            Positioned.fill(
              child: const GoogleMapWidget(),
            ),
            
            // Map Metadata Badge
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: (isDark ? AppColors.bgDark : Colors.white).withOpacity(0.9),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.explore_outlined, size: 14, color: AppColors.secondary),
                    SizedBox(width: 6),
                    Text(
                      'Route Topology Map',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Legend Indicator
            Positioned(
              bottom: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (isDark ? AppColors.bgDark : Colors.white).withOpacity(0.9),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildLegendItem(context, label: 'Home Base', color: AppColors.homeMarker),
                    const SizedBox(height: 4),
                    _buildLegendItem(context, label: 'Pending Stop', color: AppColors.primary),
                    const SizedBox(height: 4),
                    _buildLegendItem(context, label: 'Visited Stop', color: AppColors.visited),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(BuildContext context, {required String label, required Color color}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 10)),
      ],
    );
  }

  Widget _buildStopsTab(
    BuildContext context,
    List<Location> activeRoute,
    RouteProvider provider,
  ) {
    if (activeRoute.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.add_location_outlined,
                size: 64,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.textSecondaryDark.withOpacity(0.3)
                    : AppColors.textSecondaryLight.withOpacity(0.3),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'No stops in this route.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Add stops using the button below or edit home from the top-right menu.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: ReorderableListView.builder(
        itemCount: activeRoute.length,
        header: const Padding(
          padding: EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Row(
            children: [
              Icon(Icons.info_outline, size: 14, color: Colors.grey),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Drag and drop stops to reorder, or click Optimize above.',
                  style: TextStyle(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic),
                ),
              ),
            ],
          ),
        ),
        itemBuilder: (context, index) {
          final location = activeRoute[index];
          return LocationCard(
            cardKey: ValueKey(location.id),
            location: location,
            index: index,
            onDelete: () => provider.removeStop(location.id),
            onToggleVisited: () => provider.toggleVisited(location.id),
          );
        },
        onReorder: (oldIndex, newIndex) => provider.reorderStops(oldIndex, newIndex),
      ),
    );
  }

  Widget _buildTimelineTab(
    BuildContext context,
    Location home,
    List<Location> activeRoute,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: SingleChildScrollView(
        child: RouteTimeline(
          home: home,
          optimizedRoute: activeRoute,
        ),
      ),
    );
  }
}
