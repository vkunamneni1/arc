import 'package:flutter/material.dart';
import '../../../core/theme/arc_design_system.dart';

class AutomationScreen extends StatefulWidget {
  const AutomationScreen({super.key});

  @override
  State<AutomationScreen> createState() => _AutomationScreenState();
}

class _AutomationScreenState extends State<AutomationScreen> {
  final List<AutomationRule> _rules = [
    AutomationRule(
      id: '1',
      name: 'Peak Shaving',
      description: 'Discharge battery during peak hours (2-7 PM) to reduce grid costs',
      icon: Icons.trending_down,
      color: ARCColors.consumption,
      isActive: true,
      lastTriggered: DateTime.now().subtract(const Duration(hours: 2)),
      triggerCount: 156,
    ),
    AutomationRule(
      id: '2',
      name: 'Solar Priority',
      description: 'Maximize self-consumption of solar energy before exporting',
      icon: Icons.wb_sunny,
      color: ARCColors.solar,
      isActive: true,
      lastTriggered: DateTime.now().subtract(const Duration(minutes: 30)),
      triggerCount: 842,
    ),
    AutomationRule(
      id: '3',
      name: 'EV Smart Charge',
      description: 'Charge EV when solar production is high or during off-peak hours',
      icon: Icons.ev_station,
      color: ARCColors.primary,
      isActive: false,
      lastTriggered: DateTime.now().subtract(const Duration(days: 1)),
      triggerCount: 45,
    ),
    AutomationRule(
      id: '4',
      name: 'Storm Prep',
      description: 'Automatically charge battery to 100% when severe weather is detected',
      icon: Icons.thunderstorm,
      color: ARCColors.warning,
      isActive: true,
      lastTriggered: DateTime.now().subtract(const Duration(days: 5)),
      triggerCount: 8,
    ),
    AutomationRule(
      id: '5',
      name: 'TOU Optimizer',
      description: 'Shift heavy loads to off-peak hours automatically',
      icon: Icons.schedule,
      color: ARCColors.secondary,
      isActive: true,
      lastTriggered: DateTime.now().subtract(const Duration(hours: 8)),
      triggerCount: 234,
    ),
    AutomationRule(
      id: '6',
      name: 'Backup Mode',
      description: 'Reserve battery capacity for essential loads during outages',
      icon: Icons.backup,
      color: ARCColors.error,
      isActive: true,
      lastTriggered: null,
      triggerCount: 2,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final activeCount = _rules.where((r) => r.isActive).length;
    
    return Scaffold(
      backgroundColor: ARCColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, activeCount),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: ARCSpacing.md),
                children: [
                  _buildQuickStats(context),
                  const SizedBox(height: ARCSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: ARCSpacing.sm, vertical: ARCSpacing.xs),
                    decoration: BoxDecoration(color: ARCColors.secondary),
                    child: Text(
                      'RULES',
                      style: ARCTypography.mono(
                        size: 12,
                        weight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: ARCSpacing.sm),
                  ..._rules.map((rule) => _buildRuleCard(context, rule)),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          color: ARCColors.primary,
          border: Border.all(color: Colors.black, width: 2),
          boxShadow: ARCShadows.brutal(Colors.black.withOpacity(0.3)),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _showCreateRuleDialog(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: ARCSpacing.md, vertical: ARCSpacing.sm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add, color: Colors.white, size: 18),
                  const SizedBox(width: ARCSpacing.xs),
                  Text(
                    'NEW RULE',
                    style: ARCTypography.mono(
                      size: 12,
                      weight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, int activeCount) {
    return Container(
      padding: const EdgeInsets.all(ARCSpacing.md),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: ARCColors.primary, width: ARCBorders.thick),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'AUTOMATION',
                style: ARCTypography.mono(
                  size: 24,
                  weight: FontWeight.w900,
                  color: ARCColors.textPrimary,
                ),
              ),
              Text(
                '$activeCount/${_rules.length} ACTIVE',
                style: ARCTypography.mono(
                  size: 11,
                  weight: FontWeight.w600,
                  color: ARCColors.textMuted,
                ),
              ),
            ],
          ),
          GestureDetector(
            onTap: () => _showSettingsDialog(context),
            child: Container(
              padding: const EdgeInsets.all(ARCSpacing.sm),
              decoration: BoxDecoration(
                color: ARCColors.surface,
                border: Border.all(color: ARCColors.surfaceBorder, width: 2),
              ),
              child: Icon(Icons.tune, color: ARCColors.textSecondary, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStats(BuildContext context) {
    final totalTriggers = _rules.fold<int>(0, (sum, r) => sum + r.triggerCount);
    
    return Container(
      padding: const EdgeInsets.all(ARCSpacing.lg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [ARCColors.primary.withOpacity(0.1), ARCColors.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: ARCBorders.radiusLg,
        border: Border.all(color: ARCColors.primary.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildQuickStat(context, 'Total Triggers', totalTriggers.toString(), Icons.play_circle_rounded),
          ),
          Container(width: 1, height: 40, color: ARCColors.surfaceBorder.withOpacity(0.3)),
          Expanded(
            child: _buildQuickStat(context, 'Energy Saved', '45.2 kWh', Icons.bolt_rounded),
          ),
          Container(width: 1, height: 40, color: ARCColors.surfaceBorder.withOpacity(0.3)),
          Expanded(
            child: _buildQuickStat(context, 'Cost Saved', '\$28.60', Icons.savings_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStat(BuildContext context, String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: ARCColors.primary, size: 22),
        const SizedBox(height: 8),
        Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }

  Widget _buildRuleCard(BuildContext context, AutomationRule rule) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: ARCColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: rule.isActive ? rule.color.withOpacity(0.3) : ARCColors.surfaceBorder),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showRuleDetails(context, rule),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: rule.color.withOpacity(rule.isActive ? 0.15 : 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    rule.icon,
                    color: rule.isActive ? rule.color : ARCColors.textMuted,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rule.name,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: rule.isActive ? ARCColors.textPrimary : ARCColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        rule.description,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: ARCColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.history_rounded, size: 14, color: ARCColors.textMuted),
                          const SizedBox(width: 4),
                          Text(
                            rule.lastTriggered != null
                              ? _formatLastTriggered(rule.lastTriggered!)
                              : 'Never triggered',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                          const SizedBox(width: 12),
                          Icon(Icons.repeat_rounded, size: 14, color: ARCColors.textMuted),
                          const SizedBox(width: 4),
                          Text('${rule.triggerCount}x', style: Theme.of(context).textTheme.labelSmall),
                        ],
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: rule.isActive,
                  onChanged: (value) {
                    setState(() {
                      final index = _rules.indexOf(rule);
                      _rules[index] = rule.copyWith(isActive: value);
                    });
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatLastTriggered(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  void _showRuleDetails(BuildContext context, AutomationRule rule) {
    showModalBottomSheet(
      context: context,
      backgroundColor: ARCColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: ARCColors.surfaceBorder, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 24),
            Row(
              children: [
                Container(
                  width: 56, height: 56,
                  decoration: BoxDecoration(color: rule.color.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                  child: Icon(rule.icon, color: rule.color, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(rule.name, style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: (rule.isActive ? ARCColors.accent : ARCColors.textMuted).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          rule.isActive ? 'Active' : 'Inactive',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: rule.isActive ? ARCColors.accent : ARCColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(rule.description, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: ARCColors.textSecondary)),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.edit_rounded),
                    label: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Running ${rule.name}...')),
                      );
                    },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Run Now'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showCreateRuleDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ARCColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Create Automation'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Use the A.R.C. AI assistant to create custom automation rules with natural language.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: ARCColors.textSecondary),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ARCColors.surfaceElevated,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.psychology_rounded, color: ARCColors.primary),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Try: "Charge my EV when solar is above 4kW"', style: Theme.of(context).textTheme.bodySmall)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Go to AI')),
        ],
      ),
    );
  }

  void _showSettingsDialog(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Automation settings')),
    );
  }
}

class AutomationRule {
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final Color color;
  final bool isActive;
  final DateTime? lastTriggered;
  final int triggerCount;

  AutomationRule({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    required this.isActive,
    this.lastTriggered,
    required this.triggerCount,
  });

  AutomationRule copyWith({bool? isActive}) {
    return AutomationRule(
      id: id,
      name: name,
      description: description,
      icon: icon,
      color: color,
      isActive: isActive ?? this.isActive,
      lastTriggered: lastTriggered,
      triggerCount: triggerCount,
    );
  }
}
