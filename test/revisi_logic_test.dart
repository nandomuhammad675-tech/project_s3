import 'package:flutter_test/flutter_test.dart';
import 'package:si_kesa/models/jadwal_model.dart';
import 'package:si_kesa/services/api_client.dart';
import 'package:si_kesa/services/auth_service.dart';
import 'package:si_kesa/services/locale_service.dart';
import 'package:si_kesa/utils/date_formatter.dart';
import 'package:si_kesa/widgets/notifikasi.dart';

void main() {
  group('AuthService klasifikasi error login', () {
    test('Mendeteksi akun guru yang dinonaktifkan', () {
      const err = ApiException('Akun guru nonaktif', statusCode: 403);
      final info = AuthService.klasifikasiErrorLoginGuru(err);
      expect(info.jenis, JenisNotifikasi.peringatan);
      expect(info.pesan.toLowerCase(), contains('dinonaktifkan'));
      expect(info.hitungGagal, isFalse);
    });

    test('Mendeteksi NIP/Username atau kata sandi guru tidak serasi', () {
      const err = ApiException('Username atau password salah', statusCode: 401);
      final info = AuthService.klasifikasiErrorLoginGuru(err);
      expect(info.jenis, JenisNotifikasi.gagal);
      expect(info.hitungGagal, isTrue);
    });

    test('Membedakan NISN siswa baru, lulus, dan pindah', () {
      final baru = AuthService.klasifikasiErrorLoginWali(
        const ApiException('Siswa baru belum aktif', statusCode: 403),
      );
      expect(baru.pesan.toLowerCase(), contains('siswa baru'));
      expect(baru.hitungGagal, isFalse);

      final lulus = AuthService.klasifikasiErrorLoginWali(
        const ApiException('Siswa sudah lulus', statusCode: 403),
      );
      expect(lulus.pesan.toLowerCase(), contains('lulus'));
      expect(lulus.hitungGagal, isFalse);

      final pindah = AuthService.klasifikasiErrorLoginWali(
        const ApiException('Siswa telah pindah', statusCode: 403),
      );
      expect(pindah.pesan.toLowerCase(), contains('pindah'));
      expect(pindah.hitungGagal, isFalse);
    });
  });

  group('DateFormatter Bahasa Indonesia', () {
    test('Format tanggal Bahasa Indonesia dan tahun jauh ke depan tanpa batas', () {
      final tgl = DateTime(2026, 12, 10);
      expect(DateFormatter.lengkap(tgl), 'Kamis, 10 Desember 2026');
      final masaDepan = DateTime(2099, 1, 1);
      expect(DateFormatter.lengkap(masaDepan), contains('2099'));
    });

    test('AppStrings mengembalikan Bahasa Indonesia', () {
      expect(AppStrings.t('Kata Sandi'), 'Kata Sandi');
    });

    test('Label JP diubah menjadi Jadwal Pelajaran untuk tampilan', () {
      expect(formatLabelSlot('JP 1'), 'Jadwal Pelajaran 1');
      expect(formatLabelSlot('JP 2'), 'Jadwal Pelajaran 2');
      expect(formatLabelSlot('Istirahat 1'), 'Istirahat 1');
    });
  });
}
