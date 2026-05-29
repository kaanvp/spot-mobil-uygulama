# Spot Mobil Uygulaması Proje Dökümantasyonu ve Mimari Planı

Bu döküman, **Spot Mobil Uygulaması**'nın amaçlarını, kullandığı teknolojileri ve hedeflenen Feature-First Clean Architecture yapısının adım adım nasıl entegre edileceğini, hangi dizinlerde hangi metotların oluşturulacağını teknik bir detayla açıklamaktadır.

---

## 1. Projenin Amacı ve Çözülen Problemler

**Amaç:** Yeni bir şehre taşınan kişilerin (öğrenci, memur vb.) ev eşyası ihtiyaçlarını bütçe dostu, pratik ve konum bazlı bir pazar yeri üzerinden hızlıca çözmek; aynı zamanda taşınan kişilerin ikinci el eşyalarını mahalle/şehir özelinde hızla satabilmesini sağlamak.

**Problem:** Mevcut sistemlerin (Facebook/Sahibinden vb.) çok geniş çaplı olması, lokasyon filtrelemesinin yetersizliği, satıcı güvenilmezliği ve karmaşık iletişim süreçleri.

**Çözüm:** Satıcının sade ve net bir formla ilan yaratıp; alıcının sadece kendi GPS konumuna yakın, istediği kategorideki ilanları harita/liste üzerinde bulabildiği güvenli bir platform inşa etmek. Ödeme ve teslimat kişiler arası, iletişim ise (tercihe göre) uygulama içi Chat (Firebase) veya WhatsApp/SMS (`url_launcher`) ile doğrudan gerçekleşir.

---

## 2. Kullanılacak Teknolojiler

* **Flutter:** Çapraz platform mobil arayüz.
* **Riverpod:** Global durum ve yaşam döngüsü yönetimi.
* **get_it:** Dependecy Injection (Repository'lere kolay erişim).
* **Firebase Auth & Firestore:** E-posta/Şifre girişi, kullanıcı verileri (tel vb.) ve ilan tablosu.
* **Firebase Storage:** Yüklenen ilan fotoğraflarının tutulması.
* **Firebase Realtime Database:** Düşük gecikmeli Uygulama İçi Sohbet (Chat) sistemi.
* **Firebase Cloud Messaging (FCM):** Mesaj bildirimleri ve uygulamada uyarı atılması.
* **Google Maps Flutter & Geolocator:** Koordinatlar üzerinden harita oluşturma (render) ve kullanıcı GPS tespiti.
* **url_launcher & cached_network_image:** Harici URL/WhatsApp yönlendirmeleri ve cihaz önbellek yardımıyla resim gösterimi.

---

## 3. Mimari Dizin Yapısı (Klasörler & Oluşturulacaklar)

Şu an projede ağırlıklı olarak sadece **Presentation (Görsel)** katmanlar bulunmaktadır. Uygulamayı ayağa kaldırırken eksik olan veri tabanı (Data) ve kurallar (Domain) katmanları spesifik klasörleme ile aşağıdaki gibi sırasıyla eklenecektir.

*(Aşağıda işareti `[Eklenecek]` olan tüm dizinler ve dosyalar projeye tarafımızca sıfırdan oluşturulacaktır.)*

```text
lib/
├── core/                        (Sistem Çekirdek Bağlantıları)
│   ├── constants/
│   ├── network/                 [Eklenecek] (Firebase bağlantı adaptörleri)
│   ├── router/                  (go_router yolları)
│   ├── shell/                   (main_shell.dart - alt menü)
│   └── theme/                   (Uygulama renk ve stilleri)
│
├── features/                    (Özerk Özellik Modülleri)
│   │
│   ├── auth/                    [Eklenecek - Kimlik Doğrulama]
│   │   ├── data/
│   │   │    ├── models/         (UserModel JSON<->Nesne çevirimi)
│   │   │    ├── repositories/   (AuthRepositoryImpl - Firebase SDK kodu)
│   │   │    └── data_sources/   (Firebase Remote Data Source)
│   │   ├── domain/
│   │   │    ├── entities/       (UserEntity - id, name, email, phone)
│   │   │    └── repositories/   (IAuthRepository arayüzü)
│   │   └── presentation/        (Login / Register UI & Riverpod Provider)
│   │
│   ├── listings/                (İlanlar ve Anasayfa Feed)
│   │   ├── data/                [Eklenecek]
│   │   │    ├── models/         (ListingModel)
│   │   │    └── data_sources/   (ListingRemoteDataSource - Storage & Firestore)
│   │   ├── domain/              [Eklenecek]
│   │   │    ├── entities/       (ListingEntity)
│   │   │    └── repositories/   (IListingRepository)
│   │   └── presentation/        (Hazır olan UI - home_screen.dart vb.)
│   │
│   ├── messages/                (Mesajlaşma)
│   │   ├── data/                [Eklenecek]
│   │   │    └── data_sources/   (Realtime DB Data Source)
│   │   ├── domain/              [Eklenecek]
│   │   │    └── entities/       (MessageEntity, ChatRoomEntity)
│   │   └── presentation/        (Hazır olan UI)
│   │
│   └── profile/                 (Kullanıcı İstatistik & Ayarlar)
│       └── ...                  (İlgili presentation/domain/data kurgusu)
│
└── shared/                      (Tüm Projede Ortak Kodlar)
    ├── models/                  (Tüm ortak Data Type'lar)
    └── widgets/                 (Nav bar, card vb. standart arayüzler)
```

---

## 4. Yazılacak Temel Bağlantılar ve Metotlar (Roadmap)

Her oluşturulacak modülde geliştirilecek mantık parçaları ve temel metot(fonksiyon) karşılıkları şu şekilde olacaktır:

### A. Kimlik Doğrulama (Auth Feature)
Kullanıcının üye olması, giriş yapması ve oturumunun takibi sağlanacak.
**Yazılacak Görev Metotları:**
- `Future<UserEntity> signInWithEmail(String email, String password)`: E-posta giriş işlemi.
- `Future<UserEntity> signUp(String email, String password, String phone, String name)`: Kullanıcının Auth ID'sini almak ve ardından ekstra numara/isim bilgisini **Firestore > `users`** tablosuna yazmak.
- `Future<void> signOut()`: Oturumu kapatıp yönlendirme yapmak.
- `Stream<UserEntity?> authStateChanges()`: Riverpod üzerinden cihazda aktif oturumun açık olup olmadığını uygulamaya anlık bildirmek. (Bu metod sayesinde AppRouter kullanıcıyı direk Login veya Home sayfasına atar.)

### B. İlan Yönetimi ve Harita (Listings Feature)
**Yazılacak Görev Metotları:**
- `Future<String> uploadImageFiles(List<File> images)`: Cihazdan seçilen birden fazla fotoğrafın Firebase Storage'a yüklenip resim indirme (URL) bağlantılarının `List<String>` olarak geri döndürülmesi.
- `Future<void> createListing(ListingEntity listing)`: Fotoğraflar Storage'a aktarıldıktan sonra alınan linklerle birlikte, satıcının id'si (uid), konum verisi (LatLng), başlık ve fiyat gibi form metinlerini **Firestore > `listings`** tablosuna JSON olarak kaydetmek.
- `Future<List<ListingEntity>> filterListings(String? city, String? category)`: Sadece kullanıcının seçtiği kriterlerdeki verilerin sorgulanarak/filtrelenerek (where clause) List halinde çekilmesi.
- `Future<List<ListingEntity>> getNearbyListings(double lat, double lng, double radius)`: Geolocator paketi ile bulunan güncel koordinatın merkez alınarak X km içindeki ilanların haritadaki MapMarker'lar için sorgulanması (GeoFlutterFire kütüphanesi kullanılabilir).

### C. İletişim & Mesajlaşma (Messages Feature)
İki kişi arasındaki chat odasının yönetilmesi. WhatsApp alternatifi.
**Yazılacak Görev Metotları:**
- `Future<String> createOrGetChatRoom(String buyerId, String sellerId)`: Alıcı, ilana girip 'Mesaj At' dediğinde, Realtime Database tarafında daha önceden açılmış sohbet olup olmadığını kontrol edip RoomID döndürür.
- `Stream<List<MessageEntity>> watchMessages(String roomId)`: Firestore veya Realtime Database üzerindeki ilgili odaya `snapshot listener` takılarak yeni bir veri yazıldığında ekranı anlık yeniletip (Socket tarzı) UI'da göstermesini sağlayan dinleme metodu.
- `Future<void> sendMessage(String roomId, MessageEntity message)`: Karşı tarafa yazılan mesajın veritabanına timestamp(saat) detayıyla eklendiği kısım.
- `Future<void> launchWhatsApp(String phone, String text)`: (`url_launcher` metodu) Uygulama içine girmeden direkt telefonla "Bu ilana talibim" taslak yazısıyla WhatsApp'ın uygulama içinden uyandırılması.

### D. Profil ve Puanlama (Profile Feature)
Satıcı karnesinin ve uygulamanın ayarlarının yönetimi.
**Yazılacak Görev Metotları:**
- `Future<List<ListingEntity>> fetchUserActiveListings(String uid)`: Profil ekranında spesifik uid'ye sahip kişinin verdiği tüm aktif satış işlemlerinin çekilmesi.
- `Future<void> rateSeller(String sellerId, double ratingCore)`: (İsteğe bağlı) İşlem onaylandıktan sonra satıcının genel profiline yıldız ortalaması yazdırmak için hesaplanan puan güncelleme fonksiyonu.
