# Kurulum rehberi — Ankara Dönercisi Ramazan Usta

## 1. GitHub Pages ve Supabase ayarları

Site statik çalışır; Github Pages üzerinde Node/Express sunucusu çalıştırmaz. Auth ve sipariş işlemleri Supabase Auth, PostgreSQL ve Edge Function üzerinden yapılır. Supabase projesi oluşturduktan sonra Supabase Dashboard → **Project Settings → API** bölümünden Project URL ile public/publishable (eski projelerde `anon`) key'i alıp repo kökündeki `config.js` dosyasında `supabaseUrl` ve `supabaseAnonKey` alanlarına koyun. Key public sayfada göründüğü için gerçek erişim sınırı RLS'dir. **Secret/service_role key'i `config.js`, GitHub Secrets, HTML veya istemci JavaScript'ine hiçbir zaman koymayın.** Repo `public`; bu dosya kaynakta açıkça `YOUR_...` placeholder değerleri içerir.

Supabase CLI ile repo klasöründe:

```bash
npm install -g supabase
supabase login
supabase link --project-ref YOUR_PROJECT_REF
supabase db push
supabase functions deploy create-order
```

`supabase/migrations/` içindeki SQL'i Supabase Dashboard → SQL Editor üzerinden bir defada uygulamak da mümkündür. Ürünleri ekledikten sonra ürün ve varyantların fiyatlarını/aktifliklerini tekrar kontrol edin. `config.js` gerçek Project URL/public key ile değiştirildikten sonra GitHub `main` dalına push edilmesi Pages dağıtımını başlatır.

## 2. İlk yönetici hesabı (ortak admin şifresi yok)

1. Site üzerinden dükkan sahibinin kişisel e-posta adresiyle normal hesap oluşturun; Supabase Auth e-posta doğrulaması açıksa doğrulama bağlantısını da tamamlayın.
2. Supabase Dashboard → **SQL Editor** içinde `docs/admin-promote.sql` dosyasındaki sorguyu çalıştırıp yalnızca e-postayı kendi hesabıyla değiştirin. Bu işlem service/admin ortamında çalışır; tarayıcıdan role yükseltme yolu yoktur.
3. Yönetici siteye aynı hesapla giriş yapınca hesap menüsünde/ana sayfada yönetici panelini görebilir. Yeni siparişler, bu panel açıkken Supabase Realtime üzerinden gelir ve panel içi toast/uyarı gösterilir. Tarayıcı kapalıyken SMS/e-posta/push gönderimi bu sürümde yapılandırılmamıştır.
4. RLS admin izinlerini `public.is_admin()` ile kontrol eder. **`profiles.role` alanını kullanıcıdan gelen metadata ile asla atamayın.** Ek personeli yalnız işletme sahibi güvenilir süreçle terfi ettirsin.

## 3. Menü ve doğrulanmamış gramaj fiyatları

Kaynak QR menüsünde görülen ürünler `supabase/migrations/001_initial_schema.sql` seed'ine alındı. Sayfa fiyatı gramaj seçimine göre değiştiriyor. Her alternatif gramaj seçeneğinin fiyatı araştırma sırasında tek tek görüntülenemedi; SQL yalnız görülen varsayılan varyantları fiyatlandırır, diğer gramajlar `NULL`/satış dışı kalır. İçecek ürün/fiyat listesi kaynaktan çıkarılarak seed edildi. Tavuk/et dönerin alternatif gramaj fiyatları ise kaynaktan doğrulanmadığı için satışa kapalıdır. Canlı sipariş açmadan önce tüm ürün ve fiyatları işletme sahibi onaylasın ve menü ekranında test etsin.

## 4. Sipariş yönetimi ve bildirim

`create-order` Edge Function, gelen kullanıcı access token'ını doğrular; her varyantı veritabanından tekrar okuyup toplamı sunucu tarafında hesaplar; siparişi ve ürün fotoğrafı/adı/fiyatı gibi anlık snapshot'ları kaydeder. Fiyatı veya order total'ı browser'dan kabul etmez. RLS müşterinin yalnız kendi siparişlerini görmesine, admin'in tümünü takip edip durum güncellemesine izin verir. Realtime bildirimi admin dashboard açıkken çalışır. Kalıcı e-posta bildirimi istenirse ayrıca bir e-posta sağlayıcısı, webhook ve secret yapılandırması gerekir; şimdi sessizce eklenmemiştir.

## 5. Ödeme: PayTR kurulumuna kadar

Mevcut sitede kapıda nakit veya POS ile kapıda ödeme seçilebilir; online kart/PayTR seçeneği açık değildir. İstemcide hiçbir kart numarası, CVV veya PayTR gizli anahtarı toplanmaz.

PayTR hazır olduğunda `docs/PAYTR.md` adımlarını izleyin. PayTR merchant credentials Supabase Edge Function secrets'e eklenir. Bu entegrasyonda ayrı `paytr-create-session` ve `paytr-callback` Edge Function uçları/merchant callback URL'leri uygulanmalıdır. `merchant_oid` veritabanındaki sipariş ID'sine bağlanmalı; PayTR imza/HMAC sunucuda hesaplanıp doğrulanmalı; callback doğrulandıktan sonra order `paid`/`payment_failed` yapılmalıdır. Kullanıcıyı döndüren success URL, ödeme onayı değildir. Para akışını gerçek kartla denemeden önce PayTR test mode, callback imzası, tekrar gelen webhook/idempotency ve sipariş tutarını test edin.

## 6. GitHub Pages

Depo adı `ankaradonercisiramazanusta`; `.github/workflows/pages.yml` `main`e push oldukça statik dosyaları yayınlar. İlk kurulumdan sonra GitHub repo **Settings → Pages → Build and deployment → Source: GitHub Actions** seçin. Workflow başarıyla bittiğinde Pages URL'si Actions `Deploy` işi/Pages ekranında görünür. Depo herkese açıktır; müşteri bilgisi, admin kişisel verisi, secret veya gerçek API anahtarı commit etmeyin. `.gitignore`, Supabase yerel function env dosyasını dışarıda tutar.
