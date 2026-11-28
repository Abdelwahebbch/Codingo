import 'package:appwrite/appwrite.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/core/cache/cache_manager.dart';
import 'package:pfe_test/core/cache/cache_store.dart';
import 'package:pfe_test/core/error/failures.dart';
import 'package:pfe_test/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:pfe_test/features/auth/data/models/user_model.dart';
import 'package:pfe_test/features/auth/data/repositories/auth_repository_impl.dart';

class _FakeRemote implements AuthRemoteDataSource {
  Object? error;
  UserModel? user =
      const UserModel(id: 'u1', email: 'ada@example.com', name: 'Ada');

  @override
  Future<UserModel?> getCurrentUser() async {
    if (error != null) throw error!;
    return user;
  }

  @override
  Future<void> deleteCurrentSession() async {
    if (error != null) throw error!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeRemote remote;
  late CacheManager cache;
  late AuthRepositoryImpl repo;

  setUp(() {
    remote = _FakeRemote();
    cache = CacheManager(MemoryCacheStore());
    repo = AuthRepositoryImpl(remote, cache);
  });

  test('offline start uses the last signed-in user', () async {
    await repo.getCurrentUser();
    remote.error = AppwriteException('Failed host lookup');
    final user = await repo.getCurrentUser();
    expect(user?.id, 'u1');
    expect(user?.name, 'Ada');
  });

  test('offline with no cached user reports a NetworkFailure', () async {
    remote.error = AppwriteException('Failed host lookup');
    await expectLater(repo.getCurrentUser(), throwsA(isA<NetworkFailure>()));
  });

  test('an expired session forgets the cached user', () async {
    await repo.getCurrentUser();
    remote.user = null;
    expect(await repo.getCurrentUser(), isNull);
    remote.error = AppwriteException('Failed host lookup');
    await expectLater(repo.getCurrentUser(), throwsA(isA<NetworkFailure>()));
  });

  test('sign-out wipes the cache, even if the request fails', () async {
    await repo.getCurrentUser();
    await cache.writeValue('row|user_profiles|u1', {'a': 1});
    remote.error = AppwriteException('Failed host lookup');
    await expectLater(repo.signOut(), throwsA(isA<NetworkFailure>()));
    expect(await cache.readValue('row|user_profiles|u1'), isNull);
    expect(await cache.readValue('auth|user'), isNull);
  });
}
