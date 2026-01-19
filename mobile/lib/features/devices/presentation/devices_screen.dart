import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/arc_design_system.dart';
import '../../../core/services/device_discovery_service.dart';

class DevicesScreen extends ConsumerWidget {
  const DevicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(deviceDiscoveryProvider);
    
    return Scaffold(
      backgroundColor: ARCColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, ref, state),
            if (state.isScanning) _buildScanProgress(state),
            Expanded(
              child: state.devices.isEmpty
                ? _buildEmptyState(context, ref)
                : _buildDevicesList(context, state),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, WidgetRef ref, DeviceDiscoveryState state) {
    return Container(
      padding: const EdgeInsets.all(ARCSpacing.md),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: ARCColors.secondary, width: ARCBorders.medium),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'DEVICES',
                style: ARCTypography.mono(
                  size: 24,
                  weight: FontWeight.w900,
                  color: ARCColors.textPrimary,
                ),
              ),
              Text(
                '${state.devices.length} CONNECTED',
                style: ARCTypography.mono(
                  size: 11,
                  weight: FontWeight.w600,
                  color: ARCColors.textMuted,
                ),
              ),
            ],
          ),
          _buildScanButton(ref, state),
        ],
      ),
    );
  }
  
  Widget _buildScanButton(WidgetRef ref, DeviceDiscoveryState state) {
    return GestureDetector(
      onTap: state.isScanning 
        ? null 
        : () => ref.read(deviceDiscoveryProvider.notifier).startDiscovery(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: ARCSpacing.md, vertical: ARCSpacing.sm),
        decoration: BoxDecoration(
          color: state.isScanning ? ARCColors.surface : ARCColors.secondary,
          border: Border.all(
            color: state.isScanning ? ARCColors.surfaceBorder : Colors.black,
            width: 2,
          ),
          boxShadow: state.isScanning ? null : ARCShadows.brutal(Colors.black.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (state.isScanning)
              SizedBox(
                width: 14, height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2, 
                  color: ARCColors.textMuted,
                ),
              )
            else
              Icon(Icons.radar, size: 16, color: Colors.white),
            const SizedBox(width: 6),
            Text(
              state.isScanning ? 'SCANNING' : 'SCAN',
              style: ARCTypography.mono(
                size: 12,
                weight: FontWeight.w800,
                color: state.isScanning ? ARCColors.textMuted : Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScanProgress(DeviceDiscoveryState state) {
    return Container(
      padding: const EdgeInsets.all(ARCSpacing.md),
      child: Column(
        children: [
          LinearProgressIndicator(
            value: state.scanProgress,
            backgroundColor: ARCColors.surfaceBorder,
            valueColor: AlwaysStoppedAnimation(ARCColors.secondary),
            minHeight: 4,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, WidgetRef ref) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ARCColors.surface,
              border: Border.all(color: ARCColors.secondary, width: ARCBorders.thick),
              boxShadow: ARCShadows.brutal(ARCColors.secondary.withOpacity(0.3)),
            ),
            child: Icon(Icons.devices_other, size: 40, color: ARCColors.secondary),
          ),
          const SizedBox(height: ARCSpacing.lg),
          Text(
            'NO DEVICES',
            style: ARCTypography.mono(
              size: 20,
              weight: FontWeight.w900,
              color: ARCColors.textPrimary,
            ),
          ),
          const SizedBox(height: ARCSpacing.xs),
          Text(
            'TAP SCAN TO DISCOVER',
            style: ARCTypography.mono(
              size: 12,
              weight: FontWeight.w600,
              color: ARCColors.textMuted,
            ),
          ),
          const SizedBox(height: ARCSpacing.lg),
          GestureDetector(
            onTap: () => ref.read(deviceDiscoveryProvider.notifier).startDiscovery(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: ARCSpacing.lg, vertical: ARCSpacing.md),
              decoration: BoxDecoration(
                color: ARCColors.primary,
                border: Border.all(color: Colors.black, width: 2),
                boxShadow: ARCShadows.brutal(Colors.black.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.radar, color: Colors.white, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    'START SCAN',
                    style: ARCTypography.mono(
                      size: 13,
                      weight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDevicesList(BuildContext context, DeviceDiscoveryState state) {
    return ListView.builder(
      padding: const EdgeInsets.all(ARCSpacing.md),
      itemCount: state.devices.length,
      itemBuilder: (context, index) {
        final device = state.devices[index];
        return _DeviceCard(device: device);
      },
    );
  }
}

class _DeviceCard extends StatelessWidget {
  final DiscoveredDevice device;
  const _DeviceCard({required this.device});

  @override
  Widget build(BuildContext context) {
    final color = _getDeviceColor(device.type);
    
    return Container(
      margin: const EdgeInsets.only(bottom: ARCSpacing.sm),
      decoration: BoxDecoration(
        color: ARCColors.surface,
        border: Border.all(color: color, width: ARCBorders.medium),
        boxShadow: ARCShadows.brutal(color.withOpacity(0.3)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showDeviceDetails(context),
          child: Padding(
            padding: const EdgeInsets.all(ARCSpacing.md),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color,
                    border: Border.all(color: Colors.black, width: 2),
                  ),
                  child: Icon(_getDeviceIcon(device.type), color: Colors.white, size: 22),
                ),
                const SizedBox(width: ARCSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        device.name.toUpperCase(),
                        style: ARCTypography.mono(
                          size: 14,
                          weight: FontWeight.w800,
                          color: ARCColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${device.manufacturer} // ${device.model}',
                        style: ARCTypography.mono(
                          size: 10,
                          weight: FontWeight.w500,
                          color: ARCColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: ARCSpacing.xs),
                      Row(
                        children: [
                          _buildStatusChip(context, device.isOnline ? 'ONLINE' : 'OFFLINE', 
                            device.isOnline ? ARCColors.success : ARCColors.error),
                          const SizedBox(width: ARCSpacing.xs),
                          _buildStatusChip(context, _getDeviceTypeLabel(device.type), color),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: ARCColors.textMuted, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(BuildContext context, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: Colors.black, width: 1),
      ),
      child: Text(
        label,
        style: ARCTypography.mono(
          size: 9,
          weight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }

  void _showDeviceDetails(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: ARCColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
      ),
      builder: (context) => _DeviceDetailsSheet(device: device),
    );
  }

  Color _getDeviceColor(DeviceType type) {
    switch (type) {
      case DeviceType.solarInverter: return ARCColors.solar;
      case DeviceType.batteryStorage: return ARCColors.battery;
      case DeviceType.evCharger: return ARCColors.primary;
      case DeviceType.smartMeter: return ARCColors.info;
      case DeviceType.hvac: return const Color(0xFFBC8CFF);
      default: return ARCColors.textSecondary;
    }
  }

  IconData _getDeviceIcon(DeviceType type) {
    switch (type) {
      case DeviceType.solarInverter: return Icons.wb_sunny;
      case DeviceType.batteryStorage: return Icons.battery_charging_full;
      case DeviceType.evCharger: return Icons.ev_station;
      case DeviceType.smartMeter: return Icons.speed;
      case DeviceType.hvac: return Icons.ac_unit;
      case DeviceType.waterHeater: return Icons.hot_tub;
      case DeviceType.generator: return Icons.power;
      case DeviceType.windTurbine: return Icons.air;
      case DeviceType.gridTie: return Icons.electrical_services;
      case DeviceType.loadController: return Icons.settings_input_component;
      case DeviceType.appliance: return Icons.power;
      default: return Icons.device_unknown;
    }
  }

  String _getDeviceTypeLabel(DeviceType type) {
    switch (type) {
      case DeviceType.solarInverter: return 'SOLAR';
      case DeviceType.batteryStorage: return 'BATTERY';
      case DeviceType.evCharger: return 'EV';
      case DeviceType.smartMeter: return 'METER';
      case DeviceType.hvac: return 'HVAC';
      case DeviceType.waterHeater: return 'HEATER';
      case DeviceType.generator: return 'GEN';
      case DeviceType.windTurbine: return 'WIND';
      case DeviceType.gridTie: return 'GRID';
      case DeviceType.loadController: return 'CTRL';
      case DeviceType.appliance: return 'APPL';
      default: return 'UNK';
    }
  }
}

class _DeviceDetailsSheet extends StatelessWidget {
  final DiscoveredDevice device;
  const _DeviceDetailsSheet({required this.device});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: ARCColors.surfaceBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(device.name, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            '${device.manufacturer} ${device.model}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: ARCColors.textSecondary),
          ),
          const SizedBox(height: 24),
          _buildDetailRow(context, 'Status', device.isOnline ? 'Online' : 'Offline'),
          _buildDetailRow(context, 'Protocol', device.protocol),
          _buildDetailRow(context, 'IP Address', device.ipAddress),
          _buildDetailRow(context, 'Discovered', _formatDate(device.discoveredAt)),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.settings_rounded),
                  label: const Text('Configure'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Connecting to ${device.name}...')),
                    );
                  },
                  icon: const Icon(Icons.link_rounded),
                  label: const Text('Connect'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: ARCColors.textSecondary)),
          Text(value, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.month}/${date.day}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
