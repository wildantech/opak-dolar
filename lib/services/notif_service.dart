import 'dart:async';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';
import 'config.dart';

class NotifService {
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static Timer? _timer;
  static int _notifIdCounter = 100;

  static Future<void> init() async {
    if (_initialized) return;
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidInit);
    await _plugin.initialize(settings);

    final androidImpl = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
    _initialized = true;
  }

  static Future<void> showAlert({
    required String title,
    required String body,
  }) async {
    await init();
    const androidDetails = AndroidNotificationDetails(
      'opak_dolar_aktivitas',
      'Aktivitas Produksi Opak Dolar',
      channelDescription: 'Notifikasi pengambilan bahan, batch baru, dan hasil produksi',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
    );
    const details = NotificationDetails(android: androidDetails);
    _notifIdCounter = (_notifIdCounter + 1) % 900000 + 100;
    await _plugin.show(_notifIdCounter, title, body, details);
  }

  static void startWatchingBatches({
    required String cabang,
    required String currentUserName,
    required bool isBos,
    void Function(String title, String body)? onInAppBanner,
  }) {
    stopWatching();
    _pollOnce(
      cabang: cabang,
      currentUserName: currentUserName,
      isBos: isBos,
      onInAppBanner: onInAppBanner,
    );
    _timer = Timer.periodic(AppConfig.notifPollInterval, (_) {
      _pollOnce(
        cabang: cabang,
        currentUserName: currentUserName,
        isBos: isBos,
        onInAppBanner: onInAppBanner,
      );
    });
  }

  static void stopWatching() {
    _timer?.cancel();
    _timer = null;
  }

  static Future<void> _pollOnce({
    required String cabang,
    required String currentUserName,
    required bool isBos,
    void Function(String title, String body)? onInAppBanner,
  }) async {
    final res = await ApiService.get('getDashboardBos', cabang: cabang);
    if (res['status'] != 'success') return;

    final List<dynamic> batches = (res['data']?['riwayat_batch'] ?? []) as List<dynamic>;
    if (batches.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final seenKey = 'seen_batch_signatures_$cabang';
    final seenList = prefs.getStringList(seenKey) ?? <String>[];
    final isFirstBaseline = seenList.isEmpty;

    final updatedSeen = <String>{...seenList};

    for (final raw in batches) {
      final b = Map<String, dynamic>.from(raw as Map);
      final batchId = (b['batch_id'] ?? '').toString();
      final status = (b['status'] ?? '').toString();
      final singkong = (b['total_singkong_kg'] ?? 0).toString();
      final jagung = (b['total_jagung_kg'] ?? 0).toString();
      final hasil = (b['hasil_opak_kg'] ?? 0).toString();
      final actor = (b['diinput_oleh'] ?? b['diselesaikan_oleh'] ?? 'Tim Produksi').toString();

      final sig = '$batchId|$status|$singkong|$jagung|$hasil';
      if (updatedSeen.contains(sig)) continue;
      updatedSeen.add(sig);

      if (isFirstBaseline) continue;
      if (!isBos && actor.toLowerCase() == currentUserName.toLowerCase()) continue;

      String title = 'Update Batch $batchId';
      String body = 'Bahan: $singkong Kg singkong, $jagung Kg jagung ($actor)';

      if (status == 'SELESAI') {
        title = 'Batch $batchId Selesai';
        body = 'Hasil opak: $hasil Kg (${b['hasil_bal'] ?? 0} Bal + ${b['sisa_kg'] ?? 0} Kg)';
      } else {
        title = isBos
            ? 'Ambil Barang / Batch $batchId'
            : '$actor Mengambil Bahan ($batchId)';
        body = 'Singkong: $singkong Kg • Jagung: $jagung Kg';
      }

      await showAlert(title: title, body: body);
      if (onInAppBanner != null) {
        onInAppBanner(title, body);
      }
    }

    await prefs.setStringList(seenKey, updatedSeen.toList().take(120).toList());
  }
}
