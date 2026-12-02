import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/notif_service.dart';
import 'theme/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/karyawan_shell.dart';
import 'screens/bos_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotifService.init();
  runApp(const OpakDolarApp());
}

class OpakDolarApp extends StatelessWidget {
  const OpakDolarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Opak Dolar',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const SplashRouter(),
    );
  }
}

class SplashRouter extends StatefulWidget {
  const SplashRouter({super.key});

  @override
  State<SplashRouter> createState() => _SplashRouterState();
}

class _SplashRouterState extends State<SplashRouter> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString('user_session');
    if (!mounted) return;
    if (userJson != null) {
      final user = jsonDecode(userJson);
      if (user['role'] == 'BOS') {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => BosShell(user: user)));
      } else {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => KaryawanShell(user: user)));
      }
    } else {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
