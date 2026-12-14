import 'package:flutter_test/flutter_test.dart';
import 'package:si_kesa/models/absensi_guru_model.dart';
import 'package:si_kesa/models/absensi_model.dart';
import 'package:si_kesa/models/disiplin_model.dart';
import 'package:si_kesa/models/guru_disiplin_model.dart';
import 'package:si_kesa/models/guru_model.dart';
import 'package:si_kesa/models/jadwal_model.dart';
import 'package:si_kesa/models/nilai_model.dart';
import 'package:si_kesa/models/siswa_model.dart';
import 'package:si_kesa/models/wali_piket_model.dart';

// Uji pemetaan JSON API -> model (KONTRAK_API.md bagian 3). Tidak memakai plugin atau jaringan.
void main() {
  group('NilaiMapel', () {
    test('UH dipetakan menurut nomor_uh; ASTS dan ASAS terbaca', () {
      final m = NilaiMapel.fromJson({
        'id_mapel': 3,
        'nama_mapel': 'Matematika',
        'semester': 'ganjil',
        'uh': [
          {'nomor_uh': 1, 'nilai': 80},
          {'nomor_uh': 3, 'nilai': 90},
        ],
        'asts': 85,
        'asas': null,
      });
      expect(m.uh, [80, null, 90]);
      expect(m.asts, 85);
      expect(m.asas, isNull);
      expect(m.semester, 'ganjil');
    });

    test('tanpa UH menghasilkan daftar kosong', () {
      final m = NilaiMapel.fromJson({
        'id_mapel': 1,
        'nama_mapel': 'IPA',
        'semester': 'genap',
        'uh': [],
        'asts': null,
        'asas': null,
      });
      expect(m.uh, isEmpty);
    });

    test('NilaiResult membaca semester_aktif dan items', () {
      final r = NilaiResult.fromJson({
        'tahun_ajaran': '2026/2027',
        'semester_aktif': 'ganjil',
        'items': [
          {'id_mapel': 1, 'nama_mapel': 'IPA', 'semester': 'ganjil', 'uh': [], 'asts': 70, 'asas': null},
        ],
      });
      expect(r.semesterAktif, 'ganjil');
      expect(r.items.single.asts, 70);
    });
  });

  group('AbsensiModel', () {
    test('status alpa terbaca', () {
      final a = AbsensiModel.fromJson({'tanggal': '2026-10-05', 'status': 'alpa', 'semester': 'ganjil'});
      expect(a.status, StatusKehadiran.alpa);
      expect(a.tanggal, DateTime(2026, 10, 5));
    });

    test('status "alfa" (ejaan lama) ditolak', () {
      expect(
        () => AbsensiModel.fromJson({'tanggal': '2026-10-05', 'status': 'alfa', 'semester': 'ganjil'}),
        throwsFormatException,
      );
    });
  });

  group('DisiplinModel', () {
    test('catatan terbaca', () {
      final d = DisiplinResult.fromJson({
        'tahun_ajaran': '2026/2027',
        'total': 1,
        'items': [
          {'tanggal': '2026-10-05', 'jenis_pelanggaran': 'Terlambat', 'catatan': 'Datang pukul 07.30'},
        ],
      });
      expect(d.total, 1);
      expect(d.items.single.jenisPelanggaran, 'Terlambat');
      expect(d.items.single.catatan, 'Datang pukul 07.30');
    });

    test('catatan null menjadi string kosong', () {
      final d = DisiplinModel.fromJson({'tanggal': '2026-10-05', 'jenis_pelanggaran': 'Seragam', 'catatan': null});
      expect(d.catatan, '');
    });
  });

  group('SiswaModel', () {
    final dasar = {
      'nama_siswa': 'Siswa Uji Aktif',
      'nisn': '0000000001',
      'nama_kelas': '1A',
      'tingkat_kelas': 1,
      'nomor_absen': 1,
      'tahun_ajaran': '2026/2027',
      'semester': 'ganjil',
    };

    test('nama_wali_kelas terisi', () {
      final s = SiswaModel.fromJson({...dasar, 'nama_wali_kelas': 'Guru Uji'});
      expect(s.namaWaliKelas, 'Guru Uji');
      expect(s.nisn, '0000000001');
    });

    test('nama_wali_kelas null atau tidak ada, nomor_absen null', () {
      expect(SiswaModel.fromJson({...dasar, 'nama_wali_kelas': null}).namaWaliKelas, isNull);
      final s = SiswaModel.fromJson({...dasar, 'nomor_absen': null});
      expect(s.namaWaliKelas, isNull);
      expect(s.nomorAbsen, isNull);
      expect(s.absensiHariIni, isNull);
    });

    test('absensi_hari_ini hadir dan libur terbaca', () {
      final hadir = SiswaModel.fromJson({
        ...dasar,
        'absensi_hari_ini': {'tanggal': '2026-10-05', 'status': 'hadir', 'keterangan_libur': null},
      });
      expect(hadir.absensiHariIni?.status, 'hadir');
      expect(hadir.absensiHariIni?.tanggal, '2026-10-05');

      final libur = SiswaModel.fromJson({
        ...dasar,
        'absensi_hari_ini': {
          'tanggal': '2026-08-17',
          'status': 'libur',
          'keterangan_libur': 'Hari Kemerdekaan RI',
        },
      });
      expect(libur.absensiHariIni?.status, 'libur');
      expect(libur.absensiHariIni?.keteranganLibur, 'Hari Kemerdekaan RI');
    });
  });

  group('GuruModel', () {
    test('Guru Mapel membaca mapel, kelas_ajar, dan semester_aktif', () {
      final g = GuruModel.fromJson({
        'guru': {
          'nama_guru': 'Pak Budi',
          'username': 'budi_pjok',
          'tipe_guru': 'guru_mapel',
          'jabatan': 'Guru PJOK',
          'id_mapel': 7,
          'nama_mapel': 'PJOK',
        },
        'tahun_ajaran': {
          'id_tahun_ajaran': 2,
          'nama_tahun': '2026/2027',
          'semester': 'genap',
          'semester_aktif': 'genap',
        },
        'kelas': null,
        'mapel': {
          'id_mapel': 7,
          'nama_mapel': 'PJOK',
          'tingkat_berlaku': [1, 2, 3, 4, 5, 6],
        },
        'kelas_ajar': [
          {'id_kelas': 10, 'nama_kelas': '1A', 'tingkat_kelas': 1, 'jumlah_siswa': 24},
          {'id_kelas': 11, 'nama_kelas': '2A', 'tingkat_kelas': 2, 'jumlah_siswa': 26},
        ],
      });
      expect(g.isGuruMapel, isTrue);
      expect(g.isWaliKelas, isFalse);
      expect(g.bisaMengajar, isTrue);
      expect(g.namaMapel, 'PJOK');
      expect(g.semesterAktif, 'genap');
      expect(g.kelasAjar.length, 2);
      expect(g.kelasAjar.first.nama, '1A');
    });

    test('Kepala Sekolah non-mengajar', () {
      final g = GuruModel.fromJson({
        'guru': {'nama_guru': 'Ibu Sari', 'tipe_guru': 'kepala_sekolah', 'jabatan': 'Kepala Sekolah'},
        'tahun_ajaran': {'id_tahun_ajaran': 2, 'nama_tahun': '2026/2027', 'semester_aktif': 'ganjil'},
        'kelas': null,
      });
      expect(g.isWaliKelas, isFalse);
      expect(g.isGuruMapel, isFalse);
      expect(g.bisaMengajar, isFalse);
    });
  });

  group('JadwalResult & WaliPiketResult', () {
    test('JadwalResult memetakan slots istirahat dan jadwal guru_mapel', () {
      final res = JadwalResult.fromJson({
        'nama_kelas': '4A',
        'semester': 'ganjil',
        'semester_aktif': 'ganjil',
        'slots': [
          {'id_slot': 1, 'urutan': 1, 'nama_slot': 'JP 1', 'jenis': 'pelajaran', 'jam_mulai': '07:00:00', 'jam_selesai': '07:35:00'},
          {'id_slot': 5, 'urutan': 5, 'nama_slot': 'Istirahat 1', 'jenis': 'istirahat', 'jam_mulai': '09:20:00', 'jam_selesai': '09:35:00'},
        ],
        'items': [
          {
            'id_jadwal': 12,
            'id_kelas': 4,
            'nama_kelas': '4A',
            'id_mapel': 7,
            'id_slot': 1,
            'urutan_slot': 1,
            'nama_slot': 'JP 1',
            'jenis_pengampu': 'guru_mapel',
            'nama_guru': 'Pak Budi',
            'hari': 'senin',
            'jam_mulai': '07:00:00',
            'jam_selesai': '07:35:00',
            'nama_mapel': 'PJOK',
          },
        ],
      });
      expect(res.slots.length, 2);
      expect(res.slots[1].isIstirahat, isTrue);
      expect(res.items.single.isGuruMapel, isTrue);
      expect(res.items.single.namaSlot, 'JP 1');
    });

    test('WaliPiketResult membaca hari_piket_saya dan flag adalah_saya', () {
      final piket = WaliPiketResult.fromJson({
        'tahun_ajaran': '2026/2027',
        'nama_kelas': '3A',
        'hari_piket_saya': ['rabu'],
        'items': [
          {
            'id_piket': 3,
            'hari': 'rabu',
            'keterangan': 'Menyapu kelas',
            'adalah_hari_saya': true,
            'siswa': [
              {'id_siswa': 10, 'nama_siswa': 'Andi', 'adalah_saya': true},
              {'id_siswa': 11, 'nama_siswa': 'Budi', 'adalah_saya': false},
            ],
          },
        ],
      });
      expect(piket.hariPiketSaya, ['rabu']);
      expect(piket.items.single.adalahHariSaya, isTrue);
      expect(piket.items.single.siswa.first.adalahSaya, isTrue);
    });

    test('AbsensiHari terkunci & CatatanDisiplinModel bisa_ubah terbaca', () {
      final a = AbsensiHari.fromJson({
        'status_kelas': 'sudah',
        'semester_aktif': 'genap',
        'terkunci': true,
        'items': [],
      });
      expect(a.terkunci, isTrue);
      expect(a.semesterAktif, 'genap');

      final d = CatatanDisiplinModel.fromJson({
        'id_catatan': 5,
        'id_siswa': 10,
        'nama_siswa': 'Andi',
        'tanggal': '2026-09-12',
        'semester': 'ganjil',
        'bisa_ubah': false,
        'jenis_pelanggaran': 'Terlambat',
        'catatan': 'Terlambat 10 menit',
      });
      expect(d.semester, 'ganjil');
      expect(d.bisaUbah, isFalse);
    });
  });
}
