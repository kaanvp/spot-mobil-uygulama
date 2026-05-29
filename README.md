<div align="center">
  <img src="https://via.placeholder.com/150x150?text=Logo+Gelecek" alt="Spot Logo" width="120" height="120">
  
  # Spot - Yeni Nesil İkinci El Alışveriş
  
  **Yakınınızdaki eşyaları keşfedin, kullanmadıklarınızı kolayca nakite çevirin.**

  <p align="center">
    <img src="https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter">
    <img src="https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black" alt="Firebase">
    <img src="https://img.shields.io/badge/Riverpod-1A202C?style=for-the-badge&logo=dart&logoColor=white" alt="Riverpod">
    <img src="https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Dart">
  </p>
</div>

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

## 🌟 Proje Hakkında

**Spot**, klasik ilan platformlarının hantallığından uzak, tamamen kullanıcı deneyimi (UX) odaklı tasarlanmış modern bir mobil pazar yeridir. Kullanıcılar ister tek bir ürünü, isterlerse de birbiriyle uyumlu ürünleri **"Bundle" (Paket)** halinde avantajlı olarak satabilirler.

Haversine algoritması ile desteklenen **lokasyon bazlı arama** sayesinde kullanıcılar, tam olarak bulundukları çevredeki fırsatları anında görebilir ve hızlıca iletişime geçebilirler.

### 🔥 Öne Çıkan Özellikler

- 📍 **Akıllı Lokasyon:** Çevrenizdeki (örn: 10km yarıçapındaki) ilanları anında filtreleme ve harita üzerinde görüntüleme yeteneği.
- 📦 **Bundle (Paket) Sistemi:** Birbiriyle uyumlu birden fazla ürünü tek bir ilan altında toplayıp satabilme özgürlüğü.
- 💬 **Gerçek Zamanlı Mesajlaşma:** Alıcı ve satıcılar arasında Firebase altyapısıyla çalışan, anlık ve güvenli sohbet deneyimi.
- ⚡ **Yüksek Performans & Akıcı UI:** Riverpod ile kusursuz state yönetimi ve Material Design 3 prensipleriyle hazırlanmış estetik arayüz.
- 🔐 **Güvenli Altyapı:** Çevre değişkenleri (`.env`) ile korunan API yapısı ve Firebase Authentication ile güvenli giriş.

---

## 🛠️ Kullanılan Teknolojiler

| Kategori | Teknoloji / Paket |
| :--- | :--- |
| **Framework** | Flutter (Material Design 3) |
| **State Management** | Riverpod & Riverpod Generator |
| **Backend & DB** | Firebase (Firestore, Auth, Storage, Realtime DB) |
| **Görsel Yönetimi** | ImgBB API, Cached Network Image, Image Picker |
| **Routing** | GoRouter |
| **Harita & Konum** | Geolocator, Flutter Map, Geocoding, LatLong2 |
| **Mimari** | Clean Architecture (Feature-First) |

---

## 🚀 Kurulum & Çalıştırma

Projeyi kendi bilgisayarınızda derlemek ve geliştirmek için aşağıdaki adımları izleyebilirsiniz.

### Ön Koşullar
- Flutter SDK (v3.11.1 veya üzeri)
- Dart SDK
- Android Studio / VS Code

### Kurulum Adımları

1. **Depoyu Klonlayın:**
   ```bash
   git clone https://github.com/KULLANICI_ADINIZ/spot_mobil_proje.git
   cd spot_mobil_proje
   ```

2. **Bağımlılıkları Yükleyin:**
   ```bash
   flutter pub get
   ```

3. **Çevre Değişkenlerini (Env) Ayarlayın:**
   Proje ana dizininde bulunan `.env.example` dosyasının adını `.env` olarak değiştirin ve kendi Firebase/ImgBB API anahtarlarınızı girin.
   *(Not: Güvenlik nedeniyle `.env` dosyası repoda bulunmamaktadır, manuel oluşturulmalıdır).*

4. **Code Generation (Gerekliyse):**
   Riverpod generator vb. oluşturulmuş dosyaları güncellemek için:
   ```bash
   dart run build_runner build -d
   ```

5. **Uygulamayı Başlatın:**
   ```bash
   flutter run
   ```

---

<div align="center">
  <p>Sevgiyle, kodla ve bolca kahve ile geliştirildi ☕</p>
</div>
