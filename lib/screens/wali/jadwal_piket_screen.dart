import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/wali_piket_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/wali_service.dart';
import 'package:si_kesa/widgets/empty_state.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/layar_berheader.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';

/// Jadwal Piket Kelas Anak untuk Wali Murid (Hanya Lihat — dikelola oleh Wali Kelas).
class JadwalPiketWaliScreen extends StatefulWidget {
  const JadwalPiketWaliScreen({super.key});

  @override
  State<JadwalPiketWaliScreen> createState() => _JadwalPiketWaliScreenState();
}

class _JadwalPiketWaliScreenState extends State<JadwalPiketWaliScreen> {
  static const _urutanHari = ['senin', 'selasa', 'rabu', 'kamis', 'jumat', 'sabtu'];
  static const _labelHari = {
    'senin': 'Senin',
    'selasa': 'Selasa',
    'rabu': 'Rabu',
    'kamis': 'Kamis',
    'jumat': 'Jumat',
    'sabtu': 'Sabtu',
  };

  late Future<WaliPiketResult> _piket = WaliService.piket();

  Future<void> _muat() async {
    setState(() => _piket = WaliService.piket());
    try {
      await _piket;
    } catch (_) {}
  }

  String _namaHari(String h) => _labelHari[h.toLowerCase()] ?? (h.isEmpty ? '-' : '${h[0].toUpperCase()}${h.substring(1)}');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayarBerheader(title: 'Jadwal Piket Kelas', builder: _isiLayar),
    );
  }

  Widget _isiLayar(double tinggiHeader) {
    return LayoutBuilder(
      builder: (context, box) {
        final tengah = (box.maxHeight - tinggiHeader - 16 - 24).clamp(200.0, double.infinity).toDouble();
        return RefreshIndicator(
          color: AppColors.primary,
          edgeOffset: tinggiHeader,
          onRefresh: _muat,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16, tinggiHeader + 16, 16, 24),
            children: [
              FutureBuilder<WaliPiketResult>(
                future: _piket,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return SizedBox(height: tengah, child: const LoadingIndicator());
                  }
                  if (snap.hasError) {
                    return SizedBox(
                      height: tengah,
                      child: ErrorState(message: pesanDariError(snap.error!), onRetry: _muat),
                    );
                  }
                  return _isi(snap.data!);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _isi(WaliPiketResult res) {
    final hariSaya = res.hariPiketSaya.map(_namaHari).toList();
    final peta = <String, WaliPiketHari>{
      for (final item in res.items) item.hari: item,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: hariSaya.isNotEmpty ? const Color(0xFFF1F6E3) : AppColors.cardBeige,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: hariSaya.isNotEmpty ? AppColors.headerGreen : AppColors.accentOrange,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: hariSaya.isNotEmpty ? AppColors.headerGreen : AppColors.accentOrange,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.cleaning_services, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hariSaya.isNotEmpty
                          ? 'Jadwal Piket Anak: ${hariSaya.join(', ')}'
                          : 'Belum Ada Jadwal Piket Anak',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Kelas ${res.namaKelas} · TA ${res.tahunAjaran}',
                      style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (res.items.isEmpty)
          const EmptyState(
            message: 'Wali kelas belum mengatur jadwal piket untuk kelas ini.',
            icon: Icons.cleaning_services_outlined,
          )
        else
          for (final h in _urutanHari) _kartuHari(h, peta[h]),
      ],
    );
  }

  Widget _kartuHari(String kunciHari, WaliPiketHari? data) {
    final adalahSaya = data?.adalahHariSaya == true;
    final anggota = data?.siswa ?? const <WaliPiketAnggota>[];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: adalahSaya ? AppColors.headerGreen : AppColors.border,
          width: adalahSaya ? 1.6 : 1,
        ),
        boxShadow: const [BoxShadow(color: Color(0x12000000), blurRadius: 5, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: adalahSaya ? const Color(0xFFF1F6E3) : AppColors.cardBeige,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _namaHari(kunciHari),
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textDark),
                  ),
                ),
                if (adalahSaya)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.headerGreen,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Piket Anak Anda',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: Colors.white),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: anggota.isEmpty
                ? const Text(
                    'Belum ada siswa dijadwalkan.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final a in anggota)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: a.adalahSaya ? const Color(0xFFE7F3E4) : const Color(0xFFF6F6F6),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: a.adalahSaya ? AppColors.headerGreen : AppColors.border,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (a.adalahSaya) ...[
                                    const Icon(Icons.star, size: 14, color: AppColors.headerGreen),
                                    const SizedBox(width: 4),
                                  ],
                                  Text(
                                    a.namaSiswa,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: a.adalahSaya ? FontWeight.w700 : FontWeight.w500,
                                      color: a.adalahSaya ? AppColors.headerGreen : AppColors.textDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      if (data?.keterangan != null && data!.keterangan!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Catatan: ${data.keterangan!}',
                          style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
