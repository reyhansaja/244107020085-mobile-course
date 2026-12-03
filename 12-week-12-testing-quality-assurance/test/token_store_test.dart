import 'package:campus_notify/features/auth/data/token_store.dart';
import 'package:flutter_test/flutter_test.dart';

/// Di lingkungan test tidak ada platform channel secure storage. TokenStore
/// sengaja tidak melempar (lihat komentar "demo web tanpa WebCrypto"), jadi
/// yang diuji di sini adalah jalur cadangan di memori — bukan penyimpanan asli.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('token tersimpan dan terbaca kembali lewat cadangan memori', () async {
    final store = TokenStore();

    await store.save(access: 'access-1', refresh: 'refresh-1');

    expect(await store.readAccess(), 'access-1');
    expect(await store.readRefresh(), 'refresh-1');
  });

  test('clear menghapus token dari memori', () async {
    final store = TokenStore();
    await store.save(access: 'a', refresh: 'r');

    await store.clear();

    expect(await store.readAccess(), isNull);
    expect(await store.readRefresh(), isNull);
  });

  test('store kosong mengembalikan null, bukan melempar', () async {
    final store = TokenStore();

    expect(await store.readAccess(), isNull);
    expect(await store.readRefresh(), isNull);
  });
}
