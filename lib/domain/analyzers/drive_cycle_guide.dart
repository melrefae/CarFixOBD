/// Practical OBD-II drive-cycle steps for completing incomplete I/M readiness monitors
/// after repairs or DTC clearing.
class DriveCycleInstruction {
  final String monitorKey;
  final String titleEn;
  final String titleAr;
  final List<String> stepsEn;
  final List<String> stepsAr;

  const DriveCycleInstruction({
    required this.monitorKey,
    required this.titleEn,
    required this.titleAr,
    required this.stepsEn,
    required this.stepsAr,
  });
}

class DriveCycleGuide {
  static const List<DriveCycleInstruction> _guides = [
    DriveCycleInstruction(
      monitorKey: 'catalyst',
      titleEn: 'Catalyst Monitor',
      titleAr: 'مراقب دبة البيئة (Catalyst)',
      stepsEn: [
        'Warm engine to normal operating temp (coolant >= 80 C).',
        'Drive steadily at 70-90 km/h with steady throttle for 5-8 minutes.',
        'Include 1-2 gentle coast-downs without pressing brakes if safe.',
      ],
      stepsAr: [
        'سخّن المحرك لدرجة التشغيل الطبيعية (الحرارة >= 80 م).',
        'قد بسرعة ثابتة 70-90 كم/س ودواسة بنزين مستقرة لمدة 5-8 دقائق.',
        'أدرج تهدئة انسيابية واحدة أو اثنتين برفع القدم عن البنزين بأمان.',
      ],
    ),
    DriveCycleInstruction(
      monitorKey: 'o2',
      titleEn: 'O2 Sensor & Heater',
      titleAr: 'حساس الشكمان وسخان الحساس (O2)',
      stepsEn: [
        'Idle 2-3 minutes after cold start to finish heater check.',
        'Maintain steady cruise around 55-75 km/h for 3-5 minutes in closed loop.',
      ],
      stepsAr: [
        'اترك المحرك على السلانسيه 2-3 دقائق بعد التشغيل لاختبار السخان.',
        'قد بسرعة منتظمة 55-75 كم/س لمدة 3-5 دقائق في وضع Closed Loop.',
      ],
    ),
    DriveCycleInstruction(
      monitorKey: 'evap',
      titleEn: 'EVAP Evaporative System',
      titleAr: 'نظام تبخير البنزين (EVAP)',
      stepsEn: [
        'Fuel tank level should be between 25% and 75% (not completely full or empty).',
        'Avoid sharp acceleration; cruise smoothly at 60-80 km/h then idle 2 minutes.',
        'Some vehicles require an overnight cold-soak before EVAP runs.',
      ],
      stepsAr: [
        'تأكد أن مستوى الوقود بين 25% و75% (غير ممتلئ تماماً ولا فارغ).',
        'تجنب التسارع الحاد، وسِر بسلاسة 60-80 كم/س ثم قف على السلانسيه دقيقتين.',
        'بعض السيارات تحتاج وقوف بارد لعدة ساعات لتفعيل فحص EVAP.',
      ],
    ),
    DriveCycleInstruction(
      monitorKey: 'egr',
      titleEn: 'EGR / VVT Flow Monitor',
      titleAr: 'نظام إعادة تدوير العادم / الكامات (EGR/VVT)',
      stepsEn: [
        'Accelerate smoothly under light load up to 70 km/h.',
        'Decelerate with foot completely off accelerator for 5-8 seconds.',
      ],
      stepsAr: [
        'تسارع بسلاسة تحت حمل خفيف حتى 70 كم/س.',
        'ارفع قدمك تماماً عن البنزين للتباطؤ 5-8 ثوانٍ.',
      ],
    ),
    DriveCycleInstruction(
      monitorKey: 'misfire',
      titleEn: 'Misfire / Fuel System (Continuous)',
      titleAr: 'فحص التقطيع والوقود (المستمر)',
      stepsEn: [
        'Start engine and let idle cleanly with A/C off for 2 minutes, then A/C on for 2 minutes.',
        'Check Mode 06 misfire counters if monitor stays incomplete.',
      ],
      stepsAr: [
        'شغّل المحرك على السلانسيه دقيقتين بدون تكييف ثم دقيقتين مع التكييف.',
        'راجع عدادات Mode 06 للتقطيع إذا استمرت الحالة غير مكتملة.',
      ],
    ),
  ];

  static DriveCycleInstruction? matchMonitor(String monitorName) {
    final lower = monitorName.toLowerCase();
    if (lower.contains('cat')) return _guides[0];
    if (lower.contains('o2') || lower.contains('oxygen')) return _guides[1];
    if (lower.contains('evap')) return _guides[2];
    if (lower.contains('egr') || lower.contains('vvt')) return _guides[3];
    if (lower.contains('misfire') || lower.contains('fuel')) return _guides[4];
    return null;
  }

  static List<DriveCycleInstruction> forIncompleteNames(Iterable<String> names) {
    final seen = <String>{};
    final out = <DriveCycleInstruction>[];
    for (final n in names) {
      final g = matchMonitor(n);
      if (g != null && seen.add(g.monitorKey)) {
        out.add(g);
      }
    }
    return out;
  }
}
