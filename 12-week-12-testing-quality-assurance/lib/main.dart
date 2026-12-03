import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/announcements/data/repositories/announcement_repository_impl.dart';
import 'features/notifications/data/push_service_firebase.dart';
import 'features/notifications/presentation/providers/push_providers.dart';
import 'perf/build_counter.dart';
import 'routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Tanpa google-services.json, init gagal dan push otomatis jadi no-op.
  await FirebaseBootstrap.init();
  _startPerfLog();
  runApp(const ProviderScope(child: CampusNotifyApp()));
}

/// Cetak penghitung build tiap detik ke console (debug/profile saja) supaya
/// angka "sebelum vs sesudah" bisa diambil tanpa DevTools. Nol biaya di rilis.
void _startPerfLog() {
  if (kReleaseMode) return;
  Timer.periodic(
    const Duration(seconds: 1),
    // ignore: avoid_print — instrumentasi profiling, bukan logging aplikasi
    (_) => print(
      '${BuildCounter.report()} '
      'requests=${MockAnnouncementApi.requestCount}',
    ),
  );
}

class CampusNotifyApp extends ConsumerStatefulWidget {
  const CampusNotifyApp({super.key});

  @override
  ConsumerState<CampusNotifyApp> createState() => _CampusNotifyAppState();
}

class _CampusNotifyAppState extends ConsumerState<CampusNotifyApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startPush());
  }

  /// Router sudah siap di sini, jadi deep link dari notifikasi
  /// (foreground / background / terminated) bisa langsung `go`.
  Future<void> _startPush() async {
    final router = ref.read(routerProvider);
    await ref
        .read(pushRepositoryProvider)
        .start(
          onToken: (token) async {
            ref.read(deviceTokenProvider.notifier).set(token);
            final status = await ref
                .read(deviceApiProvider)
                .register(token, defaultTargetPlatform.name);
            ref.read(deviceStatusProvider.notifier).set(status);
          },
          go: router.go,
        );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Campus Notification App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF14532D),
        useMaterial3: true,
      ),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
