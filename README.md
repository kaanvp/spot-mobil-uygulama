# Spot - Mobil İkinci El Pazaryeri

Spot, özellikle yeni bir şehre taşınan kişilerin (öğrenciler, memurlar, aileler) ikinci el ev eşyası ihtiyaçlarını **konum bazlı** ve **bütçe dostu** şekilde karşılamasını sağlayan bir mobil pazar yeri uygulamasıdır.

"Az ama öz" prensibini benimseyen Spot, genel amaçlı platformların karmaşıklığından uzaklaşarak yalnızca **ev eşyaları** dikeyine ve kullanıcının GPS konumuna odaklanır.

---

## 📱 Ekran Görüntüleri

<div align="center">
  <img src="assets/images/anasayfa1.png" width="200" alt="Ana Sayfa">
  <img src="assets/images/haritada%20ürünler2.png" width="200" alt="Haritada Ürünler">
  <img src="assets/images/ürün%20detayı2.png" width="200" alt="Ürün Detayı">
  <img src="assets/images/mesajlar2.png" width="200" alt="Mesajlar">
</div>
<br>
<div align="center">
  <img src="assets/images/ilan%20olusturma2.png" width="200" alt="İlan Oluşturma">
  <img src="assets/images/paket%20olusturma2.png" width="200" alt="Paket Oluşturma">
  <img src="assets/images/talep%20olusturma2.png" width="200" alt="Talep Oluşturma">
  <img src="assets/images/profil2.png" width="200" alt="Profil">
</div>

---

## 🎯 Temel Özellikler

- **Lokasyon Odaklı Arama:** `geolocator` ve `geocoding` kullanılarak GPS üzerinden yarıçap bazlı akıllı ilan filtreleme.
- **Taşınma Paketi (Bundle):** Birbiriyle uyumlu ürünlerin paket halinde indirimli satılabilmesi.
- **Eşya İstiyorum (Item Request):** Kullanıcıların bütçe ve konum belirterek ihtiyaç talebi açması.
- **Gerçek Zamanlı İletişim:** Firebase Realtime DB üzerinden gecikmesiz uygulama içi sohbet veya doğrudan WhatsApp entegrasyonu.
- **Temiz Arayüz:** Reklamsız, sadece amaca yönelik Material Design 3 arayüz tasarımı.

## 🏗️ Mimari Yapı

Proje, **Feature-First Clean Architecture** prensipleriyle geliştirilmiştir. Her özellik (feature) kendi içinde üç temel katmana (Data, Domain, Presentation) ayrılmıştır.

- **State Management:** Riverpod (StreamProvider, FutureProvider, StateNotifier)
- **Routing:** GoRouter (Declarative routing ve ShellRoute alt yapısı)
- **Dependency Injection:** GetIt
- **Backend Servisleri:** Firebase (Firestore, Auth, Storage, Realtime DB)
- **Görsel Yönetimi:** ImgBB API (Resim yükleme) ve Cached Network Image

## 🚀 Kurulum Adımları

Projeyi derlemek ve test etmek için aşağıdaki adımları izleyin:

1. **Depoyu Klonlayın:**
   ```bash
   git clone https://github.com/kaanvp/spot-mobil-uygulama.git
   cd spot_mobil_proje
   ```

2. **Bağımlılıkları Yükleyin:**
   ```bash
   flutter pub get
   ```

3. **Çevre Değişkenlerini (Env) Ayarlayın:**
   Projeyi çalıştırabilmek için bir `.env` dosyasına ihtiyacınız vardır. Kök dizindeki `.env.example` dosyasının adını `.env` olarak değiştirin ve içeriğindeki Firebase / ImgBB anahtarlarını kendi yapılandırmanızla doldurun.
   ```bash
   cp .env.example .env
   ```

4. **Kodu Üretin (Code Generation):**
   Riverpod ve diğer bağımlılıkların ihtiyaç duyduğu dosyaları oluşturmak için:
   ```bash
   dart run build_runner build -d
   ```

5. **Projeyi Çalıştırın:**
   ```bash
   flutter run
   ```

## 📜 Ek Kaynaklar
Daha fazla mimari detay, klasör yapısı, veri akış senaryoları ve hızlı referanslar için proje kök dizinindeki `Spot_Teknik_Dokuman.md` dosyasını inceleyebilirsiniz.
