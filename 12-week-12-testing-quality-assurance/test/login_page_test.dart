import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/features/auth/domain/entities/auth_session.dart';
import 'package:campus_notify/features/auth/domain/repositories/auth_repository.dart';
import 'package:campus_notify/features/auth/presentation/pages/login_page.dart';
import 'package:campus_notify/features/auth/presentation/providers/auth_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fake dengan dua mode: sukses atau ditolak. Tidak ada secure storage, tidak
/// ada delay — pengujian jadi konsisten dan cepat.
class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({this.reject = false});

  final bool reject;
  int loginCalls = 0;

  @override
  Future<({AuthSession? session, Failure? failure})> login({
    required String email,
    required String password,
  }) async {
    loginCalls++;
    if (reject) {
      return (
        session: null,
        failure: const AuthFailure('Email atau kata sandi tidak valid'),
      );
    }
    return (session: AuthSession(access: 'a', refresh: 'r'), failure: null);
  }

  @override
  Future<({AuthSession? session, Failure? failure})> restore() async =>
      (session: null, failure: null);

  @override
  Future<String?> accessToken() async => null;

  @override
  Future<String?> refreshAccess(String refreshToken) async => null;

  @override
  Future<void> logout() async {}
}

Widget _app(AuthRepository repository) => ProviderScope(
  overrides: [authRepositoryProvider.overrideWithValue(repository)],
  child: const MaterialApp(home: LoginPage()),
);

Future<void> _fill(
  WidgetTester tester, {
  required String email,
  required String password,
}) async {
  await tester.enterText(find.byType(TextFormField).at(0), email);
  await tester.enterText(find.byType(TextFormField).at(1), password);
}

void main() {
  testWidgets('email tanpa @ ditolak form, repository tidak dipanggil', (
    tester,
  ) async {
    final repo = _FakeAuthRepository();
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await _fill(tester, email: 'mahasiswa', password: 'rahasia123');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Email tidak valid'), findsOneWidget);
    expect(repo.loginCalls, 0);
  });

  testWidgets('kata sandi kurang dari 6 karakter ditolak form', (tester) async {
    final repo = _FakeAuthRepository();
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await _fill(tester, email: 'a@b.c', password: '12345');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Minimal 6 karakter'), findsOneWidget);
    expect(repo.loginCalls, 0);
  });

  testWidgets('kredensial ditolak menampilkan pesan dari domain', (
    tester,
  ) async {
    final repo = _FakeAuthRepository(reject: true);
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await _fill(tester, email: 'a@b.c', password: 'rahasia123');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Email atau kata sandi tidak valid'), findsOneWidget);
    expect(repo.loginCalls, 1);
  });

  testWidgets('login sukses mengubah state auth menjadi true', (tester) async {
    final repo = _FakeAuthRepository();
    final container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: LoginPage()),
      ),
    );
    await tester.pumpAndSettle();

    await _fill(tester, email: 'a@b.c', password: 'rahasia123');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(container.read(authStateProvider).value, isTrue);
  });
}
