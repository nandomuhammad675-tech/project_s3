import 'package:flutter/material.dart';
import 'package:si_kesa/widgets/guru_login_form.dart';
import 'package:si_kesa/widgets/login_header.dart';
import 'package:si_kesa/widgets/role_toggle.dart';
import 'package:si_kesa/widgets/siswa_login_form.dart';

class LoginScreen extends StatefulWidget {  // halaman login untuk guru dan wali
  const LoginScreen({super.key});  // konstruktor layar login

  @override
  State<LoginScreen> createState() => _LoginScreenState();  // buat state layar login
}

class _LoginScreenState extends State<LoginScreen> {  // pengelola state layar login
  LoginRole _role = LoginRole.guru;  // peran login aktif default guru

  @override
  Widget build(BuildContext context) {  // bangun tampilan layar login
    return Scaffold(  // kerangka utama halaman login
      body: SingleChildScrollView(  // agar form bisa digulir saat keyboard muncul
        child: Column(
          children: [
            const LoginHeader(),  // header logo dan judul halaman login
            Transform.translate(  // geser toggle peran naik menimpa header
              offset: const Offset(0, -28),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: RoleToggle(  // pemilih peran antara guru dan wali
                  selected: _role,
                  onChanged: (r) => setState(() => _role = r),  // ubah peran terpilih dan perbarui tampilan
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
             child: _role == LoginRole.guru  // pilih form login sesuai peran aktif
                  ? const GuruLoginForm()  // tampilkan form login khusus guru
                  : const WaliLoginForm(),  // tampilkan form login khusus wali siswa
            ),
          ],
        ),
      ),
    );
  }
}