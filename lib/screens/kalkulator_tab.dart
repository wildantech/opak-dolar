import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

class KalkulatorTab extends StatefulWidget {
  const KalkulatorTab({super.key});

  @override
  State<KalkulatorTab> createState() => _KalkulatorTabState();
}

class _KalkulatorTabState extends State<KalkulatorTab> {
  final _kgCtrl = TextEditingController(text: '62');
  final _tarifCtrl = TextEditingController(text: '1500');
  int _orangHari = 3;
  final _rp = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  String _expr = '';
  String _calcOut = '0';

  void _pressCalc(String key) {
    setState(() {
      if (key == 'C') {
        _expr = '';
        _calcOut = '0';
      } else if (key == '⌫') {
        if (_expr.isNotEmpty) {
          _expr = _expr.substring(0, _expr.length - 1);
          _calcOut = _expr.isEmpty ? '0' : _expr;
        }
      } else if (key == '=') {
        _calcOut = _evalSimple(_expr);
      } else {
        _expr += key;
        _calcOut = _expr;
      }
    });
  }

  String _evalSimple(String input) {
    try {
      String clean = input.replaceAll('×', '*').replaceAll('÷', '/');
      if (clean.contains('+')) {
        var p = clean.split('+');
        return ((double.parse(p[0]) + double.parse(p[1]))).toStringAsFixed(1).replaceAll('.0', '');
      }
      if (clean.contains('-')) {
        var p = clean.split('-');
        return ((double.parse(p[0]) - double.parse(p[1]))).toStringAsFixed(1).replaceAll('.0', '');
      }
      if (clean.contains('*')) {
        var p = clean.split('*');
        return ((double.parse(p[0]) * double.parse(p[1]))).toStringAsFixed(1).replaceAll('.0', '');
      }
      if (clean.contains('/')) {
        var p = clean.split('/');
        return ((double.parse(p[0]) / double.parse(p[1]))).toStringAsFixed(2);
      }
      return clean;
    } catch (_) {
      return 'Error';
    }
  }

  @override
  Widget build(BuildContext context) {
    final double kg = double.tryParse(_kgCtrl.text) ?? 0;
    final double tarif = double.tryParse(_tarifCtrl.text) ?? 0;
    final int bal = kg ~/ 5;
    final double sisaKg = kg % 5;
    final double totalUpah = kg * tarif;
    final double perOrangHari = _orangHari > 0 ? totalUpah / _orangHari : 0;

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
              const Row(
                children: [
                  Icon(CupertinoIcons.cube_box_fill, color: AppColors.emeraldBright, size: 18),
                  SizedBox(width: 8),
                  Text('Konversi Bal & Simulasi Upah', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _kgCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'Hasil Opak (Kg)', suffixText: 'Kg'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _tarifCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'Upah / Kg', prefixText: 'Rp '),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.bgCardElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total Orang-Hari Kerja', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(CupertinoIcons.minus_circle, color: AppColors.emeraldBright),
                          onPressed: _orangHari > 1 ? () => setState(() => _orangHari--) : null,
                        ),
                        Text('$_orangHari Hari', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                        IconButton(
                          icon: const Icon(CupertinoIcons.plus_circle, color: AppColors.emeraldBright),
                          onPressed: () => setState(() => _orangHari++),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: AppColors.cardHeroGradient,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.emerald.withOpacity(0.4)),
                ),
                child: Column(
                  children: [
                    Text(
                      '$bal Bal + ${sisaKg.toStringAsFixed(1).replaceAll('.0', '')} Kg',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.emeraldBright),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Total Upah: ${_rp.format(totalUpah)}',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Per 1 Orang-Hari: ${_rp.format(perOrangHari)}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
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
              const Row(
                children: [
                  Icon(CupertinoIcons.equal_square_fill, color: AppColors.emeraldBright, size: 18),
                  SizedBox(width: 8),
                  Text('Kalkulator Timbangan Cepat', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.bgPrimary,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Text(
                  _calcOut,
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.emeraldBright),
                ),
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.45,
                children: [
                  '7', '8', '9', '÷',
                  '4', '5', '6', '×',
                  '1', '2', '3', '-',
                  'C', '0', '=', '+',
                ].map((key) {
                  final bool isOp = ['÷', '×', '-', '+', '='].contains(key);
                  final bool isClear = key == 'C';
                  return GestureDetector(
                    onTap: () => _pressCalc(key),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isOp
                            ? AppColors.emeraldDeep
                            : (isClear ? AppColors.danger.withOpacity(0.2) : AppColors.bgCardElevated),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        key,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: isOp
                              ? AppColors.emeraldBright
                              : (isClear ? AppColors.danger : AppColors.textPrimary),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
