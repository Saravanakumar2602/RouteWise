import 'package:flutter/material.dart';
import '../models/destination.dart';
import '../services/location_service.dart';
import '../utils/constants.dart';

class AddDestinationDialog extends StatefulWidget {
  final bool isSettingHome;

  const AddDestinationDialog({this.isSettingHome = false, super.key});

  @override
  State<AddDestinationDialog> createState() => _AddDestinationDialogState();
}

class _AddDestinationDialogState extends State<AddDestinationDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _latController = TextEditingController();
  final _lonController = TextEditingController();

  bool _isAdvanced = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _latController.dispose();
    _lonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      Destination result;
      final String name = _nameController.text.trim();

      if (_isAdvanced) {
        final double lat = double.parse(_latController.text.trim());
        final double lon = double.parse(_lonController.text.trim());
        result = Destination(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          name: name,
          latitude: lat,
          longitude: lon,
          isHome: widget.isSettingHome,
        );
      } else {
        // Use geocoding service which maps standard locations or creates nearby offsets
        result = await LocationService.geocodeAddress(name, isHome: widget.isSettingHome);
      }

      if (mounted) {
        Navigator.of(context).pop(result);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to add destination: ${e.toString()}'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isHome = widget.isSettingHome;

    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Title
                Row(
                  children: [
                    Icon(
                      isHome ? Icons.home_outlined : Icons.add_location_alt_outlined,
                      color: isHome ? AppColors.homeMarker : AppColors.primary,
                      size: 28,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        isHome ? 'Set Home Base' : 'Add Destination',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),

                // Name Input
                TextFormField(
                  controller: _nameController,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: isHome ? 'Home Address / Name' : 'Location Name / Address',
                    hintText: isHome ? 'e.g., Sweet Home or 123 Main St' : 'e.g., Office, Gym, Cafe',
                    prefixIcon: const Icon(Icons.place_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a location name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),

                // Mode switch: geocode helper or exact coords
                InkWell(
                  onTap: () {
                    setState(() {
                      _isAdvanced = !_isAdvanced;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Enter manual GPS coordinates',
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.textTheme.bodyMedium?.color,
                          ),
                        ),
                        Switch.adaptive(
                          value: _isAdvanced,
                          onChanged: (val) {
                            setState(() {
                              _isAdvanced = val;
                            });
                          },
                          activeColor: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                // Advanced Coordinates Fields
                if (_isAdvanced) ...[
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _latController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Latitude',
                            hintText: 'e.g. 37.7749',
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Required';
                            }
                            final val = double.tryParse(value);
                            if (val == null || val < -90 || val > 90) {
                              return 'Invalid (-90 to 90)';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: TextFormField(
                          controller: _lonController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Longitude',
                            hintText: 'e.g. -122.4194',
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Required';
                            }
                            final val = double.tryParse(value);
                            if (val == null || val < -180 || val > 180) {
                              return 'Invalid (-180 to 180)';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                // Description of coordinates if in simple mode
                if (!_isAdvanced)
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: theme.brightness == Brightness.dark
                          ? Colors.white.withOpacity(0.04)
                          : Colors.black.withOpacity(0.03),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, size: 16, color: Colors.grey),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isHome 
                                ? 'We will assign standard mock coordinates for your home base.'
                                : 'Addresses like "office", "gym", "central park", "supermarket", "coffee shop" map to predefined coordinates.',
                            style: const TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: AppSpacing.lg),

                // Button Actions
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _submit,
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(isHome ? 'Save Home' : 'Add Stop'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
