// lib/core/di/service_locator.dart
//
// get_it ile dependency injection kaydı.
// Şu an Riverpod provider'lar çoğu DI ihtiyacını karşılıyor;
// bu dosya özellikle Riverpod dışı servislerin (örn. platform kanalları,
// native plugin wrappers) kaydı için hazır tutulmaktadır.

import 'package:get_it/get_it.dart';
import '../../features/auth/data/data_sources/firebase_auth_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/i_auth_repository.dart';
import '../../features/listings/data/data_sources/listing_remote_data_source.dart';
import '../../features/listings/data/repositories/listing_repository_impl.dart';
import '../../features/listings/domain/repositories/i_listing_repository.dart';
import '../../features/messages/data/data_sources/realtime_db_data_source.dart';

final sl = GetIt.instance;

void setupServiceLocator() {
  // ── Data Sources ───────────────────────────────────────
  sl.registerLazySingleton<FirebaseAuthDataSource>(
    () => FirebaseAuthDataSource(),
  );
  sl.registerLazySingleton<ListingRemoteDataSource>(
    () => ListingRemoteDataSource(),
  );
  sl.registerLazySingleton<RealtimeDbDataSource>(
    () => RealtimeDbDataSource(),
  );

  // ── Repositories ───────────────────────────────────────
  sl.registerLazySingleton<IAuthRepository>(
    () => AuthRepositoryImpl(sl<FirebaseAuthDataSource>()),
  );
  sl.registerLazySingleton<IListingRepository>(
    () => ListingRepositoryImpl(sl<ListingRemoteDataSource>()),
  );
}
