import 'package:flutter/material.dart';

import 'admin_screen.dart';
import 'approvals_screen.dart';
import 'capacity_screen.dart';
import 'demand_screen.dart';
import 'exceptions_screen.dart';
import 'integration_screen.dart';
import 'inventory_screen.dart';
import 'mps_screen.dart';
import 'mrp_screen.dart';
import 'ops_screens.dart';
import 'procurement_screen.dart';
import 'scheduling_screen.dart';
import 'settings_screen.dart';
import 'workspace_screen.dart';

/// Maps a nav id (see shell/plan_nav.dart) to its screen.
class PlanRouterView extends StatelessWidget {
  final String viewId;
  const PlanRouterView({super.key, required this.viewId});

  @override
  Widget build(BuildContext context) {
    switch (viewId) {
      case 'demand':
        return const DemandScreen();
      case 'mrp':
        return const MrpScreen();
      case 'mps':
        return const MpsScreen();
      case 'capacity':
        return const CapacityScreen();
      case 'inventory':
        return const InventoryScreen();
      case 'procurement':
        return const ProcurementScreen();
      case 'scheduling':
        return const SchedulingScreen();
      case 'exceptions':
        return const ExceptionsScreen();
      case 'approvals':
        return const ApprovalsScreen();
      case 'integration':
        return const IntegrationScreen();
      case 'settings':
        return const SettingsScreen();
      case 'admin':
        return const AdminScreen();
      case 'tracker':
        return const TrackerScreen();
      case 'workspace':
      default:
        return const WorkspaceScreen();
    }
  }
}
