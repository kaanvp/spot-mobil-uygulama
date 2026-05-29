# Spot Mobil — Teknik Doküman

> **Sürüm:** 0.1.0+1 · **Tarih:** Mayıs 2026 · **SDK:** Flutter / Dart ≥ 3.11

---

## 1. UYGULAMA AMACI

**Spot**, yeni bir şehre taşınan kişilerin (öğrenci, memur, aileler) ikinci el ev eşyası ihtiyaçlarını **konum bazlı** ve **bütçe dostu** bir şekilde karşılamasını sağlayan bir mobil pazar yeri uygulamasıdır.

### Temel Kullanım Senaryoları

| Senaryo | Kullanıcı | Amaç |
|---|---|---|
| İlan arama | Alıcı | Bulunduğu konuma yakın, belirli kategoride ürün bulmak |
| İlan verme | Satıcı | Taşınırken gereksiz eşyalarını hızlıca satışa çıkarmak |
| Mesajlaşma | Her ikisi | Fiyat pazarlığı ve teslim koordinasyonu |
| Favoriler | Alıcı | Beğenilen ilanları kayıt altına almak |

### Rakiplerden Farkı (Letgo / Sahibinden)

Sahibinden ve Letgo gibi platformlar **genel amaçlı** pazar yerleridir; her şeyi satan, her kitleye hitap eden yapıları kaçınılmaz olarak karmaşıklık, reklam yoğunluğu ve konum duyarsızlığı sorunlarını beraberinde getirir. Spot ise kasıtlı olarak **dar ve derin** bir kullanım senaryosuna odaklanır: yeni bir şehre taşınan biri, kısa sürede yakın çevresindeki ev eşyalarına ulaşabilmeli.

| Özellik | Spot | Letgo / Sahibinden |
|---|---|---|
| **Hedef kitle** | Taşınan kişiler, öğrenciler, yeni mezunlar | Satış yapmak isteyen genel kitle |
| **Konum hassasiyeti** | GPS + sokak/mahalle bazlı pin; `geolocator` + `geocoding` | Yalnızca il/ilçe filtresi |
| **Konum seçimi** | Harita üzerinden parmakla pin; adres otomatik gelir | Manuel metin girişi |
| **Uygulama içi chat** | Firebase Realtime DB — anlık, gecikmesiz | Çoğunlukla SMS/WhatsApp'a yönlendirme |
| **Kategori derinliği** | 5 odaklı ev eşyası kategorisi (Elektronik, Mobilya, Beyaz Eşya, Mutfak, Tekstil) | Yüzlerce kategori → kullanıcı kaybolur |
| **İlan verme süreci** | Tek ekran: fotoğraf + form + harita pin → Yayınla | Çok adımlı form, zorunlu telefon doğrulaması |
| **Reklam yükü** | Sıfır reklam | Yoğun banner ve sponsorlu ilan reklamları |
| **Satıcı güvenilirliği** | Yıldız puanlama sistemi + işlem geçmişi | Yorum sistemi mevcut ama yüzeysel |
| **İletişim seçeneği** | Uygulama içi chat **veya** doğrudan WhatsApp (`url_launcher`) | Çoğunlukla tek kanal |
| **Teslimat seçeneği** | "Elden Teslim / Kargo / Her İkisi" forma gömülü | Anlaşmaya bırakılmış, standartsız |

> **Özet:** Spot "az ama öz" prensibini benimser. Kullanıcı; uygulamayı açar, GPS konumuna yakın, ihtiyacı olan kategorideki ürünleri görür ve satıcıyla tek tıkla iletişime geçer. Büyük platformlardaki "her şeyi bul ama hiçbirini kolay bulamazsın" paradoksunu ortadan kaldırmak temel tasarım kararıdır. Ek olarak **"Taşınma Paketi" (Bundle)** ve **"Eşya İstiyorum" (Item Request)** gibi sektöre özel yenilikçi özellikler sunar.

---

## 2. MİMARİ YAPI

### Pattern: Feature-First Clean Architecture

Proje, her özelliği kendi içinde bağımsız tutan **Feature-First** organizasyonla düzenlenmiştir. Her feature klasörü aynı üç katmanı barındırır:

```
feature/
├── data/          ← Firebase SDK, HTTP, Realtime DB
│   ├── data_sources/
│   ├── models/
│   └── repositories/
├── domain/        ← Saf Dart sınıfları, iş kuralları
│   ├── entities/
│   └── repositories/  (abstract interface)
└── presentation/  ← Flutter UI, Riverpod provider'lar
    ├── providers/
    ├── screens/
    └── widgets/
```

### Katman Sorumlulukları

| Katman | Ne yapar | Firebase'e bağımlı mı? |
|---|---|---|
| `data/data_sources` | Doğrudan SDK çağrıları yapar | ✅ Evet |
| `data/models` | JSON ↔ Entity dönüşümü (fromFirestore / toFirestore) | ✅ Evet |
| `data/repositories` | Interface'i implement eder, data source'u sarar | ✅ Evet |
| `domain/entities` | Saf Dart nesneleri, UI ve iş mantığının ortak dili | ❌ Hayır |
| `domain/repositories` | Soyut kontrat (abstract class) | ❌ Hayır |
| `presentation/providers` | Riverpod ile state yönetimi | ❌ Hayır |
| `presentation/screens` | Widget ağacı, kullanıcı etkileşimi | ❌ Hayır |

### State Management: Riverpod

- `StreamProvider` → Gerçek zamanlı veri akışları (auth durumu, mesajlar)
- `FutureProvider` → Tek seferlik async sorgular (ilan listesi, detay)
- `StateNotifierProvider` → Karmaşık durum makineleri (AuthNotifier)
- `StateProvider` → Basit değişken state (filtre, tab seçimi)

**Neden Riverpod?** Compile-time güvenliği, test edilebilirlik, `ref.invalidate()` ile önbellekten bağımsız yenileme ve `autoDispose` ile otomatik bellek yönetimi sağlar.

---

## 3. KLASÖR VE DOSYA SORUMLULUKLARI

### `lib/main.dart`
Uygulamanın giriş noktası. Firebase başlatma, timeago Türkçe locale ayarı, GetIt DI kurulumu, ekran yönü kilidi ve `ProviderScope` sarmalayıcısı burada yapılır.

### `lib/core/`

| Dosya | Ne iş yapar |
|---|---|
| `router/app_router.dart` | GoRouter tanımları, auth redirect guard, tüm route sabitleri (`AppRoutes`) |
| `shell/main_shell.dart` | Alt navigasyon barını tutan `ShellRoute` widget'ı |
| `di/service_locator.dart` | GetIt ile DataSource ve Repository singleton kayıtları |
| `theme/app_colors.dart` | Tüm renk sabitleri |
| `theme/app_theme.dart` | MaterialApp theme konfigürasyonu |
| `theme/app_text_styles.dart` | Tipografi stilleri |
| `services/location_service.dart` | İl/ilçe listesi yükleme ve GPS konum alma işlemleri |
| `network/firebase_options.dart` | Platform bazlı Firebase yapılandırması (otomatik üretilir) |
| `network/whatsapp_launcher.dart` | `url_launcher` ile WhatsApp deep link açma |
| `constants/app_constants.dart` | Uygulama geneli sabit değerler |

### `lib/features/`

**`auth/`**
- `data/data_sources/firebase_auth_data_source.dart` → Firebase Auth + Firestore işlemleri (signIn, signUp, updateProfile, rateUser)
- `data/models/user_model.dart` → Firestore ↔ UserEntity dönüşümü
- `data/repositories/auth_repository_impl.dart` → IAuthRepository implementasyonu
- `domain/entities/user_entity.dart` → uid, name, email, phone, photoUrl, rating
- `domain/repositories/i_auth_repository.dart` → Auth kontratı
- `presentation/providers/auth_provider.dart` → `authStateProvider` (stream), `authNotifierProvider` (signIn/signUp/signOut)
- `presentation/screens/login_screen.dart` → Giriş ekranı
- `presentation/screens/register_screen.dart` → Kayıt ekranı

**`listings/`**
- `data/data_sources/listing_remote_data_source.dart` → Firestore ilan CRUD + Storage resim yükleme
- `data/models/listing_model.dart` → Firestore GeoPoint dahil tam dönüşüm
- `data/repositories/listing_repository_impl.dart` → IListingRepository implementasyonu
- `domain/entities/listing_entity.dart` → İlan veri modeli (id, sellerId, title, price, category, city, lat/lng, imageUrls…)
- `domain/repositories/i_listing_repository.dart` → İlan kontratı
- `presentation/providers/listings_provider.dart` → `filteredListingsProvider`, `listingFilterProvider`, `nearbyListingsProvider`, `listingByIdProvider`
- `presentation/screens/listings_screen.dart` → Filtrelenmiş ilan listesi ekranı

**`home/`**
- `presentation/screens/home_screen.dart` → Ana sayfa feed
- `presentation/providers/home_provider.dart` → Anasayfa state yönetimi
- `presentation/widgets/listing_card.dart`, `category_chips.dart`, `quick_sale_card.dart` → Anasayfa widget'ları

**`create_listing/`**
- `presentation/screens/create_listing_screen.dart` → Fotoğraf seçme, form doldurma, Storage'a yükleme ve Firestore'a kayıt (957 satır, uygulamanın en büyük dosyası)
- `presentation/screens/map_picker_screen.dart` → flutter_map üzerinde konum pin'leme ve geocoding

**`listing_detail/`**
- `presentation/screens/listing_detail_screen.dart` → İlan detay sayfası, satıcı profili, WhatsApp/Mesaj butonları

**`messages/`**
- `data/data_sources/realtime_db_data_source.dart` → Firebase Realtime DB; oda oluşturma, mesaj gönderme/dinleme/silme, okunmamış sayaç stream'i
- `domain/entities/message_entity.dart` → id, senderId, text, sentAt, isRead
- `domain/entities/chat_room_entity.dart` → roomId, buyerId, sellerId, lastMessage, lastMessageAt
- `presentation/providers/messages_provider.dart` → Mesaj ve chat odası state'leri
- `presentation/screens/messages_screen.dart` → Sohbet listesi
- `presentation/screens/chat_detail_screen.dart` → Anlık mesajlaşma ekranı

**`favorites/`**
- `data/data_sources/favorites_remote_data_source.dart` → Firestore'daki favori id listesi CRUD
- `presentation/providers/favorites_provider.dart` → `userFavoritesProvider` (stream), `favoriteListingsProvider`, `FavoritesNotifier.toggleFavorite()`
- `presentation/screens/favorites_screen.dart` → Kaydedilen ilanlar ekranı

**`profile/`**
- `presentation/screens/profile_screen.dart` → Kullanıcı istatistikleri, aktif ilanlar, ayarlar menüsü
- `presentation/screens/personal_info_screen.dart` → Ad, telefon, konum güncelleme
- `presentation/screens/security_screen.dart` → Şifre değiştirme
- `presentation/providers/profile_provider.dart` → Profil state yönetimi

**`notifications/`**
- `data/models/notification_model.dart` → Bildirim verisi
- `presentation/providers/notifications_provider.dart` → FCM entegrasyonu
- `presentation/screens/notifications_screen.dart` → Bildirim listesi

**`sales/`**
- `data/data_sources/sales_remote_data_source.dart` → Satış işlemleri veri kaynağı
- `data/models/sale_transaction_model.dart` → Satış işlem modeli
- `data/models/review_model.dart` → Değerlendirme modeli
- `presentation/providers/sales_provider.dart` → Satış akışı state yönetimi

**`bundles/` (Taşınma Paketleri)**
- `data/data_sources/bundle_remote_data_source.dart` → Firestore `bundles` koleksiyonu işlemleri
- `data/models/bundle_model.dart` → Paket modeli (iç içe ürün listesi dahil)
- `domain/entities/bundle_entity.dart` → Paket nesnesi, fiyat hesaplamaları
- `presentation/providers/bundles_provider.dart` → Paket state yönetimi
- `presentation/screens/create_bundle_screen.dart` → Çoklu ürün seçerek indirimli paket oluşturma ekranı
- `presentation/screens/bundle_detail_screen.dart` → Paket detay ve içindeki ürünleri listeleme ekranı

**`item_requests/` (Eşya İstiyorum Talepleri)**
- `data/data_sources/item_request_remote_data_source.dart` → `item_requests` koleksiyonu ve Haversine ile konum tabanlı eşleşme simülasyonu
- `domain/entities/item_request_entity.dart` → Alıcının aradığı ürün kriterleri (yarıçap, bütçe vs.)
- `presentation/providers/item_requests_provider.dart` → Talep listesi state yönetimi
- `presentation/screens/create_item_request_screen.dart` → Konum ve yarıçap (radius) belirleyerek talep açma
- `presentation/screens/item_request_detail_screen.dart` → Talebi görüntüleme ve satıcıların teklif sunması

### `lib/shared/`

| Dosya | Ne iş yapar |
|---|---|
| `models/listing_model.dart` | Ortak kullanım için listing modeli |
| `widgets/app_bottom_nav.dart` | Alt navigasyon bar widget'ı |
| `widgets/app_header.dart` | Ortak başlık widget'ı |
| `widgets/listing_grid_card.dart` | İlan kartı (favori toggle dahil) |
| `widgets/quick_sale_card.dart` | Hızlı satış kartı |
| `widgets/bundle_card.dart` | Taşınma paketi kartı |
| `widgets/item_request_card.dart` | Eşya talep kartı |
| `widgets/map_pin_widgets.dart` | Harita için özel pin çizimleri (İlan: Daire, Paket: Altıgen, Talep: Kesik Çizgili) |
| `widgets/spot_text_field.dart` | Tema uyumlu text field |
| `widgets/user_avatar.dart` | Profil fotoğrafı widget'ı |

---

## 4. VERİ AKIŞLARI

### Senaryo 1: Kullanıcı Giriş Yapma

```
LoginScreen
  → Kullanıcı e-posta/şifre girer, "Giriş Yap" tıklar
  → authNotifierProvider.signIn(email, password)
  → AuthNotifier.signIn()
  → IAuthRepository.signInWithEmail()
  → AuthRepositoryImpl → FirebaseAuthDataSource.signInWithEmail()
  → Firebase Auth SDK → credential döner
  → _fetchUserModel(uid) → Firestore users/{uid} belgesi çekilir
  → UserModel → UserEntity olarak döner
  → AuthNotifier state = AuthSuccess(user)
  → authStateProvider (StreamProvider) Firebase Auth stream'ini dinler
  → appRouterProvider redirect() → isLoggedIn=true → HomeScreen'e yönlendir
```

### Senaryo 2: İlan Listesi Filtreleme

```
ListingsScreen
  → Kullanıcı kategori chip'ine tıklar
  → listingFilterProvider.update(filter.copyWith(category: 'Mobilya'))
  → filteredListingsProvider (FutureProvider.autoDispose) yeniden tetiklenir
  → ListingRepositoryImpl.filterListings(city, category)
  → ListingRemoteDataSource → Firestore 'listings' koleksiyonu where clause
  → List<ListingModel> döner → List<ListingEntity> olarak UI'a verilir
  → ListingsScreen widget'ı yeniden render edilir
```

### Senaryo 3: İlan Oluşturma

```
CreateListingScreen
  → Kullanıcı form doldurur, fotoğraf seçer (ImagePicker)
  → MapPickerScreen → flutter_map ile pin koyar
  → geocoding paketi → adres bilgisi döner (mahalle, ilçe, şehir, fullAddress)
  → "Yayınla" tıklanır → _publishListing()
    1. repo.uploadImageFiles(files)
       → Firebase Storage'a yükle → List<String> URL döner
    2. ListingEntity nesnesi oluşturulur (seller bilgileri authStateProvider'dan)
    3. repo.createListing(entity)
       → ListingModel.toFirestore() → Firestore 'listings' koleksiyonuna yaz
    4. ref.invalidate(filteredListingsProvider) → cache temizlenir
  → Navigator.pop() → önceki sayfaya dönülür
```

### Senaryo 4: Mesajlaşma

```
ListingDetailScreen
  → "Mesaj Gönder" butonu tıklanır
  → RealtimeDbDataSource.createOrGetChatRoom(buyerId, sellerId)
    → buyerId + sellerId sıralanır → deterministik roomId üretilir
    → Realtime DB 'chatRooms/{roomId}' kontrol edilir; yoksa oluşturulur
  → ChatDetailScreen(roomId) açılır

ChatDetailScreen
  → RealtimeDbDataSource.watchMessages(roomId)
    → 'messages/{roomId}' onValue stream dinlenir → anlık güncelleme
  → Kullanıcı mesaj yazar ve gönderir
  → RealtimeDbDataSource.sendMessage(roomId, message)
    → 'messages/{roomId}' push → yeni node yazılır (ServerValue.timestamp)
    → 'chatRooms/{roomId}' lastMessage ve lastMessageAt güncellenir
  → markMessagesAsRead() → karşı tarafın mesajları isRead=true yapılır
  → watchUnreadMessagesCount() stream → nav bar badge güncellenir
```

### Senaryo 5: Eşya İstiyorum & Çevresel Bildirim Simülasyonu

```
CreateItemRequestScreen
  → Kullanıcı bütçe, kategori ve "Yarıçap (Radius)" belirler
  → item_request_remote_data_source.createRequest() çağrılır
  → Firestore 'item_requests' koleksiyonuna eklenir
  → Sistem (simüle edilen arka plan mantığı) Haversine formülü ile kullanıcının konumuna (lat, lng) 
    ve seçilen yarıçapa (örn: 5km) uygun diğer satıcıları 'users' tablosundan çeker.
  → Yakındaki satıcıların bildirimler ('notifications' koleksiyonu) listesine `item_request_nearby` 
    tipinde yeni bir bildirim eklenerek onları uyarır.
```

### Senaryo 6: Dinamik Alt Menü (FAB Bottom Sheet)

```
MainShell
  → Kullanıcı ortadaki "+" (FAB) butonuna tıklar
  → showModalBottomSheet() açılır
  → 3 seçenek sunulur:
    1. Tekil İlan Ver (CreateListingScreen'e gider)
    2. Taşınma Paketi Oluştur (CreateBundleScreen'e gider)
    3. Eşya İstiyorum (CreateItemRequestScreen'e gider)
```

---

## 5. TEKNOLOJİLER VE GEREKÇELERİ

| Paket | Versiyon | Bu Projede Çözdüğü Problem |
|---|---|---|
| `flutter_riverpod` | ^2.5.1 | Global state yönetimi; auth stream'i router'a bağlamak, ilan cache'i, favori toggle |
| `riverpod_annotation` | ^2.3.5 | Kod üretimi için annotation desteği |
| `go_router` | ^13.2.0 | Declarative routing, auth redirect guard, ShellRoute ile bottom nav |
| `firebase_core` | ^2.27.0 | Firebase SDK başlatma |
| `firebase_auth` | ^4.17.0 | E-posta/şifre kimlik doğrulama, oturum yönetimi |
| `cloud_firestore` | ^4.15.0 | Kullanıcı profilleri, ilan verileri, favori listeleri |
| `firebase_storage` | ^11.6.0 | İlan fotoğraflarının depolanması ve URL üretimi |
| `firebase_messaging` | ^14.7.19 | Push bildirimleri (yeni mesaj, ilan etkileşimi) |
| `firebase_database` | ^10.4.9 | Düşük gecikmeli anlık mesajlaşma (Realtime DB) |
| `cached_network_image` | ^3.3.1 | Ağdan yüklenen ilan fotoğraflarını önbelleğe alarak performans artırma |
| `image_picker` | ^1.2.2 | Kullanıcının galeriden/kameradan fotoğraf seçmesi |
| `flutter_map` | ^6.1.0 | OpenStreetMap tabanlı harita; pin koyma, yakın ilan görüntüleme |
| `latlong2` | ^0.9.1 | Harita koordinat tipi (flutter_map ile uyumlu) |
| `geolocator` | ^11.0.0 | Cihazın GPS konumunu alma |
| `geocoding` | ^3.0.0 | Koordinat → adres (mahalle, ilçe, şehir) çevirimi |
| `shimmer` | ^3.0.0 | İlan kartları yüklenirken iskelet animasyonu |
| `timeago` | ^3.6.1 | "3 saat önce" gibi göreli zaman etiketleri (Türkçe locale) |
| `intl` | ^0.19.0 | Tarih/saat formatlama ve para birimi gösterimi |
| `get_it` | ^7.6.7 | Riverpod dışı servislerin (DataSource, Repository) DI kaydı |
| `url_launcher` | ^6.2.6 | WhatsApp deep link (`https://wa.me/...`) ve harici URL açma |
| `http` | ^1.6.0 | İl/ilçe listesi gibi harici REST endpoint çağrıları |
| `build_runner` | ^2.4.8 | Riverpod kod üretici çalıştırma |
| `riverpod_generator` | ^2.3.9 | `@riverpod` annotation'larından provider kodu üretme |

---

## 6. HIZLI REFERANS TABLOSU

| Yapmak istediğim şey | Bakacağım dosya / fonksiyon |
|---|---|
| **Yeni route eklemek** | `core/router/app_router.dart` → `AppRoutes` sabiti + `GoRoute` kaydı |
| **Bottom nav tab eklemek** | `core/shell/main_shell.dart` → `_currentIndex()` ve `_onNavTap()` |
| **Auth durumunu okumak** | `auth/presentation/providers/auth_provider.dart` → `authStateProvider` |
| **Giriş / çıkış yapmak** | `authNotifierProvider` → `.signIn()` / `.signOut()` |
| **Kayıt olmak** | `authNotifierProvider` → `.signUp()` |
| **Profil güncellemek** | `authNotifierProvider.updateProfile()` → `FirebaseAuthDataSource.updateProfile()` |
| **İlan listesini çekmek** | `listings/presentation/providers/listings_provider.dart` → `filteredListingsProvider` |
| **İlan filtrelemek** | `listingFilterProvider.update(filter.copyWith(...))` |
| **Tek ilan detayı** | `listingByIdProvider.family(id)` |
| **Kullanıcının ilanları** | `userListingsProvider.family(uid)` |
| **Yakındaki ilanlar** | `nearbyListingsProvider.family((lat, lng))` |
| **İlan oluşturmak** | `create_listing/presentation/screens/create_listing_screen.dart` → `_publishListing()` |
| **Resim yüklemek** | `listing_remote_data_source.dart` → `uploadImageFiles()` |
| **İlan modeli (Firestore)** | `listings/data/models/listing_model.dart` → `fromFirestore()` / `toFirestore()` |
| **İlan entity alanları** | `listings/domain/entities/listing_entity.dart` |
| **Kullanıcı modeli** | `auth/data/models/user_model.dart` |
| **Haritadan konum seçmek** | `create_listing/presentation/screens/map_picker_screen.dart` |
| **Chat odası oluşturmak** | `messages/data/data_sources/realtime_db_data_source.dart` → `createOrGetChatRoom()` |
| **Mesajları dinlemek** | `realtime_db_data_source.dart` → `watchMessages(roomId)` |
| **Mesaj göndermek** | `realtime_db_data_source.dart` → `sendMessage()` |
| **Okunmamış mesaj sayısı** | `realtime_db_data_source.dart` → `watchUnreadMessagesCount(userId)` |
| **Favoriye eklemek/çıkarmak** | `favorites/presentation/providers/favorites_provider.dart` → `FavoritesNotifier.toggleFavorite()` |
| **Favori ilanları listelemek** | `favoriteListingsProvider` |
| **WhatsApp açmak** | `core/network/whatsapp_launcher.dart` |
| **Renk sabitleri** | `core/theme/app_colors.dart` |
| **Yazı stilleri** | `core/theme/app_text_styles.dart` |
| **İlan kartı widget'ı** | `shared/widgets/listing_grid_card.dart` |
| **Harita Pin Widget'ları** | `shared/widgets/map_pin_widgets.dart` (SingleListingPin, BundlePin, ItemRequestPin) |
| **DI kayıtları** | `core/di/service_locator.dart` → `setupServiceLocator()` |
| **Bildirim tipleri** | `notifications/data/models/notification_model.dart` (örn: `item_request_nearby`, `bundle_interest`) |
| **Firestore koleksiyon isimleri** | `users`, `listings`, `favorites`, `bundles`, `item_requests`, `notifications` (Firestore) · `chatRooms`, `messages` (Realtime DB) |
