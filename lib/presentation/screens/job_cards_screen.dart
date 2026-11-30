import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:automotive_scanner/l10n/gen/app_localizations.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/search_match.dart';
import '../../data/models/inspection_report.dart';
import '../../data/models/workshop_records.dart';
import '../../data/repositories/workshop_store.dart';
import '../../domain/services/job_card_pdf_service.dart';
import '../providers/obd_state.dart';

const _statusEn = ['Quote', 'Approved', 'In progress', 'Done', 'Delivered'];
const _statusAr = ['عرض سعر', 'تمت الموافقة', 'قيد التنفيذ', 'تم', 'تم التسليم'];

class JobCardsScreen extends StatefulWidget {
  final List<JobCard>? testJobs;
  final String initialFilter;
  const JobCardsScreen({super.key, this.testJobs, this.initialFilter = 'all'});
  @override
  State<JobCardsScreen> createState() => _JobCardsScreenState();
}

class _JobCardsScreenState extends State<JobCardsScreen> {
  List<JobCard> _jobs = [];
  bool _loading = true;
  String _q = '';
  late String _filter = widget.initialFilter; // all | open | unpaid | delivered
  bool get _isAr {
    try {
      return Provider.of<ObdState>(context, listen: false).isArabic;
    } catch (_) {
      return Localizations.localeOf(context).languageCode == 'ar';
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = widget.testJobs ?? await WorkshopStore.jobs();
    if (mounted) setState(() { _jobs = l; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final openCount = _jobs.where((j) => j.status != JobStatus.delivered).length;
    final unpaidTotal = _jobs
        .where((j) => j.status != JobStatus.quote)
        .fold(0.0, (s, j) => s + j.balanceDue);
    final filtered = _jobs.where((j) {
      if (_filter == 'open' && j.status == JobStatus.delivered) return false;
      if (_filter == 'unpaid' && j.balanceDue <= 0.01) return false;
      if (_filter == 'delivered' && j.status != JobStatus.delivered) return false;
      return SearchMatch.matches(_q, [j.plate, j.vin, j.customer, j.phone, j.vehicle]);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).jobCardsQuotes)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const JobCardEditScreen()));
          _load();
        },
        icon: const Icon(Icons.add),
        label: Text(AppLocalizations.of(context).newJobCard),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _jobs.isEmpty
              ? Center(child: Text(AppLocalizations.of(context).noJobCardsYet))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_isAr ? 'كروت مفتوحة' : 'Open Jobs', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                                  Text('$openCount', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primaryYellow)),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_isAr ? 'متبقي تحصيل' : 'Balance Due', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                                  Text(JobCardPdfService.money(unpaidTotal), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.accentCyan)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      decoration: InputDecoration(prefixIcon: const Icon(Icons.search), labelText: AppLocalizations.of(context).searchPlateCustomerPhone),
                      onChanged: (v) => setState(() => _q = v),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final f in [
                            ('all', _isAr ? 'الكل' : 'All'),
                            ('open', _isAr ? 'نشط' : 'Open'),
                            ('unpaid', _isAr ? 'متبقي سداد' : 'Unpaid'),
                            ('delivered', _isAr ? 'مُسلّم' : 'Delivered'),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(f.$2),
                                selected: _filter == f.$1,
                                onSelected: (_) => setState(() => _filter = f.$1),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final j in filtered)
                      Card(
                        child: ListTile(
                          title: Text('${j.plate.isEmpty ? "-" : j.plate}  ${j.customer}'),
                          subtitle: Text(
                            '${j.vehicle}${j.vin.isNotEmpty ? " • ${j.vin}" : ""}\n'
                            '${(_isAr ? _statusAr : _statusEn)[j.status.index]}  |  ${j.createdAt.toIso8601String().substring(0, 10)}'
                            '${j.preScan != null && j.postScan != null ? "  |  Pre/Post ✓" : (j.preScan != null ? "  |  Pre-Scan" : "")}',
                          ),
                          isThreeLine: true,
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(JobCardPdfService.money(j.total), style: const TextStyle(fontWeight: FontWeight.bold)),
                              if (j.paidAmount > 0)
                                Text(
                                  j.isPaid
                                      ? (_isAr ? 'خالص' : 'Paid')
                                      : (_isAr ? 'باقي ${j.balanceDue.toStringAsFixed(0)}' : 'Due ${j.balanceDue.toStringAsFixed(0)}'),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: j.isPaid ? AppColors.successGreen : AppColors.warningOrange,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                            ],
                          ),
                          onTap: () async {
                            await Navigator.push(context, MaterialPageRoute(builder: (_) => JobCardEditScreen(job: j)));
                            _load();
                          },
                        ),
                      ),
                  ],
                ),
    );
  }
}

class JobCardEditScreen extends StatefulWidget {
  final JobCard? job;
  final InspectionRecord? prefill;
  final InspectionReport? reportPrefill;
  const JobCardEditScreen({super.key, this.job, this.prefill, this.reportPrefill});
  @override
  State<JobCardEditScreen> createState() => _JobCardEditScreenState();
}

class _JobCardEditScreenState extends State<JobCardEditScreen> {
  late JobCard _j;
  late String _savedSnapshot;
  final ImagePicker _picker = ImagePicker();
  bool get _isAr => AppLocalizations.of(context).localeName == 'ar';
  bool get _isDirty => jsonEncode(_j.toJson()) != _savedSnapshot;

  @override
  void initState() {
    super.initState();
    if (widget.job != null) {
      _j = JobCard.fromJson(widget.job!.toJson());
    } else if (widget.reportPrefill != null) {
      final r = widget.reportPrefill!;
      final dtcSummary = r.dtcsFound
          .map((d) => '${d.code}${d.title.isNotEmpty ? ': ${d.title}' : ''}')
          .join('\n');
      _j = JobCard(
        id: WorkshopStore.newId(),
        plate: r.plateNumber,
        vin: r.vin == 'N/A' ? '' : r.vin,
        customer: r.customerName,
        phone: r.customerPhone,
        vehicle: r.vehicleMakeModel,
        complaint: dtcSummary,
        findings: r.mechanicNotes,
        inspectionId: r.id,
        preScan: ScanSnapshot(
          timestamp: r.timestamp,
          vin: r.vin == 'N/A' ? '' : r.vin,
          dtcs: r.dtcsFound.map((d) => d.code).toList(),
          milOn: r.milStatusOn,
          batteryVoltage: r.batteryVoltage,
          note: 'Quick Scan Pre-Repair',
        ),
      );
    } else {
      final p = widget.prefill;
      _j = JobCard(
        id: WorkshopStore.newId(),
        plate: p?.plate ?? '',
        vin: p?.vin ?? '',
        customer: p?.customer ?? '',
        vehicle: p?.vehicleName ?? '',
        odometerKm: (p?.extra['mileageKm'] ?? '').toString(),
        inspectionId: p?.id,
      );
    }
    _savedSnapshot = jsonEncode(_j.toJson());
  }

  Future<void> _save() async {
    await WorkshopStore.saveJob(_j);
    _savedSnapshot = jsonEncode(_j.toJson());
    try {
      if (mounted) {
        final state = Provider.of<ObdState>(context, listen: false);
        await state.refreshWorkshopMetrics();
      }
    } catch (_) {}
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).saved)));
    }
  }

  Future<void> _confirmDelete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.delete),
        content: Text(_isAr
            ? 'هل تريد حذف كارت الشغل نهائياً؟'
            : 'Delete this job card permanently?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.delete)),
        ],
      ),
    );
    if (confirmed == true) {
      await WorkshopStore.deleteJob(_j.id);
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _confirmDiscardAndPop() async {
    final l10n = AppLocalizations.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_isAr ? 'تغييرات غير محفوظة' : 'Unsaved Changes'),
        content: Text(_isAr
            ? 'لديك تعديلات غير محفوظة على كارت الشغل. هل تريد الخروج بدون حفظ؟'
            : 'You have unsaved changes on this job card. Leave without saving?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(_isAr ? 'تجاهل' : 'Discard'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  /// Digits only; Egyptian local numbers (01xxxxxxxxx) become 20 + number without the leading 0.
  static String waNumber(String raw) {
    var d = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (d.startsWith('00')) d = d.substring(2);
    if (d.startsWith('01') && d.length == 11) d = '20${d.substring(1)}';
    return d;
  }

  static String waText(JobCard j, bool invoice) {
    final b = StringBuffer()
      ..writeln(invoice ? 'Invoice' : 'Quote')
      ..writeln('${j.vehicle} ${j.plate}'.trim())
      ..writeln('Total: ${JobCardPdfService.money(j.total)}')
      ..writeln('PDF attached.');
    return b.toString();
  }

  Future<void> _whatsapp(bool invoice) async {
    await _save();
    final num = waNumber(_j.phone);
    if (num.length < 10) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).enterTheCustomerPhoneFirst)));
      }
      return;
    }
    // WhatsApp links cannot attach files, so open the chat with the text, then the share sheet carries the PDF.
    final uri = Uri.parse('https://wa.me/$num?text=${Uri.encodeComponent(waText(_j, invoice))}');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).couldNotOpenWhatsapp)));
      return;
    }
    await Future<void>.delayed(const Duration(seconds: 1));
    await JobCardPdfService.share(_j, invoice: invoice);
  }

  double _parseNonNeg(String raw) {
    final v = double.tryParse(raw.trim());
    if (v == null || v.isNaN || v < 0) return 0;
    return v;
  }

  Widget _f(String label, String init, void Function(String) on, {bool num = false, int lines = 1, TextInputType? type}) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: TextFormField(
          initialValue: init,
          maxLines: lines,
          keyboardType: type ?? (num ? const TextInputType.numberWithOptions(decimal: true) : null),
          decoration: InputDecoration(labelText: label, isDense: true),
          onChanged: (v) => setState(() => on(v)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final names = _isAr ? _statusAr : _statusEn;
    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscardAndPop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(AppLocalizations.of(context).jobCard),
          actions: [
            if (widget.job != null)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: _confirmDelete,
              ),
            IconButton(icon: const Icon(Icons.save), onPressed: _save),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            _f(AppLocalizations.of(context).customer, _j.customer, (v) => _j.customer = v),
            _f(AppLocalizations.of(context).phoneWhatsapp, _j.phone, (v) => _j.phone = v, type: TextInputType.phone),
            Row(children: [
              Expanded(child: _f(AppLocalizations.of(context).plate, _j.plate, (v) => _j.plate = v)),
              const SizedBox(width: 8),
              Expanded(child: _f(AppLocalizations.of(context).odometerKm, _j.odometerKm, (v) => _j.odometerKm = v, num: true)),
            ]),
            _f(AppLocalizations.of(context).vehicle, _j.vehicle, (v) => _j.vehicle = v),
            _f(AppLocalizations.of(context).complaint, _j.complaint, (v) => _j.complaint = v, lines: 2),
            _f(AppLocalizations.of(context).findingsWorkDone, _j.findings, (v) => _j.findings = v, lines: 2),
            DropdownButtonFormField<JobStatus>(
              value: _j.status,
              decoration: InputDecoration(labelText: AppLocalizations.of(context).status, isDense: true),
              items: [for (final s in JobStatus.values) DropdownMenuItem(value: s, child: Text(names[s.index]))],
              onChanged: (v) => setState(() => _j.status = v ?? _j.status),
            ),
            const SizedBox(height: 12),
            Text(AppLocalizations.of(context).partsAndLabourEgp, style: const TextStyle(fontWeight: FontWeight.bold)),
            for (int i = 0; i < _j.items.length; i++) _line(i),
            Wrap(spacing: 4, children: [
              TextButton.icon(onPressed: () => setState(() => _j.items.add(JobLineItem())), icon: const Icon(Icons.add), label: Text(AppLocalizations.of(context).part)),
              TextButton.icon(onPressed: () => setState(() => _j.items.add(JobLineItem(isLabour: true))), icon: const Icon(Icons.build), label: Text(AppLocalizations.of(context).labour)),
              TextButton.icon(onPressed: _pickCatalogItem, icon: const Icon(Icons.playlist_add), label: Text(_isAr ? 'قائمة الأسعار' : 'Catalog')),
            ]),
            Row(children: [
              Expanded(child: _f(AppLocalizations.of(context).discountEgp, _j.discount == 0 ? '' : _j.discount.toString(), (v) => _j.discount = _parseNonNeg(v), num: true)),
              const SizedBox(width: 8),
              Expanded(child: _f(AppLocalizations.of(context).vatIfAny, _j.vatPercent == 0 ? '' : _j.vatPercent.toString(), (v) => _j.vatPercent = _parseNonNeg(v), num: true)),
            ]),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${AppLocalizations.of(context).parts}: ${JobCardPdfService.money(_j.partsTotal)}'),
                  Text('${AppLocalizations.of(context).labour}: ${JobCardPdfService.money(_j.labourTotal)}'),
                  if (_j.discount > 0) Text('${AppLocalizations.of(context).discount}: -${JobCardPdfService.money(_j.discount)}'),
                  if (_j.vatPercent > 0) Text('${AppLocalizations.of(context).vatLabel}: ${JobCardPdfService.money(_j.vat)}'),
                  Text('${AppLocalizations.of(context).total}: ${JobCardPdfService.money(_j.total)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  if (_j.paidAmount > 0) ...[
                    const SizedBox(height: 2),
                    Text(
                      '${_isAr ? "المدفوع" : "Paid"} (${_j.paymentMethod.toUpperCase()}): ${JobCardPdfService.money(_j.paidAmount)}',
                      style: const TextStyle(color: AppColors.successGreen, fontSize: 12),
                    ),
                    Text(
                      '${_isAr ? "المتبقي" : "Balance Due"}: ${JobCardPdfService.money(_j.balanceDue)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _j.isPaid ? AppColors.successGreen : AppColors.warningOrange,
                      ),
                    ),
                  ],
                ]),
              ),
            ),
            const SizedBox(height: 8),
            // Payments & Deposit Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_isAr ? 'المدفوعات والتحصيل' : 'Payments & Balance', style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _f(
                            _isAr ? 'المبلغ المدفوع (ج.م)' : 'Paid Amount (EGP)',
                            _j.paidAmount == 0 ? '' : _j.paidAmount.toString(),
                            (v) => _j.paidAmount = _parseNonNeg(v),
                            num: true,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: const ['cash', 'instapay', 'card'].contains(_j.paymentMethod) ? _j.paymentMethod : 'cash',
                            decoration: InputDecoration(labelText: _isAr ? 'طريقة الدفع' : 'Method', isDense: true),
                            items: [
                              DropdownMenuItem(value: 'cash', child: Text(_isAr ? 'كاش' : 'Cash')),
                              DropdownMenuItem(value: 'instapay', child: Text(_isAr ? 'إنستا باي' : 'InstaPay')),
                              DropdownMenuItem(value: 'card', child: Text(_isAr ? 'فيزا / كارت' : 'Card')),
                            ],
                            onChanged: (v) => setState(() => _j.paymentMethod = v ?? 'cash'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Pre-Scan vs Post-Scan Repair Verification Card
            _buildPrePostScanCard(),
            const SizedBox(height: 8),
            // VIN, Photos & Customer Approval Card
            _buildPhotosAndApprovalCard(),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.event_repeat),
              label: Text(_isAr ? 'جدولة تنبيه صيانة قادمة (+5,000 كم)' : 'Schedule Next Service Reminder'),
              onPressed: _scheduleServiceReminder,
            ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: ElevatedButton.icon(onPressed: () async { await _save(); await JobCardPdfService.share(_j, invoice: false); }, icon: const Icon(Icons.description), label: Text(AppLocalizations.of(context).quotePdf))),
              const SizedBox(width: 8),
              Expanded(child: ElevatedButton.icon(onPressed: () async { await _save(); await JobCardPdfService.share(_j, invoice: true); }, icon: const Icon(Icons.receipt_long), label: Text(AppLocalizations.of(context).invoicePdf))),
            ]),
            Row(children: [
              Expanded(child: OutlinedButton.icon(onPressed: () => _whatsapp(false), icon: const Icon(Icons.chat), label: Text(AppLocalizations.of(context).whatsappQuote))),
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton.icon(onPressed: () => _whatsapp(true), icon: const Icon(Icons.chat), label: Text(AppLocalizations.of(context).whatsappInvoice))),
            ]),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildPrePostScanCard() {
    final diff = _j.preVsPostDiff();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isAr ? 'توثيق الفحص قبل وبعد الإصلاح' : 'Pre-Scan vs Post-Scan Proof',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            if (_j.preScan != null)
              Text(
                'Pre (${_j.preScan!.timestamp.toIso8601String().substring(0, 16).replaceFirst("T", " ")}): '
                '${_j.preScan!.dtcs.isEmpty ? (_isAr ? "لا أعطال" : "Clean") : _j.preScan!.dtcs.join(", ")}',
                style: const TextStyle(fontSize: 12, color: AppColors.warningOrange),
              ),
            if (_j.postScan != null)
              Text(
                'Post (${_j.postScan!.timestamp.toIso8601String().substring(0, 16).replaceFirst("T", " ")}): '
                '${_j.postScan!.dtcs.isEmpty ? (_isAr ? "سليم بدون أعطال" : "Verified Clean") : _j.postScan!.dtcs.join(", ")}',
                style: const TextStyle(fontSize: 12, color: AppColors.successGreen),
              ),
            if (diff != null && diff.resolvedDtcs.isNotEmpty)
              Text(
                '${_isAr ? "تم حل" : "Resolved"}: ${diff.resolvedDtcs.join(", ")}',
                style: const TextStyle(fontSize: 12, color: AppColors.accentCyan),
              ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _attachLiveScan(isPostScan: false),
                    child: Text(_isAr ? 'حفظ كـ Pre-Scan' : 'Capture Pre-Scan', style: const TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _attachLiveScan(isPostScan: true),
                    child: Text(_isAr ? 'حفظ كـ Post-Scan' : 'Capture Post-Scan', style: const TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotosAndApprovalCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _f('VIN', _j.vin, (v) => _j.vin = v.toUpperCase()),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_isAr ? 'صور الإصلاح وموافقة العميل' : 'Repair Photos & Approval', style: const TextStyle(fontWeight: FontWeight.bold)),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.photo_camera, size: 20),
                      tooltip: AppLocalizations.of(context).camera,
                      onPressed: () => _pickRepairPhoto(ImageSource.camera),
                    ),
                    IconButton(
                      icon: const Icon(Icons.photo_library, size: 20),
                      tooltip: AppLocalizations.of(context).gallery,
                      onPressed: () => _pickRepairPhoto(ImageSource.gallery),
                    ),
                  ],
                ),
              ],
            ),
            if (_j.photoPaths.isNotEmpty) ...[
              SizedBox(
                height: 68,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _j.photoPaths.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final path = _j.photoPaths[idx];
                    return Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: File(path).existsSync()
                              ? Image.file(File(path), width: 68, height: 68, fit: BoxFit.cover)
                              : Container(width: 68, height: 68, color: Colors.black26, child: const Icon(Icons.broken_image)),
                        ),
                        Positioned(
                          right: 0,
                          top: 0,
                          child: InkWell(
                            onTap: () => setState(() => _j.photoPaths.removeAt(idx)),
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              color: Colors.black54,
                              child: const Icon(Icons.delete_outline, size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                Expanded(
                  child: _f(_isAr ? 'تأكيد موافقة العميل' : 'Customer Approval Note', _j.approvalNote, (v) => _j.approvalNote = v),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(
                    Icons.verified_user,
                    color: _j.approvedAt != null ? AppColors.successGreen : AppColors.primaryYellow,
                  ),
                  tooltip: _isAr ? 'تسجيل وقت الموافقة' : 'Stamp Approval Time',
                  onPressed: () {
                    setState(() {
                      _j.approvedAt = DateTime.now();
                      if (_j.status == JobStatus.quote) {
                        _j.status = JobStatus.approved;
                      }
                      if (_j.approvalNote.trim().isEmpty) {
                        _j.approvalNote = _isAr ? 'تمت موافقة العميل' : 'Approved by customer';
                      }
                    });
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _attachLiveScan({required bool isPostScan}) {
    ObdState? state;
    try {
      state = Provider.of<ObdState>(context, listen: false);
    } catch (_) {}
    if (state == null) return;
    final snap = state.captureCurrentScanSnapshot();
    setState(() {
      if (_j.vin.isEmpty && snap.vin.isNotEmpty) _j.vin = snap.vin;
      if (isPostScan) {
        _j.postScan = snap;
      } else {
        _j.preScan = snap;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(isPostScan ? (_isAr ? 'تم التقاط Post-Scan' : 'Captured Post-Scan snapshot') : (_isAr ? 'تم التقاط Pre-Scan' : 'Captured Pre-Scan snapshot'))),
    );
  }

  Future<void> _pickCatalogItem() async {
    final items = await WorkshopStore.catalog();
    if (!mounted) return;
    final picked = await showModalBottomSheet<ServiceCatalogItem>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(12),
          children: [
            Text(
              _isAr ? 'اختيار من قائمة القطع والمصنعيات' : 'Pick from Workshop Catalog',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 8),
            for (final c in items)
              ListTile(
                leading: Icon(c.isLabour ? Icons.build : Icons.settings),
                title: Text(c.displayName(_isAr)),
                subtitle: Text(c.category),
                trailing: Text(JobCardPdfService.money(c.defaultPrice)),
                onTap: () => Navigator.pop(ctx, c),
              ),
          ],
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() => _j.items.add(picked.toLineItem(isAr: _isAr)));
    }
  }

  Future<void> _pickRepairPhoto(ImageSource source) async {
    try {
      final f = await _picker.pickImage(source: source, imageQuality: 75);
      if (f != null && mounted) {
        setState(() => _j.photoPaths.add(f.path));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).couldNotOpenTheCamera)));
      }
    }
  }

  Future<void> _scheduleServiceReminder() async {
    final baseKm = int.tryParse(_j.odometerKm.replaceAll(RegExp(r'[^0-9]'), ''));
    final kmCtrl = TextEditingController(text: baseKm != null ? '${baseKm + 5000}' : '');
    final titleCtrl = TextEditingController(text: _isAr ? 'صيانة دورية / تغيير زيت' : 'Routine Service / Oil Change');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_isAr ? 'جدولة تذكير صيانة' : 'Schedule Service Reminder'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, decoration: InputDecoration(labelText: _isAr ? 'نوع الصيانة' : 'Service')),
            TextField(controller: kmCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: _isAr ? 'العداد المستهدف (كم)' : 'Due Odometer (km)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(AppLocalizations.of(context).cancel)),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: Text(AppLocalizations.of(context).saved)),
        ],
      ),
    );
    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      final rem = ServiceReminder(
        id: WorkshopStore.newId(),
        jobId: _j.id,
        customer: _j.customer,
        phone: _j.phone,
        plate: _j.plate,
        vehicle: _j.vehicle,
        serviceTitle: titleCtrl.text.trim(),
        dueOdometerKm: int.tryParse(kmCtrl.text.trim()),
        dueDate: DateTime.now().add(const Duration(days: 90)),
      );
      await WorkshopStore.saveReminder(rem);
      try {
        if (mounted) await Provider.of<ObdState>(context, listen: false).refreshWorkshopMetrics();
      } catch (_) {}
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_isAr ? 'تم حفظ تذكير الصيانة' : 'Service reminder scheduled')),
        );
      }
    }
    kmCtrl.dispose();
    titleCtrl.dispose();
  }

  Widget _line(int i) {
    final it = _j.items[i];
    return Card(
      key: ObjectKey(it),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(children: [
          Row(children: [
            Icon(it.isLabour ? Icons.build : Icons.settings, size: 18),
            const SizedBox(width: 6),
            Expanded(child: TextFormField(initialValue: it.description, decoration: InputDecoration(hintText: it.isLabour ? AppLocalizations.of(context).labourDescription : AppLocalizations.of(context).partName, isDense: true), onChanged: (v) => setState(() => it.description = v))),
            IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() => _j.items.removeAt(i))),
          ]),
          Row(children: [
            Expanded(child: TextFormField(initialValue: it.qty.toString(), keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: AppLocalizations.of(context).qty, isDense: true), onChanged: (v) => setState(() => it.qty = _parseNonNeg(v)))),
            const SizedBox(width: 8),
            Expanded(child: TextFormField(initialValue: it.unitPrice == 0 ? '' : it.unitPrice.toString(), keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: AppLocalizations.of(context).unitPrice, isDense: true), onChanged: (v) => setState(() => it.unitPrice = _parseNonNeg(v)))),
            const SizedBox(width: 8),
            Text(it.total.toStringAsFixed(2)),
          ]),
        ]),
      ),
    );
  }
}
