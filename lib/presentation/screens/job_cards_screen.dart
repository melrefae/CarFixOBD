import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:automotive_scanner/l10n/gen/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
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
  const JobCardsScreen({super.key, this.testJobs});
  @override
  State<JobCardsScreen> createState() => _JobCardsScreenState();
}

class _JobCardsScreenState extends State<JobCardsScreen> {
  List<JobCard> _jobs = [];
  bool _loading = true;
  String _q = '';
  bool get _isAr => Provider.of<ObdState>(context, listen: false).isArabic;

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
                    TextField(
                      decoration: InputDecoration(prefixIcon: const Icon(Icons.search), labelText: AppLocalizations.of(context).searchPlateCustomerPhone),
                      onChanged: (v) => setState(() => _q = v),
                    ),
                    const SizedBox(height: 10),
                    for (final j in _jobs.where((j) => SearchMatch.matches(_q, [j.plate, j.customer, j.phone, j.vehicle])))
                      Card(
                        child: ListTile(
                          title: Text('${j.plate.isEmpty ? "-" : j.plate}  ${j.customer}'),
                          subtitle: Text('${j.vehicle}\n${(_isAr ? _statusAr : _statusEn)[j.status.index]}  |  ${j.createdAt.toIso8601String().substring(0, 10)}'),
                          isThreeLine: true,
                          trailing: Text(JobCardPdfService.money(j.total), style: const TextStyle(fontWeight: FontWeight.bold)),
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
        customer: r.customerName,
        phone: r.customerPhone,
        vehicle: r.vehicleMakeModel,
        complaint: dtcSummary,
        findings: r.mechanicNotes,
        inspectionId: r.id,
      );
    } else {
      final p = widget.prefill;
      _j = JobCard(
        id: WorkshopStore.newId(),
        plate: p?.plate ?? '',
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
            Row(children: [
              TextButton.icon(onPressed: () => setState(() => _j.items.add(JobLineItem())), icon: const Icon(Icons.add), label: Text(AppLocalizations.of(context).part)),
              TextButton.icon(onPressed: () => setState(() => _j.items.add(JobLineItem(isLabour: true))), icon: const Icon(Icons.build), label: Text(AppLocalizations.of(context).labour)),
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
                ]),
              ),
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
