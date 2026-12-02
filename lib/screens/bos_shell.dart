import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../services/config.dart';
import '../services/notif_service.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';
import 'kalkulator_tab.dart';

class BosShell extends StatefulWidget {
  final Map<String, dynamic> user;
  const BosShell({super.key, required this.user});

  @override
  State<BosShell> createState() => _BosShellState();
}

class _BosShellState extends State<BosShell> {
  int _tabIndex = 0;
  bool _loading = true;
  bool _exporting = false;
  String? _lastSavedCsvPath;
  Map<String, dynamic> _ringkasan = {};
  List<dynamic> _rekapUpah = [];
  List<dynamic> _riwayatBatch = [];
  String _filterStatus = 'SEMUA';
  final _rp = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _loadDashboard();
    NotifService.startWatchingBatches(
      cabang: (widget.user['cabang'] ?? AppConfig.defaultCabang).toString(),
      currentUserName: (widget.user['nama_lengkap'] ?? widget.user['username'] ?? '').toString(),
      isBos: true,
      onInAppBanner: (title, body) {
        if (!mounted) return;
        _toast('$title — $body');
        _loadDashboard();
      },
    );
  }

  @override
  void dispose() {
    NotifService.stopWatching();
    super.dispose();
  }

  Future<void> _loadDashboard() async {
    setState(() => _loading = true);
    final res = await ApiService.get('getDashboardBos', cabang: widget.user['cabang']);
    if (!mounted) return;
    setState(() {
      if (res['status'] == 'success') {
        _ringkasan = res['data']['ringkasan'] ?? {};
        _rekapUpah = res['data']['rekap_upah_karyawan'] ?? [];
        _riwayatBatch = res['data']['riwayat_batch'] ?? [];
      }
      _loading = false;
    });
  }

  String _buildFormattedReportText() {
    final buf = StringBuffer();
    buf.writeln('REKAP PRODUKSI OPAK DOLAR');
    buf.writeln('Cabang : ${widget.user['cabang'] ?? AppConfig.defaultCabang}');
    buf.writeln('Total Hasil : ${_ringkasan['total_opak_kg'] ?? 0} Kg (${_ringkasan['total_bal'] ?? 0} Bal + ${_ringkasan['sisa_kg'] ?? 0} Kg)');
    buf.writeln('Bahan : ${_ringkasan['total_singkong_kg'] ?? 0} Kg Singkong, ${_ringkasan['total_jagung_kg'] ?? 0} Kg Jagung');
    buf.writeln('Rusak : ${_ringkasan['total_rusak_kg'] ?? 0} Kg');
    buf.writeln('Total Upah : ${_rp.format(_ringkasan['total_upah_rp'] ?? 0)}');
    buf.writeln('');
    buf.writeln('--- REKAP UPAH KARYAWAN ---');
    if (_rekapUpah.isEmpty) {
      buf.writeln('Belum ada data upah selesai.');
    } else {
      for (var u in _rekapUpah) {
        buf.writeln('${u['nama']} (${u['total_hari']} hari): ${_rp.format(u['total_upah'])}');
      }
    }
    buf.writeln('');
    buf.writeln('--- RIWAYAT BATCH ---');
    for (var b in _riwayatBatch) {
      final isDone = b['status'] == 'SELESAI';
      if (isDone) {
        buf.writeln(
          '${b['batch_id']} | SELESAI | Hasil: ${b['hasil_opak_kg']} Kg (${b['hasil_bal']} Bal + ${b['sisa_kg']} Kg) | Upah: ${_rp.format(b['total_upah_batch'] ?? 0)}',
        );
      } else {
        buf.writeln(
          '${b['batch_id']} | ${b['status']} | Bahan: ${b['total_singkong_kg']} Kg Singkong, ${b['total_jagung_kg']} Kg Jagung',
        );
      }
    }
    return buf.toString();
  }

  String _escapeCsv(dynamic val) {
    final s = (val ?? '').toString().replaceAll('"', '""');
    return '"$s"';
  }

  Future<void> _exportCsvFile() async {
    setState(() => _exporting = true);
    try {
      final rows = <String>[];
      rows.add([
        'Batch ID',
        'Status',
        'Tanggal Mulai',
        'Singkong (Kg)',
        'Jagung (Kg)',
        'Rusak (Kg)',
        'Hasil Opak (Kg)',
        'Hasil Bal',
        'Sisa (Kg)',
        'Total Upah (Rp)',
      ].map(_escapeCsv).join(','));

      for (var b in _riwayatBatch) {
        rows.add([
          b['batch_id'],
          b['status'],
          b['tanggal_mulai'],
          b['total_singkong_kg'],
          b['total_jagung_kg'],
          b['singkong_rusak_kg'],
          b['hasil_opak_kg'],
          b['hasil_bal'],
          b['sisa_kg'],
          b['total_upah_batch'] ?? 0,
        ].map(_escapeCsv).join(','));
      }

      Directory? baseDir;
      try {
        baseDir = await getExternalStorageDirectory();
      } catch (_) {}
      baseDir ??= await getApplicationDocumentsDirectory();

      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final file = File('${baseDir.path}/rekap_opak_dolar_$stamp.csv');
      await file.writeAsString(rows.join('\n'), flush: true);

      if (!mounted) return;
      setState(() {
        _lastSavedCsvPath = file.path;
        _exporting = false;
      });
      _toast('File CSV tersimpan di: ${file.path}');
    } catch (e) {
      if (!mounted) return;
      setState(() => _exporting = false);
      _toast('Gagal mengekspor CSV: $e');
    }
  }

  Future<void> _copyReportToClipboard() async {
    final text = _buildFormattedReportText();
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    _toast('Rekap laporan berhasil disalin ke clipboard');
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(color: Colors.white)),
        backgroundColor: AppColors.bgCardElevated,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _logout() async {
    NotifService.stopWatching();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_session');
    if (!mounted) return;
    Navigator.pushReplacement(context, CupertinoPageRoute(builder: (_) => const LoginScreen()));
  }

  Widget _buildChartCard() {
    final completed = _riwayatBatch.where((b) => b['status'] == 'SELESAI').take(7).toList().reversed.toList();
    double maxKg = 10;
    for (var b in completed) {
      final v = double.tryParse(b['hasil_opak_kg'].toString()) ?? 0;
      if (v > maxKg) maxKg = v;
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Grafik Hasil Produksi', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              Text('7 Batch Terakhir', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 18),
          if (completed.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: Text('Belum ada data grafik selesai', style: TextStyle(color: AppColors.textSecondary, fontSize: 13))),
            )
          else
            SizedBox(
              height: 145,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: completed.asMap().entries.map((entry) {
                  final idx = entry.key + 1;
                  final b = entry.value;
                  final val = double.tryParse(b['hasil_opak_kg'].toString()) ?? 0;
                  final barH = (val / maxKg) * 98 + 12;
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text('${val.toInt()}kg', style: const TextStyle(fontSize: 10, color: AppColors.emeraldBright, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Container(
                        width: 24,
                        height: barH,
                        decoration: BoxDecoration(
                          gradient: AppColors.emeraldGradient,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text('B$idx', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    ],
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRingkasanTab() {
    if (_loading) return const Center(child: CupertinoActivityIndicator(radius: 14));
    return RefreshIndicator(
      color: AppColors.emeraldBright,
      onRefresh: _loadDashboard,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppColors.cardHeroGradient,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.emerald.withOpacity(0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('TOTAL HASIL OPAK', style: TextStyle(color: AppColors.emeraldBright, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text('${_ringkasan['total_opak_kg'] ?? 0} Kg', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Colors.white)),
                    const SizedBox(width: 10),
                    Text('(${_ringkasan['total_bal'] ?? 0} Bal + ${_ringkasan['sisa_kg'] ?? 0} Kg)', style: const TextStyle(color: AppColors.emeraldBright, fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 12),
                Text('Total Upah Produksi: ${_rp.format(_ringkasan['total_upah_rp'] ?? 0)}', style: const TextStyle(color: AppColors.textPrimary, fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: AppColors.bgCard, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.borderSubtle)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Singkong & Jagung', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                      const SizedBox(height: 6),
                      Text('${_ringkasan['total_singkong_kg'] ?? 0} / ${_ringkasan['total_jagung_kg'] ?? 0} Kg', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text('Rusak: ${_ringkasan['total_rusak_kg'] ?? 0} Kg', style: const TextStyle(color: AppColors.danger, fontSize: 11)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: AppColors.bgCard, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.borderSubtle)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Status Batch', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                      const SizedBox(height: 6),
                      Text('${_ringkasan['batch_proses'] ?? 0} Berjalan', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.amber)),
                      const SizedBox(height: 2),
                      Text('${_ringkasan['batch_selesai'] ?? 0} Batch Selesai', style: const TextStyle(color: AppColors.emeraldBright, fontSize: 11)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildChartCard(),
          const SizedBox(height: 18),
          const Text('Rekap Upah Karyawan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          if (_rekapUpah.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: AppColors.bgCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.borderSubtle)),
              child: const Text('Belum ada rekap upah selesai.', style: TextStyle(color: AppColors.textSecondary)),
            )
          else
            ..._rekapUpah.map((u) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.bgCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.borderSubtle)),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppColors.emeraldDeep,
                        child: Text(u['nama'].toString()[0].toUpperCase(), style: const TextStyle(color: AppColors.emeraldBright, fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(u['nama'], style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                            Text('${u['total_hari']} hari kerja', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                          ],
                        ),
                      ),
                      Text(_rp.format(u['total_upah']), style: const TextStyle(color: AppColors.emeraldBright, fontWeight: FontWeight.w800, fontSize: 15)),
                    ],
                  ),
                )),
        ],
      ),
    );
  }

  Widget _buildRiwayatBosTab() {
    if (_loading) return const Center(child: CupertinoActivityIndicator(radius: 14));
    final filtered = _riwayatBatch.where((b) {
      if (_filterStatus == 'SEMUA') return true;
      return b['status'] == _filterStatus;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 10),
          child: Row(
            children: ['SEMUA', 'PROSES', 'SELESAI'].map((st) {
              final active = _filterStatus == st;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => setState(() => _filterStatus = st),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: active ? AppColors.emerald : AppColors.bgCard,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: active ? AppColors.emerald : AppColors.borderSubtle),
                    ),
                    child: Text(
                      st,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: active ? const Color(0xFF042F2E) : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.emeraldBright,
            onRefresh: _loadDashboard,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 100),
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final b = filtered[index];
                final isDone = b['status'] == 'SELESAI';
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: AppColors.bgCard, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.borderSubtle)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(b['batch_id'], style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: (isDone ? AppColors.emerald : AppColors.amber).withOpacity(0.18),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              b['status'],
                              style: TextStyle(color: isDone ? AppColors.emeraldBright : AppColors.amber, fontSize: 11, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Bahan: ${b['total_singkong_kg']} Kg singkong, ${b['total_jagung_kg']} Kg jagung',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                      if (isDone) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Hasil: ${b['hasil_opak_kg']} Kg (${b['hasil_bal']} Bal + ${b['sisa_kg']} Kg) • Upah: ${_rp.format(b['total_upah_batch'] ?? 0)}',
                          style: const TextStyle(color: AppColors.emeraldBright, fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEksporTab() {
    final previewText = _buildFormattedReportText();
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 100),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.bgCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Ekspor Laporan Produksi', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              const Text(
                'Simpan data riwayat batch ke file CSV atau salin rekap teks siap kirim ke WhatsApp.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: _exporting ? null : _exportCsvFile,
                child: Container(
                  width: double.infinity,
                  height: 48,
                  decoration: BoxDecoration(gradient: AppColors.emeraldGradient, borderRadius: BorderRadius.circular(14)),
                  alignment: Alignment.center,
                  child: _exporting
                      ? const CupertinoActivityIndicator(color: Colors.black)
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(CupertinoIcons.doc_text_fill, color: Color(0xFF042F2E), size: 18),
                            SizedBox(width: 8),
                            Text('Simpan File CSV', style: TextStyle(color: Color(0xFF042F2E), fontWeight: FontWeight.w800)),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: _copyReportToClipboard,
                child: Container(
                  width: double.infinity,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.bgCardElevated,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.emerald.withOpacity(0.5)),
                  ),
                  alignment: Alignment.center,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(CupertinoIcons.doc_on_clipboard, color: AppColors.emeraldBright, size: 18),
                      SizedBox(width: 8),
                      Text('Salin Rekap Laporan', style: TextStyle(color: AppColors.emeraldBright, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
              if (_lastSavedCsvPath != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Tersimpan di: $_lastSavedCsvPath',
                  style: const TextStyle(color: AppColors.emeraldBright, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.bgCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Pratinjau Teks Laporan', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              SelectableText(
                previewText,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12, color: AppColors.textSecondary, height: 1.45),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['Ringkasan', 'Riwayat', 'Kalkulator', 'Ekspor'];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_tabIndex]),
        actions: [
          IconButton(icon: const Icon(CupertinoIcons.refresh, size: 20), onPressed: _loadDashboard),
          IconButton(icon: const Icon(CupertinoIcons.square_arrow_right, size: 20), onPressed: _logout),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          _buildRingkasanTab(),
          _buildRiwayatBosTab(),
          const KalkulatorTab(),
          _buildEksporTab(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.bgCard,
          border: Border(top: BorderSide(color: AppColors.borderSubtle, width: 0.8)),
        ),
        child: BottomNavigationBar(
          currentIndex: _tabIndex,
          onTap: (i) => setState(() => _tabIndex = i),
          backgroundColor: AppColors.bgCard,
          selectedItemColor: AppColors.emeraldBright,
          unselectedItemColor: AppColors.textSecondary,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(icon: Icon(CupertinoIcons.chart_bar_fill), label: 'Ringkasan'),
            BottomNavigationBarItem(icon: Icon(CupertinoIcons.clock_fill), label: 'Riwayat'),
            BottomNavigationBarItem(icon: Icon(CupertinoIcons.equal_square_fill), label: 'Kalkulator'),
            BottomNavigationBarItem(icon: Icon(CupertinoIcons.share), label: 'Ekspor'),
          ],
        ),
      ),
    );
  }
}
