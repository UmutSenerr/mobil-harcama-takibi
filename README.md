# Mobil Harcama Takibi

İnternetsiz (offline-first) tam çalışabilen, modern ve minimalist tasarımlı, grafik destekli **Flutter + SQLite + Firebase** kişisel bütçe ve harcama takip uygulaması.

## Özellikler

- **Offline-First SQLite Altyapısı:** Tüm gelir, gider ve özel kategoriler cihazda SQLite üzerinde saklanır; internet olmadan tüm özellikler eksiksiz çalışır.
- **Gelir/Gider & Özel Kategori Yönetimi:** İşlem ekleme, düzenleme, kaydırarak silme, arama/filtreleme ve renk/ikon özelleştirmeli kategori yönetimi.
- **3 Farklı Etkileşimli Grafik (`fl_chart`):**
  1. **Halka (Donut) Grafik:** Seçili aydaki kategori bazlı harcama/gelir dağılımı.
  2. **Çubuk (Bar) Grafik:** Son 6 ayın gelir-gider karşılaştırması.
  3. **Çizgi (Line) Grafik:** Seçili ay boyunca günlük harcama/gelir trendi.
- **Opsiyonel Firebase Bulut Yedekleme:** Misafir/offline modda başlar; Firebase yapılandırıldığında e-posta/şifre ile giriş yapıp Cloud Firestore üzerinden çift yönlü (`updated_at` Last-Write-Wins) senkronizasyon yapılabilir.
- **Modern & Minimalist Arayüz:** Sistem, Açık ve Koyu tema desteği, Türkçe tarih ve `₺` para birimi biçimlendirmesi.

## Çalıştırma

```bash
flutter pub get
flutter run
```

> **Windows Notu:** Windows masaüstünde eklentilerle derleme yapmak için Ayarlar → Sistem → Geliştiriciler İçin bölümünden **Geliştirici Modu (Developer Mode)** açık olmalıdır (`start ms-settings:developers`). Android/iOS emülatör veya cihazlarında doğrudan `flutter run` yeterlidir.

## Firebase Kurulumu (Opsiyonel Bulut Senkronizasyonu)

Uygulama Firebase yapılandırması olmadan da offline olarak sorunsuz çalışır. Bulut yedeklemeyi aktifleştirmek için:

1. [Firebase Console](https://console.firebase.google.com/) üzerinde yeni bir proje oluşturun.
2. **Authentication → Sign-in method** bölümünden **Email/Password** sağlayıcısını etkinleştirin.
3. **Firestore Database** oluşturun ve güvenlik kurallarını kullanıcı bazlı ayarlayın:
   ```text
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       match /users/{userId}/{document=**} {
         allow read, write: if request.auth != null && request.auth.uid == userId;
       }
     }
   }
   ```
4. FlutterFire CLI ile projeyi bağlayın:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
5. Oluşturulan `lib/firebase_options.dart` dosyasını `lib/data/remote/firebase_sync_service.dart` içindeki `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` satırına bağlayın.
