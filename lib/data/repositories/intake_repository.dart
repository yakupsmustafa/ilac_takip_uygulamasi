import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import '../services/service_exception.dart';
import 'family_paths.dart';

/// Bir günün tek bir dozu: ekranın doğrudan gösterebileceği hâli.
class DoseItem {
  const DoseItem({
    required this.medication,
    required this.schedule,
    required this.scheduledAt,
    required this.status,
    this.log,
  });

  final Medication medication;
  final MedicationSchedule schedule;

  /// Planlanan an (o günün tarihi + saat).
  final DateTime scheduledAt;

  /// Alındı / Atlandı / Bekliyor / Alınmadı.
  final DoseStatus status;

  /// O doz için kayıt (yoksa null).
  final IntakeLog? log;

  String get dayKey => Formats.dayKey(scheduledAt);
}

/// Bir günün özeti, ör. ana ekrandaki "3 ilaçtan 2'si alındı".
class DaySummary {
  const DaySummary({
    required this.total,
    required this.taken,
    required this.skipped,
    required this.missed,
    required this.pending,
  });

  factory DaySummary.of(List<DoseItem> doses) => DaySummary(
    total: doses.length,
    taken: doses.where((d) => d.status == DoseStatus.taken).length,
    skipped: doses.where((d) => d.status == DoseStatus.skipped).length,
    missed: doses.where((d) => d.status == DoseStatus.missed).length,
    pending: doses.where((d) => d.status == DoseStatus.pending).length,
  );

  final int total;
  final int taken;
  final int skipped;
  final int missed;
  final int pending;

  bool get allDone => total > 0 && pending == 0 && missed == 0;
}

/// "Aldım" işaretlemenin sonucu.
enum MarkResult {
  /// Yeni kayıt oluşturuldu.
  recorded,

  /// Bu doz zaten "alındı" olarak kayıtlıydı; dokunulmadı (doz kilidi).
  alreadyTaken,
}

/// Alım kayıtları ve "bugünün dozları" (DATA_MODEL.md 3.5).
class IntakeRepository {
  IntakeRepository({FirebaseFirestore? firestore, DateTime Function()? clock})
    : _paths = FamilyPaths(firestore ?? FirebaseFirestore.instance),
      _now = clock ?? DateTime.now;

  final FamilyPaths _paths;
  final DateTime Function() _now;

  FirebaseFirestore get _db => _paths.db;

  // ---------------------------------------------------------------- Yazma

  /// Dozu "alındı" olarak işaretler.
  ///
  /// Aynı doz daha önce "alındı" işaretlendiyse kayda dokunmaz ve
  /// [MarkResult.alreadyTaken] döner (iki kez basmaya karşı doz kilidi).
  /// Daha önce "atlandı" denmişse "alındı"ya çevrilir.
  ///
  /// [uid] oturumdaki kullanıcı, [source] onun rolü olmalıdır (yaşlının
  /// telefonu [IntakeSource.elder], aile paneli [IntakeSource.family]);
  /// güvenlik kuralları uyuşmayan kaydı reddeder.
  Future<MarkResult> markTaken(
    String familyId, {
    required Medication medication,
    required MedicationSchedule schedule,
    required DateTime day,
    required String uid,
    required IntakeSource source,
  }) => _mark(
    familyId,
    medication: medication,
    schedule: schedule,
    day: day,
    uid: uid,
    source: source,
    status: IntakeStatus.taken,
  );

  /// Dozu bilerek "atlandı" olarak işaretler.
  Future<MarkResult> markSkipped(
    String familyId, {
    required Medication medication,
    required MedicationSchedule schedule,
    required DateTime day,
    required String uid,
    required IntakeSource source,
  }) => _mark(
    familyId,
    medication: medication,
    schedule: schedule,
    day: day,
    uid: uid,
    source: source,
    status: IntakeStatus.skipped,
  );

  /// Yanlışlıkla yapılan işaretlemeyi geri alır (kaydı siler).
  /// Yaşlı yalnızca kendi işaretlemesini, aile üyesi her kaydı geri alabilir.
  Future<void> undo(
    String familyId, {
    required MedicationSchedule schedule,
    required DateTime day,
  }) async {
    try {
      final id = IntakeLog.docIdFor(schedule.id, Formats.dayKey(day));
      await _paths.intakeLogs(familyId).doc(id).delete();
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  Future<MarkResult> _mark(
    String familyId, {
    required Medication medication,
    required MedicationSchedule schedule,
    required DateTime day,
    required String uid,
    required IntakeSource source,
    required IntakeStatus status,
  }) async {
    if (schedule.id.isEmpty) {
      throw ArgumentError('Kaydedilmemiş bir saat için işaretleme yapılamaz');
    }
    final log = IntakeLog(
      medicationId: medication.id,
      scheduleId: schedule.id,
      medicationName: medication.displayName,
      scheduledDate: Formats.dayKey(day),
      scheduledTime: schedule.time,
      status: status,
      recordedBy: uid,
      source: source,
    );
    final ref = _paths.intakeLogs(familyId).doc(log.docId);
    try {
      return await _db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        if (snap.exists) {
          final current = IntakeLog.fromMap(snap.data()!);
          if (current.status == IntakeStatus.taken) {
            return MarkResult.alreadyTaken;
          }
          if (current.status == status) return MarkResult.recorded;
          tx.update(ref, {
            'status': status.code,
            'takenAt': FieldValue.serverTimestamp(),
            'recordedBy': uid,
            'source': source.code,
          });
          return MarkResult.recorded;
        }
        tx.set(ref, log.toMap());
        return MarkResult.recorded;
      });
    } catch (e) {
      throw ServiceException.from(e);
    }
  }

  // ---------------------------------------------------------------- Okuma

  /// Belirli bir günün kayıtlarını canlı dinler.
  Stream<List<IntakeLog>> watchLogsForDay(String familyId, DateTime day) =>
      _paths
          .intakeLogs(familyId)
          .where('scheduledDate', isEqualTo: Formats.dayKey(day))
          .snapshots()
          .map((q) => q.docs.map((d) => IntakeLog.fromMap(d.data())).toList());

  /// Kullanım geçmişi: en yeni en üstte. [days] gün geriye gider.
  Stream<List<IntakeLog>> watchHistory(String familyId, {int days = 30}) {
    final from = Formats.dayKey(_now().subtract(Duration(days: days)));
    return _paths
        .intakeLogs(familyId)
        .where('scheduledDate', isGreaterThanOrEqualTo: from)
        .snapshots()
        .map(
          (q) =>
              q.docs.map((d) => IntakeLog.fromMap(d.data())).toList()
                ..sort((a, b) {
                  final byDay = b.scheduledDate.compareTo(a.scheduledDate);
                  return byDay != 0
                      ? byDay
                      : b.scheduledTime.compareTo(a.scheduledTime);
                }),
        );
  }

  /// Bir günün bütün dozlarını (ilaç + saat + kayıt + durum) canlı verir.
  ///
  /// İlaçlar, saatler veya kayıtlar değiştikçe liste yeniden hesaplanır.
  /// "Alınmadı" durumu saat geçtikçe değiştiği için ekran ayrıca dakikada
  /// bir yenilenebilir (bkz. [buildDoses]).
  Stream<List<DoseItem>> watchDosesForDay(String familyId, DateTime day) {
    final meds = _paths
        .medications(familyId)
        .snapshots()
        .map(
          (q) => q.docs.map((d) => Medication.fromMap(d.id, d.data())).toList(),
        );
    final schedules = _paths
        .schedules(familyId)
        .snapshots()
        .map(
          (q) => q.docs
              .map((d) => MedicationSchedule.fromMap(d.id, d.data()))
              .toList(),
        );
    final logs = watchLogsForDay(familyId, day);
    return _combine3(
      meds,
      schedules,
      logs,
      (m, s, l) => buildDoses(
        medications: m,
        schedules: s,
        logs: l,
        day: day,
        now: _now(),
      ),
      nextRefresh: (doses) {
        for (final item in doses) {
          if (item.status == DoseStatus.pending) {
            return item.scheduledAt
                .add(IntakeLog.missedAfter)
                .add(const Duration(seconds: 1))
                .difference(_now());
          }
        }
        return null;
      },
    );
  }

  /// Dozları hesaplayan saf fonksiyon (test edilebilir, ekranlar da
  /// dakikada bir yeniden çağırabilir).
  ///
  /// Sadece aktif ilaçların, o gün geçerli olan aktif saatleri listelenir;
  /// saate göre sıralanır.
  static List<DoseItem> buildDoses({
    required List<Medication> medications,
    required List<MedicationSchedule> schedules,
    required List<IntakeLog> logs,
    required DateTime day,
    DateTime? now,
  }) {
    final medById = {for (final m in medications) m.id: m};
    final logBySchedule = {for (final l in logs) l.scheduleId: l};
    final items = <DoseItem>[];
    for (final s in schedules) {
      final med = medById[s.medicationId];
      if (med == null || !med.active || !s.isDueOn(day)) continue;
      final at = s.scheduledAt(day);
      final log = logBySchedule[s.id];
      items.add(
        DoseItem(
          medication: med,
          schedule: s,
          scheduledAt: at,
          log: log,
          status: IntakeLog.statusFor(log: log, scheduledAt: at, now: now),
        ),
      );
    }
    items.sort((a, b) {
      final byTime = a.scheduledAt.compareTo(b.scheduledAt);
      return byTime != 0
          ? byTime
          : a.medication.displayName.compareTo(b.medication.displayName);
    });
    return items;
  }
}

/// Üç akışın en son değerlerini birleştirir (hepsi en az bir kez değer
/// verdikten sonra).
Stream<R> _combine3<A, B, C, R>(
  Stream<A> a,
  Stream<B> b,
  Stream<C> c,
  R Function(A, B, C) combine, {
  required Duration? Function(R) nextRefresh,
}) {
  late StreamController<R> controller;
  Timer? refresh;
  final subs = <StreamSubscription<Object?>>[];
  A? va;
  B? vb;
  C? vc;
  var ha = false, hb = false, hc = false;

  void emit() {
    if (!ha || !hb || !hc || !controller.hasListener) return;
    refresh?.cancel();
    final value = combine(va as A, vb as B, vc as C);
    controller.add(value);
    final delay = nextRefresh(value);
    if (delay != null) refresh = Timer(delay, emit);
  }

  controller = StreamController<R>(
    onListen: () {
      subs
        ..add(
          a.listen((v) {
            va = v;
            ha = true;
            emit();
          }, onError: controller.addError),
        )
        ..add(
          b.listen((v) {
            vb = v;
            hb = true;
            emit();
          }, onError: controller.addError),
        )
        ..add(
          c.listen((v) {
            vc = v;
            hc = true;
            emit();
          }, onError: controller.addError),
        );
    },
    onCancel: () async {
      refresh?.cancel();
      for (final s in subs) {
        await s.cancel();
      }
    },
  );
  return controller.stream;
}
