import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:automotive_scanner/l10n/gen/app_localizations.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/status_localizer.dart';
import '../../data/datasources/elm327_driver.dart';
import '../../data/models/workshop_records.dart';
import '../../data/repositories/workshop_store.dart';
import '../../domain/services/job_card_pdf_service.dart';
import '../../domain/services/verified_command_registry.dart';
import '../providers/obd_state.dart';
import 'adapter_benchmark_screen.dart';
import 'ai_copilot_screen.dart';
import 'ar_engine_bay_hud_screen.dart';
import 'cloud_backup_screen.dart';
import 'connection_screen.dart';
import 'customer_dispatch_hub_screen.dart';
import 'diagnostic_assistant_screen.dart';
import 'diagzone_service_functions_screen.dart';
import 'dpf_regeneration_screen.dart';
import 'dtc_encyclopedia_screen.dart';
import 'dtc_scanner_screen.dart';
import 'ecu_info_screen.dart';
import 'flight_recorder_screen.dart';
import 'freeze_frame_screen.dart';
import 'fuel_cost_calculator_screen.dart';
import 'full_vehicle_test_screen.dart';
import 'hud_display_screen.dart';
import 'inspection_history_screen.dart';
import 'interactive_can_topology_screen.dart';
import 'job_cards_screen.dart';
import 'lab_gate.dart';
import 'lab_hub_screen.dart';
import 'lab_pin.dart';
import 'live_data_screen.dart';
import 'live_graph_screen.dart';
import 'mode06_monitor_screen.dart';
import 'multi_ecu_topology_screen.dart';
import 'o2_cat_analyzer_screen.dart';
import 'offline_vault_protocol_sniffer_screen.dart';
import 'quick_scan_screen.dart';
import 'readiness_monitors_screen.dart';
import 'reports_screen.dart';
import 'terminal_screen.dart';
import 'traffic_log_screen.dart';
import 'used_car_audit_screen.dart';
import 'used_car_wizard_screen.dart';
import 'vehicle_profiles_screen.dart';
import 'voice_inspection_assistant_screen.dart';
import 'wiring_schematics_screen.dart';
import 'workshop_lan_sync_screen.dart';
import 'workshop_settings_screen.dart';

/// Responsive 4-Tab Workshop Shell for daily Scan -> Repair -> Verify -> Deliver workflows.
class WorkshopShellScreen extends StatefulWidget {
  final int initialTab;
  const WorkshopShellScreen({super.key, this.initialTab = 0});

  @override
  State<WorkshopShellScreen> createState() => _WorkshopShellScreenState();
}

class _WorkshopShellScreenState extends State<WorkshopShellScreen> {
  late int _tabIndex = widget.initialTab.clamp(0, 3);
  int _workshopSegment = 0; // 0 = Job Cards, 1 = Inspections & History, 2 = Dispatch

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<ObdState>(context);
    final l10n = AppLocalizations.of(context);
    final isAr = state.isArabic;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.of(context).size.width;
        final isTablet = width >= 600;

        final bodyContent = Column(
          children: [
            _buildStickyTopHeader(context, state, l10n, isAr),
            Expanded(
              child: IndexedStack(
                index: _tabIndex,
                children: [
                  _buildScanTab(context, state, l10n, isAr, isTablet),
                  _buildWorkshopTab(context, state, l10n, isAr, isTablet),
                  _buildServiceAnalyzeTab(context, state, l10n, isAr, isTablet),
                  _buildToolsHubTab(context, state, l10n, isAr, isTablet),
                ],
              ),
            ),
          ],
        );

        return Scaffold(
          appBar: _buildAppBar(context, state, l10n, isAr),
          body: isTablet
              ? Row(
                  children: [
                    NavigationRail(
                      selectedIndex: _tabIndex,
                      extended: width >= 920,
                      backgroundColor: AppColors.cardSurface,
                      selectedIconTheme: const IconThemeData(color: AppColors.primaryYellow),
                      selectedLabelTextStyle: const TextStyle(
                        color: AppColors.primaryYellow,
                        fontWeight: FontWeight.bold,
                      ),
                      unselectedIconTheme: const IconThemeData(color: AppColors.textMuted),
                      unselectedLabelTextStyle: const TextStyle(color: AppColors.textMuted),
                      onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
                      destinations: [
                        NavigationRailDestination(
                          icon: const Icon(Icons.bolt_outlined),
                          selectedIcon: const Icon(Icons.bolt),
                          label: Text(l10n.navScan),
                        ),
                        NavigationRailDestination(
                          icon: const Icon(Icons.assignment_outlined),
                          selectedIcon: const Icon(Icons.assignment),
                          label: Text(l10n.navWorkshop),
                        ),
                        NavigationRailDestination(
                          icon: const Icon(Icons.build_circle_outlined),
                          selectedIcon: const Icon(Icons.build_circle),
                          label: Text(l10n.navServiceAnalyze),
                        ),
                        NavigationRailDestination(
                          icon: const Icon(Icons.tune_outlined),
                          selectedIcon: const Icon(Icons.tune),
                          label: Text(l10n.navToolsHub),
                        ),
                      ],
                    ),
                    const VerticalDivider(width: 1, thickness: 1, color: AppColors.cardBorder),
                    Expanded(child: bodyContent),
                  ],
                )
              : bodyContent,
          bottomNavigationBar: isTablet
              ? null
              : NavigationBar(
                  selectedIndex: _tabIndex,
                  backgroundColor: AppColors.cardSurface,
                  indicatorColor: AppColors.primaryYellow.withOpacity(0.2),
                  onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
                  destinations: [
                    NavigationDestination(
                      icon: const Icon(Icons.bolt_outlined),
                      selectedIcon: const Icon(Icons.bolt, color: AppColors.primaryYellow),
                      label: l10n.navScan,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.assignment_outlined),
                      selectedIcon: const Icon(Icons.assignment, color: AppColors.primaryYellow),
                      label: l10n.navWorkshop,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.build_circle_outlined),
                      selectedIcon: const Icon(Icons.build_circle, color: AppColors.primaryYellow),
                      label: l10n.navServiceAnalyze,
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.tune_outlined),
                      selectedIcon: const Icon(Icons.tune, color: AppColors.primaryYellow),
                      label: l10n.navToolsHub,
                    ),
                  ],
                ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, ObdState state, AppLocalizations l10n, bool isAr) {
    return AppBar(
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.asset(
              'assets/images/app_icon.png',
              width: 26,
              height: 26,
              errorBuilder: (_, __, ___) => const Icon(Icons.directions_car, size: 24),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              l10n.appName,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            minimumSize: Size.zero,
          ),
          onPressed: state.toggleLanguage,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.cardSurface,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.primaryYellow, width: 1.2),
            ),
            child: Text(
              isAr ? 'English' : 'Arabic',
              style: const TextStyle(
                color: AppColors.primaryYellow,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ),
        ),
        IconButton(
          icon: Icon(state.isSunlightMode ? Icons.dark_mode : Icons.wb_sunny_outlined),
          tooltip: state.isSunlightMode ? l10n.darkWorkshopMode : l10n.brightDaylightMode,
          onPressed: state.toggleSunlightMode,
        ),
        IconButton(
          icon: const Icon(Icons.settings),
          tooltip: l10n.centerAlarmSettings,
          onPressed: () async {
            await _go(context, const WorkshopSettingsScreen());
            if (mounted) state.refreshWorkshopMetrics();
          },
        ),
      ],
    );
  }

  Widget _buildStickyTopHeader(BuildContext context, ObdState state, AppLocalizations l10n, bool isAr) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.hasSafetyAlarm) ...[
            _buildSafetyAlertBanner(context, state),
            const SizedBox(height: 8),
          ],
          _buildConnectionAndActiveBayCard(context, state, l10n, isAr),
        ],
      ),
    );
  }

  Widget _buildSafetyAlertBanner(BuildContext context, ObdState state) {
    if (state.activeAlarms.isEmpty) return const SizedBox.shrink();
    final firstAlarm = state.activeAlarms.first;
    final isCritical = state.hasCriticalAlarm;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: (isCritical ? AppColors.dangerRed : AppColors.warningOrange).withOpacity(0.18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCritical ? AppColors.dangerRed : AppColors.warningOrange,
          width: 2,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isCritical ? Icons.crisis_alert : Icons.warning_amber_rounded,
            color: isCritical ? AppColors.dangerRed : AppColors.warningOrange,
            size: 26,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  state.isArabic ? firstAlarm.titleAr : firstAlarm.titleEn,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isCritical ? AppColors.dangerRed : AppColors.warningOrange,
                    fontSize: 13,
                  ),
                ),
                Text(
                  state.isArabic ? firstAlarm.messageAr : firstAlarm.messageEn,
                  style: const TextStyle(fontSize: 11.5, color: Colors.white),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            onPressed: state.clearSafetyAlarms,
          ),
        ],
      ),
    );
  }

  Widget _buildConnectionAndActiveBayCard(
    BuildContext context,
    ObdState state,
    AppLocalizations l10n,
    bool isAr,
  ) {
    Color statusColor = AppColors.statusDisconnected;
    String statusTitle = l10n.disconnected;

    if (state.connectionState == ElmDriverState.ready) {
      statusColor = AppColors.statusConnected;
      statusTitle = '${l10n.connectedToEcu} (${state.activeProtocol})';
    } else if (state.connectionState == ElmDriverState.adapterConnected) {
      statusColor = AppColors.warningOrange;
      statusTitle = l10n.adapterReadyTurnKey;
    } else if (state.isConnecting) {
      statusColor = AppColors.statusConnecting;
      statusTitle = l10n.connectingObdAdapter;
    }

    final activeJob = state.activeJobCard;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: statusColor.withOpacity(0.45), width: 1.3),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  state.isConnected ? Icons.check_circle : Icons.bluetooth_searching,
                  color: statusColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            statusTitle,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textWhite),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (state.isVehicleAutoDetected && state.detectedVehicleInfo != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppColors.successGreen.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              isAr ? 'تلقائي' : 'AUTO',
                              style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppColors.successGreen),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      state.isConnected
                          ? (state.isVehicleAutoDetected && state.detectedVehicleInfo != null
                              ? l10n.batterySummary(state.batteryVoltage.toStringAsFixed(1), state.detectedVehicleInfo!.displaySummary)
                              : l10n.batteryVehicle(state.batteryVoltage.toStringAsFixed(1), state.selectedVehicle?.model ?? l10n.genericVehicle))
                          : localizedObdStatus(context, state),
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: state.isConnected ? AppColors.cardSurfaceHighlight : AppColors.primaryYellow,
                  foregroundColor: state.isConnected ? AppColors.textWhite : Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: const Size(0, 34),
                ),
                onPressed: () => _go(context, const ConnectionScreen()),
                child: Text(state.isConnected ? l10n.switchAdapter : l10n.connect, style: const TextStyle(fontSize: 11.5)),
              ),
            ],
          ),
          const Divider(height: 12, color: AppColors.cardBorder),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => _openActiveJobPicker(context, state, l10n, isAr),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Icon(
                    Icons.assignment_ind_outlined,
                    size: 16,
                    color: activeJob != null ? AppColors.successGreen : AppColors.primaryYellow,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      activeJob != null
                          ? '${l10n.activeJobLabel} #${activeJob.id.toUpperCase()} • ${activeJob.customer.isEmpty ? activeJob.vehicle : activeJob.customer}${activeJob.plate.isNotEmpty ? " (${activeJob.plate})" : ""}'
                          : l10n.noActiveJobSelect,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: activeJob != null ? FontWeight.w600 : FontWeight.normal,
                        color: activeJob != null ? AppColors.accentCyan : AppColors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (activeJob != null)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: const Icon(Icons.open_in_new, size: 15, color: AppColors.primaryYellow),
                      onPressed: () async {
                        await _go(context, JobCardEditScreen(job: activeJob));
                        if (mounted) state.refreshWorkshopMetrics();
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== TAB 1: SCAN (BAY) ====================

  Widget _buildScanTab(
    BuildContext context,
    ObdState state,
    AppLocalizations l10n,
    bool isAr,
    bool isTablet,
  ) {
    final cols = isTablet ? 4 : 3;
    final dtcCount = state.storedDtcs.length;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildFullTestHeroCard(context, state, l10n),
          const SizedBox(height: 10),
          _buildQuickScanButton(context, state, l10n),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.assignment_late_outlined, size: 17),
                  label: Text(l10n.attachPreScan, style: const TextStyle(fontSize: 12)),
                  onPressed: () async {
                    final job = await state.attachScanToActiveOrNewJob(isPostScan: false);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${l10n.attachPreScan}: #${job.id.toUpperCase()}')),
                      );
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.verified_outlined, size: 17, color: AppColors.successGreen),
                  label: Text(
                    l10n.attachPostScan,
                    style: const TextStyle(fontSize: 12, color: AppColors.successGreen),
                  ),
                  onPressed: () async {
                    final job = await state.attachScanToActiveOrNewJob(isPostScan: true);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: AppColors.successGreen,
                          content: Text('${l10n.attachPostScan}: #${job.id.toUpperCase()}'),
                        ),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildLegend(context, l10n),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: cols,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: isTablet ? 1.05 : 0.90,
            children: [
              _buildTile(
                l10n.readClearDtc,
                Icons.error_outline,
                dtcCount > 0 ? AppColors.dangerRed : AppColors.primaryAmber,
                () => _go(context, const DtcScannerScreen()),
                badge: dtcCount > 0 ? '$dtcCount' : null,
              ),
              _buildTile(l10n.liveData, Icons.speed, AppColors.accentCyan, () => _go(context, const LiveDataScreen())),
              _buildTile(l10n.liveGraphs, Icons.show_chart, AppColors.successGreen, () => _go(context, const LiveGraphScreen())),
              _buildTile(l10n.freezeFrame, Icons.ac_unit, AppColors.electricBlue, () => _go(context, const FreezeFrameScreen())),
              _buildTile(l10n.readiness, Icons.fact_check, AppColors.primaryAmber, () => _go(context, const ReadinessMonitorsScreen())),
              _buildTile(l10n.ecuInfo, Icons.memory, AppColors.accentCyan, () => _go(context, const EcuInfoScreen())),
              _buildTile(l10n.mode06Monitors, Icons.rule, AppColors.primaryAmber, () => _go(context, const Mode06MonitorScreen())),
              _buildTile(
                l10n.flightRecorder,
                Icons.fiber_manual_record,
                state.isFlightRecording ? AppColors.dangerRed : AppColors.primaryYellow,
                () => _go(context, const FlightRecorderScreen()),
                badge: state.isFlightRecording ? 'REC' : null,
              ),
              _buildTile(
                l10n.vehicleProfile,
                Icons.directions_car_filled,
                AppColors.primaryAmber,
                () => _go(context, const VehicleProfilesScreen()),
                unverified: false,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==================== TAB 2: WORKSHOP (DESK & JOBS) ====================

  Widget _buildWorkshopTab(
    BuildContext context,
    ObdState state,
    AppLocalizations l10n,
    bool isAr,
    bool isTablet,
  ) {
    final cols = isTablet ? 4 : 3;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _buildKpiCard(
                  l10n.openJobsKpi,
                  '${state.openJobsCount}',
                  AppColors.primaryYellow,
                  () => _go(context, const JobCardsScreen(initialFilter: 'open')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildKpiCard(
                  l10n.unpaidBalanceKpi,
                  JobCardPdfService.money(state.totalUnpaidBalance),
                  AppColors.accentCyan,
                  () => _go(context, const JobCardsScreen(initialFilter: 'unpaid')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildKpiCard(
                  l10n.remindersDueKpi,
                  '${state.dueRemindersCount}',
                  state.dueRemindersCount > 0 ? AppColors.warningOrange : AppColors.successGreen,
                  () => _go(context, const CustomerDispatchHubScreen()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SegmentedButton<int>(
            segments: [
              ButtonSegment<int>(value: 0, icon: const Icon(Icons.request_quote, size: 16), label: Text(l10n.segJobCards)),
              ButtonSegment<int>(value: 1, icon: const Icon(Icons.fact_check_outlined, size: 16), label: Text(l10n.segInspections)),
              ButtonSegment<int>(value: 2, icon: const Icon(Icons.chat, size: 16), label: Text(l10n.segDispatch)),
            ],
            selected: {_workshopSegment},
            onSelectionChanged: (sel) => setState(() => _workshopSegment = sel.first),
          ),
          const SizedBox(height: 14),
          if (_workshopSegment == 0) _buildWorkshopJobsSegment(context, state, l10n, isAr),
          if (_workshopSegment == 1)
            GridView.count(
              crossAxisCount: cols,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: isTablet ? 1.05 : 0.90,
              children: [
                _buildTile(l10n.usedCarAudit, Icons.fact_check_outlined, AppColors.warningOrange, () => _go(context, const UsedCarWizardScreen())),
                _buildTile(l10n.carHistory, Icons.history, AppColors.accentCyan, () => _go(context, const InspectionHistoryScreen()), unverified: false),
                _buildTile(l10n.savedReportsCount(state.savedReports.length), Icons.folder_open, AppColors.electricBlue, () => _go(context, const ReportsScreen()), unverified: false),
                _buildTile(l10n.classicAudit9Tabs, Icons.analytics_outlined, AppColors.textMuted, () => _go(context, const UsedCarAuditScreen())),
                _buildTile(l10n.vehicleProfile, Icons.directions_car_filled, AppColors.primaryAmber, () => _go(context, const VehicleProfilesScreen()), unverified: false),
              ],
            ),
          if (_workshopSegment == 2) _buildWorkshopDispatchSegment(context, state, l10n, isAr),
        ],
      ),
    );
  }

  Widget _buildWorkshopJobsSegment(
    BuildContext context,
    ObdState state,
    AppLocalizations l10n,
    bool isAr,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: Text(l10n.newJobCard),
                onPressed: () async {
                  await _go(context, const JobCardEditScreen());
                  if (mounted) state.refreshWorkshopMetrics();
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.list_alt),
                label: Text(l10n.jobCardsQuotes),
                onPressed: () async {
                  await _go(context, const JobCardsScreen());
                  if (mounted) state.refreshWorkshopMetrics();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<JobCard>>(
          future: WorkshopStore.jobs(),
          builder: (_, snap) {
            final jobs = (snap.data ?? const <JobCard>[]).take(5).toList();
            if (jobs.isEmpty) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(l10n.noJobCardsYet, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted)),
                ),
              );
            }
            return Column(
              children: [
                for (final j in jobs)
                  Card(
                    child: ListTile(
                      leading: Icon(
                        j.preScan != null && j.postScan != null ? Icons.verified : Icons.assignment,
                        color: j.preScan != null && j.postScan != null ? AppColors.successGreen : AppColors.primaryYellow,
                      ),
                      title: Text('${j.plate.isEmpty ? "-" : j.plate} ${j.customer}'),
                      subtitle: Text('${j.vehicle} • ${j.createdAt.toIso8601String().substring(0, 10)}'),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(JobCardPdfService.money(j.total), style: const TextStyle(fontWeight: FontWeight.bold)),
                          if (j.balanceDue > 0)
                            Text(
                              '${l10n.unpaidBalanceKpi}: ${j.balanceDue.toStringAsFixed(0)}',
                              style: const TextStyle(fontSize: 10, color: AppColors.warningOrange),
                            ),
                        ],
                      ),
                      onTap: () async {
                        await _go(context, JobCardEditScreen(job: j));
                        if (mounted) state.refreshWorkshopMetrics();
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildWorkshopDispatchSegment(
    BuildContext context,
    ObdState state,
    AppLocalizations l10n,
    bool isAr,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF25D366),
            foregroundColor: Colors.black,
            minimumSize: const Size.fromHeight(48),
          ),
          icon: const Icon(Icons.chat),
          label: Text(l10n.whatsappDispatch, style: const TextStyle(fontWeight: FontWeight.bold)),
          onPressed: () => _go(context, const CustomerDispatchHubScreen()),
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<ServiceReminder>>(
          future: WorkshopStore.reminders(),
          builder: (_, snap) {
            final pending = (snap.data ?? const <ServiceReminder>[]).where((r) => !r.completed).toList();
            if (pending.isEmpty) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    isAr ? 'لا توجد تذكيرات صيانة معلقة حالياً' : 'No pending service reminders yet.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                ),
              );
            }
            return Column(
              children: [
                for (final r in pending.take(5))
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.event_repeat, color: AppColors.warningOrange),
                      title: Text('${r.customer} • ${r.plate}'),
                      subtitle: Text(
                        '${r.serviceTitle}${r.dueOdometerKm != null ? " • ${r.dueOdometerKm} km" : ""}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.check_circle_outline, color: AppColors.successGreen),
                        onPressed: () async {
                          r.completed = true;
                          await WorkshopStore.saveReminder(r);
                          await state.refreshWorkshopMetrics();
                        },
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  // ==================== TAB 3: SERVICE & ANALYZE ====================

  Widget _buildServiceAnalyzeTab(
    BuildContext context,
    ObdState state,
    AppLocalizations l10n,
    bool isAr,
    bool isTablet,
  ) {
    final cols = isTablet ? 4 : 3;
    final vehicle = state.selectedVehicle;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSectionHeader(l10n.verifiedResetsSection, Icons.build_circle, AppColors.warningOrange),
          const SizedBox(height: 6),
          FutureBuilder<List<VerifiedCommandEntry>>(
            future: VerifiedCommandRegistry.candidatesFor(
              make: vehicle?.make ?? state.detectedVehicleInfo?.make,
              model: vehicle?.model ?? state.detectedVehicleInfo?.modelHint,
            ),
            builder: (_, snap) {
              final all = snap.data ?? const <VerifiedCommandEntry>[];
              final verifiedCount = all.where((e) => e.isPromotedVerified).length;
              return Card(
                color: AppColors.cardSurface,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAr
                            ? 'حالة التحقق على سيارات حقيقية: $verifiedCount موثق • ${all.length} خانة بروتوكول مسجلة'
                            : 'Real-car verification: $verifiedCount verified • ${all.length} brand command slots registered',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.warningOrange),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isAr
                            ? 'تظل أوامر البرمجة والرسيت داخل بوابة المختبر الآمنة حتى يتم توثيقها بسجل سيارة فعلي.'
                            : 'Write/reset routines remain Lab-gated until verified per brand with a real-car log per PROTOCOL.md.',
                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.tune, size: 16),
                              label: Text(l10n.sfTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                              onPressed: () => LabGate.open(context, const DiagzoneServiceFunctionsScreen()),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.local_fire_department, size: 16),
                              label: Text(isAr ? 'فلتر DPF' : 'DPF Monitor', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                              onPressed: () => LabGate.open(context, const DpfRegenerationScreen(), notMeasured: true),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          _buildSectionHeader(l10n.deepAnalyzersSection, Icons.analytics, AppColors.accentCyan),
          const SizedBox(height: 6),
          GridView.count(
            crossAxisCount: cols,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: isTablet ? 1.05 : 0.90,
            children: [
              _buildTile(l10n.networkMap, Icons.account_tree, AppColors.successGreen, () => _openNetworkMap(context)),
              _buildTile(l10n.o2Catalyst, Icons.air, AppColors.accentCyan, () => _go(context, const O2CatAnalyzerScreen())),
              _buildTile(l10n.fuelTrimBattery, Icons.battery_charging_full, AppColors.primaryAmber, () => _go(context, const DiagnosticAssistantScreen())),
            ],
          ),
          const SizedBox(height: 14),
          _buildSectionHeader(l10n.referenceAiSection, Icons.menu_book, AppColors.primaryYellow),
          const SizedBox(height: 6),
          GridView.count(
            crossAxisCount: cols,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: isTablet ? 1.05 : 0.90,
            children: [
              _buildTile(l10n.dtcEncyclopedia, Icons.menu_book, AppColors.primaryAmber, () => _go(context, const DtcEncyclopediaScreen()), unverified: false),
              _buildTile(l10n.wiring, Icons.cable, AppColors.successGreen, () => _go(context, const WiringSchematicsScreen()), unverified: false),
              _buildTile(l10n.aiCopilot, Icons.auto_awesome, AppColors.primaryYellow, () => _go(context, const AiCopilotScreen()), unverified: false),
            ],
          ),
        ],
      ),
    );
  }

  // ==================== TAB 4: TOOLS & HUB ====================

  Widget _buildToolsHubTab(
    BuildContext context,
    ObdState state,
    AppLocalizations l10n,
    bool isAr,
    bool isTablet,
  ) {
    final cols = isTablet ? 4 : 3;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSectionHeader(l10n.workshopDeskSection, Icons.storefront, AppColors.electricBlue),
          const SizedBox(height: 6),
          GridView.count(
            crossAxisCount: cols,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: isTablet ? 1.05 : 0.90,
            children: [
              _buildTile(l10n.workshopSettings, Icons.settings, AppColors.primaryYellow, () async {
                await _go(context, const WorkshopSettingsScreen());
                if (mounted) state.refreshWorkshopMetrics();
              }, unverified: false),
              _buildTile(l10n.cloudBackupSync, Icons.cloud_sync, AppColors.electricBlue, () => _go(context, const CloudBackupScreen()), unverified: false),
              _buildTile(l10n.lanHub, Icons.router, AppColors.accentCyan, () => _go(context, const WorkshopLanSyncScreen()), unverified: false),
            ],
          ),
          const SizedBox(height: 14),
          _buildSectionHeader(l10n.adapterBusSection, Icons.usb, AppColors.primaryAmber),
          const SizedBox(height: 6),
          GridView.count(
            crossAxisCount: cols,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: isTablet ? 1.05 : 0.90,
            children: [
              _buildTile(l10n.connect, Icons.bluetooth_connected, AppColors.accentCyan, () => _go(context, const ConnectionScreen()), unverified: false),
              _buildTile(l10n.adapterTest, Icons.speed, AppColors.electricBlue, () => _go(context, const AdapterBenchmarkScreen())),
              _buildTile(l10n.rawLog, Icons.receipt_long, AppColors.warningOrange, () => _go(context, const TrafficLogScreen()), unverified: false),
              _buildTile(l10n.terminal, Icons.terminal, AppColors.textMuted, () => _go(context, const TerminalScreen())),
              _buildTile(l10n.canSniffer, Icons.sensors, AppColors.accentCyan, () => _go(context, const OfflineVaultProtocolSnifferScreen())),
            ],
          ),
          const SizedBox(height: 14),
          Card(
            color: AppColors.warningOrange.withOpacity(0.12),
            child: ListTile(
              leading: const Icon(Icons.science, color: AppColors.warningOrange),
              title: Text(l10n.labExperimentalPin),
              subtitle: Text(l10n.labFeaturesUnverified),
              trailing: const Icon(Icons.lock_outline),
              onTap: () async {
                if (await LabPin.check(context, isAr) && context.mounted) {
                  _go(context, const LabHubScreen());
                }
              },
            ),
          ),
          if (!state.workshopFocusMode) ...[
            const SizedBox(height: 14),
            _buildSectionHeader(l10n.extraFieldToolsSection, Icons.extension, AppColors.textMuted),
            const SizedBox(height: 6),
            GridView.count(
              crossAxisCount: cols,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: isTablet ? 1.05 : 0.90,
              children: [
                _buildTile(l10n.voiceAssistant, Icons.mic, AppColors.primaryYellow, () => _go(context, const VoiceInspectionAssistantScreen())),
                _buildTile(l10n.arHud, Icons.view_in_ar, AppColors.accentCyan, () => _go(context, const ArEngineBayHudScreen())),
                _buildTile(l10n.hudDisplay, Icons.nights_stay, AppColors.accentCyan, () => _go(context, const HudDisplayScreen())),
                _buildTile(l10n.fuelCost, Icons.local_gas_station, AppColors.successGreen, () => _go(context, const FuelCostCalculatorScreen())),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ==================== SHARED UI HELPERS ====================

  Future<void> _go(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  Future<void> _openNetworkMap(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final pick = await showModalBottomSheet<int>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.account_tree),
              title: Text(l10n.ecuScanTree),
              subtitle: Text(l10n.findModulesGateway),
              onTap: () => Navigator.pop(ctx, 0),
            ),
            ListTile(
              leading: const Icon(Icons.hub),
              title: Text(l10n.interactiveBusMap),
              subtitle: Text(l10n.canLinGraph),
              onTap: () => Navigator.pop(ctx, 1),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted || pick == null) return;
    _go(context, pick == 0 ? const MultiEcuTopologyScreen() : const InteractiveCanTopologyScreen());
  }

  Future<void> _openActiveJobPicker(
    BuildContext context,
    ObdState state,
    AppLocalizations l10n,
    bool isAr,
  ) async {
    final jobs = await WorkshopStore.jobs();
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(12),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isAr ? 'تحديد كارت الشغل النشط' : 'Select Active Bay Job Card',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                if (state.activeJobCard != null)
                  TextButton(
                    onPressed: () {
                      state.setActiveJobCard(null);
                      Navigator.pop(ctx);
                    },
                    child: Text(isAr ? 'إلغاء الربط' : 'Unlink'),
                  ),
              ],
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.add_circle_outline, color: AppColors.primaryYellow),
              title: Text(l10n.newJobCard),
              onTap: () async {
                Navigator.pop(ctx);
                await _go(context, const JobCardEditScreen());
                if (mounted) state.refreshWorkshopMetrics();
              },
            ),
            for (final j in jobs.where((j) => j.status != JobStatus.delivered).take(8))
              ListTile(
                leading: const Icon(Icons.assignment),
                title: Text('#${j.id.toUpperCase()} • ${j.customer.isEmpty ? j.plate : j.customer}'),
                subtitle: Text('${j.vehicle} ${j.plate}'),
                trailing: Text(JobCardPdfService.money(j.total)),
                onTap: () {
                  state.setActiveJobCard(j);
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegend(BuildContext context, AppLocalizations l10n) {
    return Row(
      children: [
        const Icon(Icons.shield_outlined, size: 13, color: AppColors.warningOrange),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            l10n.shieldNotTested,
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiCard(String title, String value, Color color, VoidCallback onTap) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
              const SizedBox(height: 4),
              Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTile(String title, IconData icon, Color color, VoidCallback onTap, {bool unverified = true, String? badge}) {
    return Card(
      elevation: 1,
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Stack(
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(color: color.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                      child: Icon(icon, color: color, size: 24),
                    ),
                    const SizedBox(height: 6),
                    Flexible(
                      child: SizedBox(
                        width: double.infinity,
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textWhite),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (unverified)
              const Positioned(top: 6, right: 6, child: Icon(Icons.shield_outlined, size: 13, color: AppColors.warningOrange)),
            if (badge != null)
              Positioned(
                top: 4,
                left: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(color: AppColors.dangerRed, borderRadius: BorderRadius.circular(8)),
                  child: Text(badge, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFullTestHeroCard(BuildContext context, ObdState state, AppLocalizations l10n) {
    final isAr = state.isArabic;
    final vehicle = state.selectedVehicle;
    final vehicleTitle = vehicle != null
        ? (state.isConnected
            ? vehicle.getDisplayName(isAr)
            : l10n.selectedProfileNotConnected(vehicle.getDisplayName(isAr)))
        : l10n.tapToSelectVehicle;

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0D47A1), Color(0xFF1976D2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.accentCyan.withOpacity(0.5), width: 1.5),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _go(context, const FullVehicleTestScreen()),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.speed, color: AppColors.accentCyan, size: 28),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.fullVehicleTest,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primaryYellow,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              '1-CLICK',
                              style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.black),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        vehicleTitle,
                        style: const TextStyle(fontSize: 12, color: AppColors.accentCyan, fontWeight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        l10n.fullScanSubtitle,
                        style: const TextStyle(fontSize: 11, color: Colors.white70),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_ios, color: Colors.white70, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickScanButton(BuildContext context, ObdState state, AppLocalizations l10n) {
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFB800), Color(0xFFFF9100)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            if (!state.isConnected) {
              _showConnectPrompt(context, l10n);
              return;
            }
            _go(context, const QuickScanScreen());
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                const Icon(Icons.bolt, color: Colors.black, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.quickScan30s,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold, color: Colors.black),
                      ),
                      Text(
                        l10n.quickScanSubtitle,
                        style: const TextStyle(fontSize: 11, color: Colors.black87),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios, color: Colors.black, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showConnectPrompt(BuildContext context, AppLocalizations l10n) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.connectAdapterFirst),
        backgroundColor: AppColors.warningOrange,
        action: SnackBarAction(
          label: l10n.connect,
          textColor: Colors.black,
          onPressed: () => _go(context, const ConnectionScreen()),
        ),
      ),
    );
  }
}
