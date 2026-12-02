import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../services/notif_service.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';
import 'kalkulator_tab.dart';

class KaryawanShell extends StatefulWidget {
  final Map<String, dynamic> user;
  const KaryawanShell({super.key, required this.user});

  @override
  State<KaryawanShell> createState() => _KaryawanShellState();
}

class _KaryawanShellState extends State<KaryawanShell> {
  int _tabIndex = 0;
  bool _loading = true;
  List<dynamic> _activeBatches = [];
  List<dynamic> _completedBatches = [];
  List<dynamic> _karyawanList = [];

  @override
  void initState() {
    super.initState();
    _loadData();
    NotifService.startWatchingBatches(
      cabang: (widget.user['cabang'] ?? 'Karang Sari').toString(),
      currentUserName: (widget.user['nama_lengkap'] ?? widget.user['username'] ?? '').toString(),
      isBos: false,
      onInAppBanner: (title, body) {
        if (!mounted) return;
        _toast('$title — $body');
        _loadData();
      },
    );
  }

  @override
  void dispose() {
    NotifService.stopWatching();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final resInit = await ApiService.get('getInitialData', cabang: widget.user['cabang']);
    final resDash = await ApiService.get('getDashboardBos', cabang: widget.user['cabang']);
    if (!mounted) return;
    setState(() {
      if (resInit['status'] == 'success') {
        _activeBatches = resInit['data']['active_batches'] ?? [];
        _karyawanList = resInit['data']['karyawan_list'] ?? [];
      }
      if (resDash['status'] == 'success') {
        final all = (resDash['data']['riwayat_batch'] ?? []) as List<dynamic>;
        _completedBatches = all.where((b) => b['status'] == 'SELESAI').toList();
      }
      _loading = false;
    });
  }

  Future<void> _logout() async {
    NotifService.stopWatching();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_session');
    if (!mounted) return;
    Navigator.pushReplacement(context, CupertinoPageRoute(builder: (_) => const LoginScreen()));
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

  void _openStartBatchSheet() {
    final singkongCtrl = TextEditingController();
    final jagungCtrl = TextEditingController();
    final ketCtrl = TextEditingController();
    String sumber = 'Gudang Karang Sari';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(color: AppColors.borderSubtle, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Mulai Batch Baru', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: sumber,
                  dropdownColor: AppColors.bgCardElevated,
                  decoration: const InputDecoration(labelText: 'Sumber Bahan'),
                  items: const [
                    DropdownMenuItem(value: 'Gudang Karang Sari', child: Text('Gudang Karang Sari')),
                    DropdownMenuItem(value: 'Dari Luar / Supplier', child: Text('Dari Luar / Supplier')),
                  ],
                  onChanged: (val) => setModalState(() => sumber = val!),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: singkongCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Singkong Parutan (Kg)', suffixText: 'Kg'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: jagungCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Jagung (Kg)', suffixText: 'Kg'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ketCtrl,
                  decoration: const InputDecoration(labelText: 'Catatan (Opsional)'),
                ),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () async {
                    final skg = double.tryParse(singkongCtrl.text) ?? 0;
                    final jkg = double.tryParse(jagungCtrl.text) ?? 0;
                    Navigator.pop(ctx);
                    setState(() => _loading = true);
                    final res = await ApiService.post({
                      'action': 'createBatch',
                      'cabang': widget.user['cabang'],
                      'diinput_oleh': widget.user['nama_lengkap'],
                      'sumber_bahan': sumber,
                      'singkong_kg': skg,
                      'jagung_kg': jkg,
                      'keterangan': ketCtrl.text,
                    });
                    if (!mounted) return;
                    if (res['status'] == 'success') {
                      await NotifService.showAlert(
                        title: 'Pengambilan Bahan Tercatat',
                        body: '${widget.user['nama_lengkap']} mengambil $skg Kg singkong & $jkg Kg jagung.',
                      );
                    }
                    _toast(res['message'] ?? '');
                    _loadData();
                  },
                  child: Container(
                    width: double.infinity,
                    height: 50,
                    decoration: BoxDecoration(gradient: AppColors.emeraldGradient, borderRadius: BorderRadius.circular(14)),
                    alignment: Alignment.center,
                    child: const Text('MULAI PRODUKSI', style: TextStyle(color: Color(0xFF042F2E), fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openAddMaterialSheet(Map<String, dynamic> batch) {
    final singkongCtrl = TextEditingController();
    final jagungCtrl = TextEditingController();
    final ketCtrl = TextEditingController();
    String sumber = 'Gudang Karang Sari';
    String jenis = 'Tambahan Adonan Encer';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tambah Bahan • ${batch['batch_id']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: jenis,
                  dropdownColor: AppColors.bgCardElevated,
                  decoration: const InputDecoration(labelText: 'Alasan Pengambilan'),
                  items: const [
                    DropdownMenuItem(value: 'Tambahan Adonan Encer', child: Text('Tambahan Adonan Encer')),
                    DropdownMenuItem(value: 'Pengambilan Tim / Lanjutan', child: Text('Pengambilan Tim / Lanjutan')),
                  ],
                  onChanged: (val) => setModalState(() => jenis = val!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: sumber,
                  dropdownColor: AppColors.bgCardElevated,
                  decoration: const InputDecoration(labelText: 'Sumber Bahan'),
                  items: const [
                    DropdownMenuItem(value: 'Gudang Karang Sari', child: Text('Gudang Karang Sari')),
                    DropdownMenuItem(value: 'Dari Luar / Supplier', child: Text('Dari Luar / Supplier')),
                  ],
                  onChanged: (val) => setModalState(() => sumber = val!),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: singkongCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Tambah Singkong Parutan (Kg)', suffixText: 'Kg'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: jagungCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Tambah Jagung (Kg)', suffixText: 'Kg'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ketCtrl,
                  decoration: const InputDecoration(labelText: 'Keterangan (Opsional)'),
                ),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () async {
                    final skg = double.tryParse(singkongCtrl.text) ?? 0;
                    final jkg = double.tryParse(jagungCtrl.text) ?? 0;
                    Navigator.pop(ctx);
                    setState(() => _loading = true);
                    final res = await ApiService.post({
                      'action': 'addMaterial',
                      'batch_id': batch['batch_id'],
                      'diinput_oleh': widget.user['nama_lengkap'],
                      'sumber_bahan': sumber,
                      'jenis_pengambilan': jenis,
                      'singkong_kg': skg,
                      'jagung_kg': jkg,
                      'keterangan': ketCtrl.text,
                    });
                    if (!mounted) return;
                    if (res['status'] == 'success') {
                      await NotifService.showAlert(
                        title: 'Tambahan Bahan • ${batch['batch_id']}',
                        body: '${widget.user['nama_lengkap']} menambah $skg Kg singkong & $jkg Kg jagung.',
                      );
                    }
                    _toast(res['message'] ?? '');
                    _loadData();
                  },
                  child: Container(
                    width: double.infinity,
                    height: 50,
                    decoration: BoxDecoration(gradient: AppColors.emeraldGradient, borderRadius: BorderRadius.circular(14)),
                    alignment: Alignment.center,
                    child: const Text('SIMPAN TAMBAHAN', style: TextStyle(color: Color(0xFF042F2E), fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openCompleteBatchSheet(Map<String, dynamic> batch) {
    final hasilCtrl = TextEditingController();
    final rusakCtrl = TextEditingController(text: '0');
    final catatanCtrl = TextEditingController();

    final Map<String, int> hariKerja = {};
    for (var k in _karyawanList) {
      hariKerja[k['username']] = k['username'] == widget.user['username'] ? 1 : 0;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final double hasilKg = double.tryParse(hasilCtrl.text) ?? 0;
          final int bal = hasilKg ~/ 5;
          final double sisa = hasilKg % 5;

          return Padding(
            padding: EdgeInsets.only(
              left: 20, right: 20, top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Input Hasil • ${batch['batch_id']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 14),
                  TextField(
                    controller: hasilCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setModalState(() {}),
                    decoration: const InputDecoration(labelText: 'Total Hasil Opak Kering (Kg)', suffixText: 'Kg'),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldDeep.withOpacity(0.45),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.emerald.withOpacity(0.4)),
                    ),
                    child: Text(
                      'Konversi Otomatis: $bal Bal + ${sisa.toStringAsFixed(1).replaceAll('.0', '')} Kg',
                      style: const TextStyle(color: AppColors.emeraldBright, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: rusakCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Singkong Rusak / Terbuang (Kg)', suffixText: 'Kg'),
                  ),
                  const SizedBox(height: 16),
                  const Text('Presensi Tim & Jumlah Hari Kerja', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  const Text('Atur hari kerja masing-masing karyawan di batch ini:', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 8),
                  ..._karyawanList.map((k) {
                    final uname = k['username'];
                    final days = hariKerja[uname] ?? 0;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: days > 0 ? AppColors.bgCardElevated : AppColors.bgPrimary,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: days > 0 ? AppColors.emerald.withOpacity(0.5) : AppColors.borderSubtle),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(k['nama_lengkap'], style: const TextStyle(fontWeight: FontWeight.w600)),
                              Text(days > 0 ? '$days hari kerja' : 'Tidak ikut', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ],
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(CupertinoIcons.minus_circle, color: AppColors.emeraldBright),
                                onPressed: days > 0 ? () => setModalState(() => hariKerja[uname] = days - 1) : null,
                              ),
                              Text('$days', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                              IconButton(
                                icon: const Icon(CupertinoIcons.plus_circle, color: AppColors.emeraldBright),
                                onPressed: () => setModalState(() => hariKerja[uname] = days + 1),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 10),
                  TextField(
                    controller: catatanCtrl,
                    decoration: const InputDecoration(labelText: 'Catatan Cuaca / Kendala (Opsional)'),
                  ),
                  const SizedBox(height: 20),
                  GestureDetector(
                    onTap: () async {
                      final pekerjaList = <Map<String, dynamic>>[];
                      for (var k in _karyawanList) {
                        final d = hariKerja[k['username']] ?? 0;
                        if (d > 0) {
                          pekerjaList.add({
                            'username': k['username'],
                            'nama_lengkap': k['nama_lengkap'],
                            'jumlah_hari_kerja': d,
                          });
                        }
                      }
                      if (hasilKg <= 0 || pekerjaList.isEmpty) {
                        _toast('Isi hasil Kg dan pilih minimal 1 karyawan');
                        return;
                      }
                      Navigator.pop(ctx);
                      setState(() => _loading = true);
                      final res = await ApiService.post({
                        'action': 'completeBatch',
                        'batch_id': batch['batch_id'],
                        'hasil_opak_kg': hasilKg,
                        'singkong_rusak_kg': double.tryParse(rusakCtrl.text) ?? 0,
                        'pekerja': pekerjaList,
                        'catatan': catatanCtrl.text,
                        'diselesaikan_oleh': widget.user['nama_lengkap'],
                      });
                      if (!mounted) return;
                      if (res['status'] == 'success') {
                        await NotifService.showAlert(
                          title: 'Batch ${batch['batch_id']} Selesai',
                          body: 'Hasil opak tercatat $hasilKg Kg ($bal Bal + ${sisa.toStringAsFixed(1).replaceAll('.0', '')} Kg).',
                        );
                      }
                      _toast(res['message'] ?? '');
                      _loadData();
                    },
                    child: Container(
                      width: double.infinity,
                      height: 50,
                      decoration: BoxDecoration(gradient: AppColors.emeraldGradient, borderRadius: BorderRadius.circular(14)),
                      alignment: Alignment.center,
                      child: const Text('SELESAIKAN BATCH', style: TextStyle(color: Color(0xFF042F2E), fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProduksiTab() {
    if (_loading) return const Center(child: CupertinoActivityIndicator(radius: 14));
    return RefreshIndicator(
      color: AppColors.emeraldBright,
      onRefresh: _loadData,
      child: _activeBatches.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 90),
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.bgCard,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: const Column(
                    children: [
                      Icon(CupertinoIcons.tray, size: 44, color: AppColors.emeraldBright),
                      SizedBox(height: 12),
                      Text('Belum Ada Batch Aktif', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                      SizedBox(height: 6),
                      Text(
                        'Tekan tombol "+ Batch Baru" di bawah untuk mencatat pengambilan singkong & jagung.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 110),
              itemCount: _activeBatches.length,
              itemBuilder: (context, index) {
                final b = _activeBatches[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.bgCard,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(b['batch_id'], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.amber.withOpacity(0.16),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text('PROSES JEMUR', style: TextStyle(color: AppColors.amber, fontSize: 11, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('Mulai: ${b['tanggal_mulai'].toString().split('T')[0]}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                      const Divider(height: 24, color: AppColors.borderSubtle),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: AppColors.bgCardElevated, borderRadius: BorderRadius.circular(14)),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Singkong Parutan', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                                  const SizedBox(height: 4),
                                  Text('${b['total_singkong_kg']} Kg', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.emeraldBright)),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: AppColors.bgCardElevated, borderRadius: BorderRadius.circular(14)),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Jagung', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                                  const SizedBox(height: 4),
                                  Text('${b['total_jagung_kg']} Kg', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _openAddMaterialSheet(b),
                              child: Container(
                                height: 44,
                                decoration: BoxDecoration(
                                  color: AppColors.bgCardElevated,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.emerald.withOpacity(0.5)),
                                ),
                                alignment: Alignment.center,
                                child: const Text('+ Tambah Bahan', style: TextStyle(color: AppColors.emeraldBright, fontWeight: FontWeight.w700, fontSize: 13)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _openCompleteBatchSheet(b),
                              child: Container(
                                height: 44,
                                decoration: BoxDecoration(gradient: AppColors.emeraldGradient, borderRadius: BorderRadius.circular(12)),
                                alignment: Alignment.center,
                                child: const Text('Input Hasil', style: TextStyle(color: Color(0xFF042F2E), fontWeight: FontWeight.w800, fontSize: 13)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _buildRiwayatTab() {
    if (_loading) return const Center(child: CupertinoActivityIndicator(radius: 14));
    return RefreshIndicator(
      color: AppColors.emeraldBright,
      onRefresh: _loadData,
      child: _completedBatches.isEmpty
          ? ListView(
              children: const [
                SizedBox(height: 120),
                Center(child: Text('Belum ada riwayat batch selesai.', style: TextStyle(color: AppColors.textSecondary))),
              ],
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 100),
              itemCount: _completedBatches.length,
              itemBuilder: (context, index) {
                final b = _completedBatches[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.bgCard,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(b['batch_id'], style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(color: AppColors.emerald.withOpacity(0.18), borderRadius: BorderRadius.circular(20)),
                            child: const Text('SELESAI', style: TextStyle(color: AppColors.emeraldBright, fontSize: 11, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Hasil: ${b['hasil_opak_kg']} Kg (${b['hasil_bal']} Bal + ${b['sisa_kg']} Kg)',
                        style: const TextStyle(color: AppColors.emeraldBright, fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Bahan: ${b['total_singkong_kg']} Kg singkong, ${b['total_jagung_kg']} Kg jagung • Rusak: ${b['singkong_rusak_kg']} Kg',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['Produksi', 'Riwayat', 'Kalkulator'];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_tabIndex]),
        actions: [
          IconButton(icon: const Icon(CupertinoIcons.refresh, size: 20), onPressed: _loadData),
          IconButton(icon: const Icon(CupertinoIcons.square_arrow_right, size: 20), onPressed: _logout),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          _buildProduksiTab(),
          _buildRiwayatTab(),
          const KalkulatorTab(),
        ],
      ),
      floatingActionButton: _tabIndex == 0
          ? GestureDetector(
              onTap: _openStartBatchSheet,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: BoxDecoration(
                  gradient: AppColors.emeraldGradient,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [BoxShadow(color: AppColors.emerald.withOpacity(0.35), blurRadius: 14, offset: const Offset(0, 5))],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(CupertinoIcons.add, color: Color(0xFF042F2E), size: 20),
                    SizedBox(width: 6),
                    Text('Batch Baru', style: TextStyle(color: Color(0xFF042F2E), fontWeight: FontWeight.w800, fontSize: 14)),
                  ],
                ),
              ),
            )
          : null,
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
            BottomNavigationBarItem(icon: Icon(CupertinoIcons.layers_fill), label: 'Produksi'),
            BottomNavigationBarItem(icon: Icon(CupertinoIcons.clock_fill), label: 'Riwayat'),
            BottomNavigationBarItem(icon: Icon(CupertinoIcons.equal_square_fill), label: 'Kalkulator'),
          ],
        ),
      ),
    );
  }
}
