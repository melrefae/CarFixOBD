import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/customer_dispatch_models.dart';
import '../../data/models/workshop_records.dart';
import '../../data/repositories/workshop_store.dart';
import '../providers/obd_state.dart';
import 'full_vehicle_test_screen.dart';
import 'job_cards_screen.dart';

/// WhatsApp Customer Care & Multi-Stage Diagnostic Dispatch Hub
class CustomerDispatchHubScreen extends StatefulWidget {
  const CustomerDispatchHubScreen({super.key});

  @override
  State<CustomerDispatchHubScreen> createState() => _CustomerDispatchHubScreenState();
}

class _CustomerDispatchHubScreenState extends State<CustomerDispatchHubScreen> {
  final List<CustomerWorkOrder> _orders = [];
  List<ServiceReminder> _dueReminders = [];
  CustomerWorkOrder? _selectedOrder;
  late DispatchStage _activeStage;
  final TextEditingController _messageDraftController = TextEditingController();
  bool _hasLoadedWorkshopData = false;

  @override
  void initState() {
    super.initState();
    _activeStage = DispatchStage.checkIn;
    _loadRealOrders();
  }

  DispatchStage _stageFromJobStatus(JobCard job) {
    switch (job.status) {
      case JobStatus.quote:
        return job.preScan != null ? DispatchStage.diagnosticFindings : DispatchStage.checkIn;
      case JobStatus.approved:
        return DispatchStage.estimateApproval;
      case JobStatus.inProgress:
        return DispatchStage.diagnosticFindings;
      case JobStatus.done:
        return DispatchStage.finalInspectionReport;
      case JobStatus.delivered:
        return DispatchStage.readyForPickup;
    }
  }

  Future<void> _loadRealOrders() async {
    final jobs = await WorkshopStore.jobs();
    final reminders = await WorkshopStore.reminders();
    if (!mounted) return;
    final loadedOrders = <CustomerWorkOrder>[];

    for (final j in jobs) {
      loadedOrders.add(
        CustomerWorkOrder(
          orderId: 'JOB-${j.id.toUpperCase()}',
          customerName: j.customer.trim().isEmpty ? (j.plate.isNotEmpty ? j.plate : 'Workshop Client') : j.customer,
          phoneNumber: j.phone,
          plateNumber: j.plate.trim().isEmpty ? (j.vin.isNotEmpty ? j.vin : '—') : j.plate,
          vehicleModel: j.vehicle.trim().isEmpty ? 'Customer Vehicle' : j.vehicle,
          currentMileageKm: int.tryParse(j.odometerKm.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
          currentStage: _stageFromJobStatus(j),
          activeDtcCount: j.postScan?.dtcs.length ?? j.preScan?.dtcs.length ?? 0,
          estimatedCost: j.total,
          createdAt: j.createdAt,
        ),
      );
    }

    setState(() {
      _hasLoadedWorkshopData = true;
      _orders
        ..clear()
        ..addAll(loadedOrders);
      _dueReminders = reminders.where((r) => !r.completed).toList();
      if (_orders.isNotEmpty) {
        _selectedOrder = _orders.first;
        _activeStage = _selectedOrder!.currentStage;
        _syncDraftMessage();
      } else {
        _selectedOrder = null;
      }
    });
  }

  @override
  void dispose() {
    _messageDraftController.dispose();
    super.dispose();
  }

  void _syncDraftMessage() {
    if (_selectedOrder == null) return;
    final isAr = Provider.of<ObdState>(context, listen: false).isArabic;
    _messageDraftController.text = _selectedOrder!.generateWhatsappMessage(_activeStage, isAr);
  }

  void _dispatchViaWhatsapp() {
    if (_selectedOrder == null) return;
    final text = _messageDraftController.text;
    // Share message text directly via system share sheet / WhatsApp target
    Share.share(
      text,
      subject: "AutoSpect: ${_selectedOrder!.vehicleModel} (${_selectedOrder!.plateNumber})",
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.cardSurface,
        content: Text(
          Provider.of<ObdState>(context, listen: false).isArabic
              ? "تم تجهيز رسالة الواتساب للعميل"
              : "WhatsApp message ready to send",
          style: const TextStyle(color: AppColors.successGreen),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final obdState = Provider.of<ObdState>(context);
    final isAr = obdState.isArabic;

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        title: Text(isAr ? "مركز خدمة ومراسلة العملاء واتساب" : "WhatsApp Customer Care Hub"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: isAr ? 'تحديث' : 'Refresh',
            onPressed: _loadRealOrders,
          ),
          IconButton(
            icon: const Icon(Icons.person_add_alt_1),
            tooltip: isAr ? "إضافة عميل / أمر شغل جديد" : "New Work Order",
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const JobCardEditScreen()));
              _loadRealOrders();
            },
          ),
        ],
      ),
      body: !_hasLoadedWorkshopData
          ? const Center(child: CircularProgressIndicator())
          : _orders.isEmpty
              ? _buildEmptyState(context, isAr)
              : Column(
              children: [
                // Active Work Orders Carousel / Horizontal Selector
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  color: AppColors.cardSurface,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: _orders.map((order) {
                        final isSelected = _selectedOrder?.orderId == order.orderId;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            selected: isSelected,
                            selectedColor: AppColors.primaryYellow,
                            backgroundColor: AppColors.backgroundDark,
                            label: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  order.customerName,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: isSelected ? Colors.black : Colors.white,
                                  ),
                                ),
                                Text(
                                  order.vehicleModel,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isSelected ? Colors.black87 : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            onSelected: (val) {
                              if (val) {
                                setState(() {
                                  _selectedOrder = order;
                                  _activeStage = order.currentStage;
                                  _syncDraftMessage();
                                });
                              }
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),

          if (_selectedOrder != null) ...[
            // Vehicle & Order Overview Card
            Padding(
              padding: const EdgeInsets.all(12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primaryYellow.withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.directions_car, color: AppColors.primaryYellow, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedOrder!.customerName,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                          ),
                          Text(
                            "${_selectedOrder!.vehicleModel} • ${_selectedOrder!.plateNumber}",
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                          Text(
                            Provider.of<ObdState>(context, listen: false).isArabic ? "العداد: ${_selectedOrder!.currentMileageKm} كم | التليفون: ${_selectedOrder!.phoneNumber}" : "Odo: ${_selectedOrder!.currentMileageKm} km | Phone: ${_selectedOrder!.phoneNumber}",
                            style: const TextStyle(fontSize: 11, color: AppColors.accentCyan),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.electricBlue.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _selectedOrder!.orderId,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.electricBlue),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "${_selectedOrder!.estimatedCost.toStringAsFixed(0)} EGP",
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.successGreen),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // 5-Stage Stepper Selector
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: DispatchStage.values.map((stage) {
                  final isCurrent = _activeStage == stage;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      selected: isCurrent,
                      selectedColor: AppColors.successGreen,
                      backgroundColor: AppColors.cardSurface,
                      checkmarkColor: Colors.black,
                      label: Text(
                        _getStageShortName(stage, isAr),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                          color: isCurrent ? Colors.black : Colors.white,
                        ),
                      ),
                      onSelected: (_) {
                        setState(() {
                          _activeStage = stage;
                          _syncDraftMessage();
                        });
                      },
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 10),

            // Live Message Preview Box
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.successGreen.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.chat, color: AppColors.successGreen, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            isAr ? "معاينة رسالة الواتساب للعميل:" : "WhatsApp Message Preview:",
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.successGreen),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: _syncDraftMessage,
                            child: Text(
                              isAr ? "إعادة ضبط" : "Reset Template",
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 1, color: Colors.white12),
                      Expanded(
                        child: TextField(
                          controller: _messageDraftController,
                          maxLines: null,
                          expands: true,
                          style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.textPrimary),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            hintText: "Draft your customer message...",
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Bottom Dispatch Bar
            Padding(
              padding: const EdgeInsets.all(12),
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF25D366), // Official WhatsApp Green
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.send, size: 20),
                        label: Text(
                          isAr ? "إرسال للعميل عبر واتساب" : "Dispatch via WhatsApp",
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                        onPressed: _dispatchViaWhatsapp,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _getStageShortName(DispatchStage stage, bool isArabic) {
    if (isArabic) {
      switch (stage) {
        case DispatchStage.checkIn:
          return "1. الاستلام";
        case DispatchStage.diagnosticFindings:
          return "2. الأعطال";
        case DispatchStage.estimateApproval:
          return "3. المقايسة";
        case DispatchStage.finalInspectionReport:
          return "4. تقرير PDF";
        case DispatchStage.readyForPickup:
          return "5. الاستلام";
      }
    } else {
      switch (stage) {
        case DispatchStage.checkIn:
          return "1. Check-In";
        case DispatchStage.diagnosticFindings:
          return "2. Findings";
        case DispatchStage.estimateApproval:
          return "3. Estimate";
        case DispatchStage.finalInspectionReport:
          return "4. PDF Report";
        case DispatchStage.readyForPickup:
          return "5. Ready";
      }
    }
  }

  void _showAddOrderDialog(BuildContext context, bool isArabic) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final carCtrl = TextEditingController();
    final plateCtrl = TextEditingController();
    final odoCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: AppColors.cardSurface,
          title: Text(isArabic ? "فتح أمر شغل جديد" : "New Customer Work Order"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(labelText: isArabic ? "اسم العميل" : "Customer Name"),
                ),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(labelText: isArabic ? "رقم الهاتف / الواتساب" : "Phone / WhatsApp"),
                ),
                TextField(
                  controller: carCtrl,
                  decoration: InputDecoration(labelText: isArabic ? "موديل وسنة السيارة" : "Vehicle Model & Year"),
                ),
                TextField(
                  controller: plateCtrl,
                  decoration: InputDecoration(labelText: isArabic ? "رقم اللوحة" : "Plate Number"),
                ),
                TextField(
                  controller: odoCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: isArabic ? "قراءة العداد الحالية (كم)" : "Current Odometer (km)"),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text(isArabic ? "إلغاء" : "Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryYellow, foregroundColor: Colors.black),
              onPressed: () async {
                if (nameCtrl.text.trim().isNotEmpty && phoneCtrl.text.trim().isNotEmpty) {
                  final job = JobCard(
                    id: WorkshopStore.newId(),
                    customer: nameCtrl.text.trim(),
                    phone: phoneCtrl.text.trim(),
                    plate: plateCtrl.text.trim(),
                    vehicle: carCtrl.text.trim(),
                    odometerKm: odoCtrl.text.trim(),
                  );
                  await WorkshopStore.saveJob(job);
                  if (mounted) {
                    try {
                      await Provider.of<ObdState>(context, listen: false).refreshWorkshopMetrics();
                    } catch (_) {}
                  }
                  if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                  await _loadRealOrders();
                }
              },
              child: Text(isArabic ? "إنشاء كارت العمل" : "Create Order"),
            ),
          ],
        );
      },
    ).whenComplete(() {
      nameCtrl.dispose();
      phoneCtrl.dispose();
      carCtrl.dispose();
      plateCtrl.dispose();
      odoCtrl.dispose();
    });
  }

  Widget _buildEmptyState(BuildContext context, bool isArabic) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_dueReminders.isNotEmpty) ...[
              Card(
                color: AppColors.warningOrange.withOpacity(0.14),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isArabic ? 'تذكيرات صيانة متابعة (${_dueReminders.length})' : 'Service Follow-Up Reminders (${_dueReminders.length})',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.warningOrange),
                      ),
                      const SizedBox(height: 6),
                      for (final rem in _dueReminders.take(3))
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text('${rem.customer} • ${rem.plate}', style: const TextStyle(fontSize: 12)),
                          subtitle: Text(rem.serviceTitle, style: const TextStyle(fontSize: 11)),
                          trailing: IconButton(
                            icon: const Icon(Icons.chat, size: 18, color: Color(0xFF25D366)),
                            onPressed: () => Share.share(
                              isArabic
                                  ? 'أهلاً يا أستاذ ${rem.customer}، نذكّركم بموعد (${rem.serviceTitle}) لسيارتكم ${rem.vehicle} ${rem.plate}.'
                                  : 'Hello ${rem.customer}, friendly reminder for (${rem.serviceTitle}) on ${rem.vehicle} ${rem.plate}.',
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primaryYellow.withOpacity(0.12),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primaryYellow.withOpacity(0.3), width: 1.5),
              ),
              child: const Icon(
                Icons.assignment_outlined,
                size: 56,
                color: AppColors.primaryYellow,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isArabic ? "لا توجد أوامر شغل نشطة للعملاء" : "No Active Customer Work Orders",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              isArabic
                  ? "أنشئ كارت شغل للعميل لإرسال عرض السعر والفاتورة وتحديثات الإصلاح عبر واتساب."
                  : "Create a job card or run a diagnostic scan to send quotes, repair updates, and invoices via WhatsApp.",
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryYellow,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  icon: const Icon(Icons.person_add_alt_1),
                  label: Text(
                    isArabic ? "تسجيل عميل جديد" : "New Work Order",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: () => _showAddOrderDialog(context, isArabic),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.accentCyan,
                    side: const BorderSide(color: AppColors.accentCyan),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  icon: const Icon(Icons.speed),
                  label: Text(
                    isArabic ? "فحص كمبيوتر" : "Diagnostic Scan",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const FullVehicleTestScreen()),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
