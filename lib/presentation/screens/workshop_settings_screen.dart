import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:automotive_scanner/l10n/gen/app_localizations.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/workshop_records.dart';
import '../../data/repositories/workshop_store.dart';
import '../../domain/services/safety_alarm_service.dart';
import '../providers/obd_state.dart';
import 'cloud_backup_screen.dart';
import '../widgets/identity_backup_card.dart';

/// Workshop profile, branding, and safety alarm thresholds screen
class WorkshopSettingsScreen extends StatefulWidget {
  const WorkshopSettingsScreen({Key? key}) : super(key: key);

  @override
  State<WorkshopSettingsScreen> createState() => _WorkshopSettingsScreenState();
}

class _WorkshopSettingsScreenState extends State<WorkshopSettingsScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _engineerController = TextEditingController();
  final TextEditingController _feeController = TextEditingController();

  double _maxCoolant = 103.0;
  double _minVoltage = 11.8;
  double _maxVoltage = 15.2;
  bool _audioAlerts = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _engineerController.dispose();
    _feeController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _nameController.text = prefs.getString('workshop_name') ?? "";
      _phoneController.text = prefs.getString('workshop_phone') ?? "";
      _addressController.text = prefs.getString('workshop_address') ?? "";
      _engineerController.text = prefs.getString('workshop_engineer') ?? "";
      _feeController.text = prefs.getString('inspection_fee') ?? "";

      _maxCoolant = prefs.getDouble('alarm_max_coolant') ?? 103.0;
      _minVoltage = prefs.getDouble('alarm_min_voltage') ?? 11.8;
      _maxVoltage = prefs.getDouble('alarm_max_voltage') ?? 15.2;
      _audioAlerts = prefs.getBool('alarm_audio_enabled') ?? true;

      _isLoading = false;
    });

    final alarmService = SafetyAlarmService();
    alarmService.maxCoolantTemp = _maxCoolant;
    alarmService.minBatteryVoltage = _minVoltage;
    alarmService.maxBatteryVoltage = _maxVoltage;
    alarmService.isAudioEnabled = _audioAlerts;
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('workshop_name', _nameController.text.trim());
    await prefs.setString('workshop_phone', _phoneController.text.trim());
    await prefs.setString('workshop_address', _addressController.text.trim());
    await prefs.setString('workshop_engineer', _engineerController.text.trim());
    await prefs.setString('inspection_fee', _feeController.text.trim());

    await prefs.setDouble('alarm_max_coolant', _maxCoolant);
    await prefs.setDouble('alarm_min_voltage', _minVoltage);
    await prefs.setDouble('alarm_max_voltage', _maxVoltage);
    await prefs.setBool('alarm_audio_enabled', _audioAlerts);

    final alarmService = SafetyAlarmService();
    alarmService.maxCoolantTemp = _maxCoolant;
    alarmService.minBatteryVoltage = _minVoltage;
    alarmService.maxBatteryVoltage = _maxVoltage;
    alarmService.isAudioEnabled = _audioAlerts;

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).workshopBrandingSaved),
          backgroundColor: AppColors.successGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.primaryYellow)),
      );
    }
    final obdState = Provider.of<ObdState>(context);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.workshopSettings),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // AutoSpect Brand Banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1F2633), Color(0xFF141922)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.primaryYellow.withOpacity(0.6), width: 1.5),
              ),
              child: Column(
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.shield_outlined, color: AppColors.primaryYellow, size: 28),
                      SizedBox(width: 8),
                      Text(
                        "AutoSpect",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryYellow,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.suiteTagline,
                    style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.electricBlue.withOpacity(0.5)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.phone, color: AppColors.successGreen, size: 16),
                        const SizedBox(width: 6),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: SelectableText(
                            _phoneController.text,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: const Icon(Icons.copy, color: AppColors.primaryYellow, size: 16),
                          tooltip: l10n.copyNumber,
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: _phoneController.text));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(l10n.phoneCopied)),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Workshop details for PDF reports
            Text(
              l10n.workshopInfoPdf,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primaryYellow),
            ),
            const SizedBox(height: 12),

            _buildTextField(l10n.workshopCenterName, _nameController, Icons.storefront),
            const SizedBox(height: 10),
            Directionality(
              textDirection: TextDirection.ltr,
              child: _buildTextField(l10n.phoneWhatsapp, _phoneController, Icons.phone_android, keyboardType: TextInputType.phone),
            ),
            const SizedBox(height: 10),
            _buildTextField(l10n.workshopAddress, _addressController, Icons.location_on_outlined),
            const SizedBox(height: 10),
            _buildTextField(l10n.defaultInspectionEngineer, _engineerController, Icons.badge_outlined),
            const SizedBox(height: 10),
            _buildTextField(l10n.standardInspectionFee, _feeController, Icons.payments_outlined),
            const SizedBox(height: 10),
            const IdentityBackupCard(),

            const SizedBox(height: 24),

            // Safety thresholds & Alarm limits
            Text(
              l10n.safetyThresholdsAlarms,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primaryYellow),
            ),
            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                children: [
                  Material(
                    type: MaterialType.transparency,
                    child: SwitchListTile(
                    title: Text(l10n.enableAlarmSounds, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(l10n.alarmSoundsSubtitle),
                    value: _audioAlerts,
                    activeColor: AppColors.primaryYellow,
                    onChanged: (val) => setState(() => _audioAlerts = val),
                  ),
                  ),
                  const Divider(),

                  // Coolant temp alarm limit
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(l10n.engineOverheatLimit, style: const TextStyle(fontSize: 14)),
                      Text("${_maxCoolant.toInt()} °C", style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.dangerRed)),
                    ],
                  ),
                  Slider(
                    value: _maxCoolant,
                    min: 95.0,
                    max: 115.0,
                    divisions: 20,
                    activeColor: AppColors.dangerRed,
                    label: "${_maxCoolant.toInt()}°C",
                    onChanged: (val) => setState(() => _maxCoolant = val),
                  ),
                  const SizedBox(height: 10),

                  // Alternator undercharge alarm limit
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(l10n.alternatorLowVoltage, style: const TextStyle(fontSize: 14)),
                      Text("${_minVoltage.toStringAsFixed(1)} V", style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.warningOrange)),
                    ],
                  ),
                  Slider(
                    value: _minVoltage,
                    min: 10.5,
                    max: 12.5,
                    divisions: 20,
                    activeColor: AppColors.warningOrange,
                    label: "${_minVoltage.toStringAsFixed(1)}V",
                    onChanged: (val) => setState(() => _minVoltage = val),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Workshop Focus Mode & Quick-Pick Price Book
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Material(
                    type: MaterialType.transparency,
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        obdState.isArabic ? 'وضع تركيز الورشة (إخفاء المزايا الإضافية)' : 'Workshop Focus Mode',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        obdState.isArabic
                            ? 'يُظهر شاشات الفحص والصيانة والحسابات اليومية فقط ويخفي الأدوات الإضافية'
                            : 'Keep menus focused on daily scan, repair, and billing; hide consumer extras',
                        style: const TextStyle(fontSize: 12),
                      ),
                      value: obdState.workshopFocusMode,
                      activeColor: AppColors.primaryYellow,
                      onChanged: (val) => obdState.setWorkshopFocusMode(val),
                    ),
                  ),
                  const Divider(),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.playlist_add_check),
                    label: Text(
                      obdState.isArabic ? 'إدارة قائمة أسعار القطع والمصنعيات' : 'Manage Parts & Labour Catalog',
                    ),
                    onPressed: () => _openCatalogManager(context, obdState.isArabic),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Cloud Backup & Fleet Sync button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.accentBlue,
                  side: const BorderSide(color: AppColors.accentBlue),
                  minimumSize: const Size.fromHeight(52),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.cloud_sync),
                label: Text(l10n.cloudBackupSync, style: const TextStyle(fontWeight: FontWeight.bold)),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CloudBackupScreen()),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // OBD Adapter & Auto-Connection Persistence Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.bluetooth_connected, color: AppColors.accentCyan, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        l10n.obdAdapterAutoReconnect,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textWhite),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Material(
                    type: MaterialType.transparency,
                    child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      l10n.autoReconnectLaunch,
                      style: const TextStyle(color: AppColors.textWhite, fontSize: 14),
                    ),
                    subtitle: Text(
                      l10n.autoReconnectSubtitle,
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                    ),
                    activeColor: AppColors.accentCyan,
                    value: obdState.isAutoConnectEnabled,
                    onChanged: (val) => obdState.toggleAutoConnect(val),
                  ),
                  ),
                  const Divider(color: AppColors.cardBorder),
                  if (obdState.lastSavedAdapterTarget != null) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                obdState.lastSavedAdapterName ?? l10n.pairedObdAdapter,
                                style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textWhite, fontSize: 13),
                              ),
                              Text(
                                "${obdState.lastSavedAdapterType ?? 'Adapter'}: ${obdState.lastSavedAdapterTarget}",
                                style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        TextButton.icon(
                          icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.dangerRed),
                          label: Text(
                            l10n.forget,
                            style: const TextStyle(color: AppColors.dangerRed, fontSize: 12),
                          ),
                          onPressed: () => obdState.clearSavedAdapter(),
                        ),
                      ],
                    ),
                  ] else ...[
                    Text(
                      l10n.noSavedAdapterYet,
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryYellow,
                  foregroundColor: Colors.black,
                  minimumSize: const Size.fromHeight(52),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.save),
                label: Text(l10n.saveWorkshopSettings, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                onPressed: _saveSettings,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openCatalogManager(BuildContext context, bool isAr) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return FutureBuilder<List<ServiceCatalogItem>>(
              future: WorkshopStore.catalog(),
              builder: (_, snap) {
                final list = snap.data ?? const <ServiceCatalogItem>[];
                return DraggableScrollableSheet(
                  expand: false,
                  initialChildSize: 0.7,
                  builder: (_, sc) => Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isAr ? 'قائمة القطع والمصنعيات' : 'Workshop Parts & Labour Catalog',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            TextButton.icon(
                              icon: const Icon(Icons.add),
                              label: Text(isAr ? 'إضافة' : 'Add'),
                              onPressed: () async {
                                await _showAddCatalogDialog(ctx, isAr);
                                setSheetState(() {});
                              },
                            ),
                          ],
                        ),
                        const Divider(),
                        Expanded(
                          child: ListView.builder(
                            controller: sc,
                            itemCount: list.length,
                            itemBuilder: (_, idx) {
                              final item = list[idx];
                              return ListTile(
                                leading: Icon(item.isLabour ? Icons.build : Icons.settings),
                                title: Text(item.displayName(isAr)),
                                subtitle: Text('${item.category} • ${item.defaultPrice.toStringAsFixed(0)} EGP'),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline, color: AppColors.dangerRed),
                                  onPressed: () async {
                                    await WorkshopStore.deleteCatalogItem(item.id);
                                    setSheetState(() {});
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _showAddCatalogDialog(BuildContext context, bool isAr) async {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    bool isLabour = true;
    await showDialog<void>(
      context: context,
      builder: (dCtx) => StatefulBuilder(
        builder: (dCtx, setD) => AlertDialog(
          title: Text(isAr ? 'بند خدمة / قطعة جديدة' : 'New Catalog Item'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: InputDecoration(labelText: isAr ? 'الاسم' : 'Name')),
              TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: isAr ? 'السعر الافتراضي (ج.م)' : 'Default Price (EGP)')),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(isAr ? 'مصنعية / عمل' : 'Labour item'),
                value: isLabour,
                onChanged: (v) => setD(() => isLabour = v),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dCtx), child: Text(isAr ? 'إلغاء' : 'Cancel')),
            ElevatedButton(
              onPressed: () async {
                final n = nameCtrl.text.trim();
                final p = double.tryParse(priceCtrl.text.trim()) ?? 0;
                if (n.isNotEmpty) {
                  await WorkshopStore.saveCatalogItem(
                    ServiceCatalogItem(
                      id: WorkshopStore.newId(),
                      name: n,
                      isLabour: isLabour,
                      defaultPrice: p < 0 ? 0 : p,
                    ),
                  );
                }
                if (dCtx.mounted) Navigator.pop(dCtx);
              },
              child: Text(isAr ? 'حفظ' : 'Save'),
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    priceCtrl.dispose();
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(color: AppColors.textWhite),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppColors.textMuted),
        prefixIcon: Icon(icon, color: AppColors.primaryYellow, size: 20),
      ),
    );
  }
}
