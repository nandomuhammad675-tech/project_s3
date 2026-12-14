import 'package:flutter/material.dart';
import 'package:si_kesa/config/theme_config.dart';
import 'package:si_kesa/models/jadwal_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/jadwal_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/empty_state.dart';
import 'package:si_kesa/widgets/error_state.dart';
import 'package:si_kesa/widgets/loading_indicator.dart';

/// Kartu "Jadwal Hari Ini" di Beranda Guru (mendukung Wali Kelas maupun Guru Mapel lintas kelas).
/// Buat ulang dengan Key baru untuk menyegarkan (tarik layar ke bawah).
class GuruJadwalHariIniCard extends StatefulWidget {
  final String semester; // ganjil | genap
  final String namaKelas;
  final bool isGuruMapel;
  final VoidCallback onLihatSemua;
  final VoidCallback? onTapJudul;

  const GuruJadwalHariIniCard({
    super.key,
    required this.semester,
    this.namaKelas = '',
    this.isGuruMapel = false,
    required this.onLihatSemua,
    this.onTapJudul,
  });

  @override
  State<GuruJadwalHariIniCard> createState() => _GuruJadwalHariIniCardState();
}

class _GuruJadwalHariIniCardState extends State<GuruJadwalHariIniCard> {
  static const _batasTampil = 6;

  final DateTime _sekarang = DateTime.now();
  late Future<List<JadwalModel>> _jadwal = JadwalService.hariIni(semester: widget.semester);

  void _muatUlang() => setState(() => _jadwal = JadwalService.hariIni(semester: widget.semester));

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardBeige,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: widget.onTapJudul ?? widget.onLihatSemua,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: AppColors.headerGreen,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.event_note, color: Colors.white, size: 18),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            widget.isGuruMapel ? 'Jadwal Mengajar Hari Ini' : 'Jadwal Hari Ini',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              InkWell(
                onTap: widget.onLihatSemua,
                borderRadius: BorderRadius.circular(6),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 14),
                  child: Text(
                    'Lihat Semua',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    DateFormatter.lengkap(_sekarang),
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                FutureBuilder<List<JadwalModel>>(
                  future: _jadwal,
                  builder: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const SizedBox(height: 120, child: LoadingIndicator());
                    }
                    if (snap.hasError) {
                      return ErrorState(message: pesanDariError(snap.error!), onRetry: _muatUlang);
                    }
                    final data = snap.data!;
                    if (data.isEmpty) {
                      return EmptyState(
                        icon: Icons.event_busy,
                        message: _sekarang.weekday == DateTime.sunday
                            ? 'Hari Minggu libur.'
                            : 'Tidak ada jadwal pelajaran hari ini.',
                      );
                    }
                    final tampil = data.take(_batasTampil).toList();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.isGuruMapel
                              ? '${data.length} Jam Mengajar'
                              : '${data.length} Jam Pelajaran',
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.border),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            children: [
                              for (var i = 0; i < tampil.length; i++) ...[
                                if (i > 0) const Divider(height: 1, color: AppColors.border),
                                _BarisJadwal(
                                  jadwal: tampil[i],
                                  namaKelas: widget.namaKelas,
                                  isGuruMapel: widget.isGuruMapel,
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (data.length > _batasTampil)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              '+${data.length - _batasTampil} jadwal lainnya',
                              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BarisJadwal extends StatelessWidget {
  final JadwalModel jadwal;
  final String namaKelas;
  final bool isGuruMapel;

  const _BarisJadwal({
    required this.jadwal,
    required this.namaKelas,
    required this.isGuruMapel,
  });

  @override
  Widget build(BuildContext context) {
    final kls = jadwal.namaKelas.isNotEmpty ? jadwal.namaKelas : namaKelas;
    final labelSlot = (jadwal.namaSlot != null && jadwal.namaSlot!.isNotEmpty) ? jadwal.namaSlot! : null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: IntrinsicHeight(
        child: Row(
          children: [
            SizedBox(
              width: 82,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (labelSlot != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 3),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppColors.headerGreen.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        labelSlot,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.headerGreen,
                        ),
                      ),
                    ),
                  Text(
                    jadwal.rentangJam,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
            const VerticalDivider(width: 16, thickness: 1, color: AppColors.border),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    isGuruMapel ? 'Kelas $kls' : jadwal.mapel,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  Text(
                    isGuruMapel ? jadwal.mapel : (kls.isNotEmpty ? 'Kelas $kls' : ''),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                  if (!isGuruMapel && jadwal.isGuruMapel)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        jadwal.namaGuru != null && jadwal.namaGuru!.isNotEmpty
                            ? 'Guru Mapel: ${jadwal.namaGuru}'
                            : 'Diampu Guru Mapel',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.accentBlue,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}