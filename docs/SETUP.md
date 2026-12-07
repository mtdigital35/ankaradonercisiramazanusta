# Kurulum rehberi — Ankara Dönercisi Ramazan Usta

## Canlı site ve mevcut backend durumu

- Site: https://mtdigital35.github.io/ankaradonercisiramazanusta/
- GitHub deposu: https://github.com/mtdigital35/ankaradonercisiramazanusta
- Supabase projesi: `hrcbadmzoxdpmvfzeium` (EU Central 1).
- `001_initial_schema` ve `security_definer_acl` migration'ları uygulandı. Ürün ve fiyat verisi yüklendi; 34 aktif ürün ve 35 fiyatlı/satışa açık varyant var. QR menüde fiyatı doğrulanamayan alternatif gramajlar kapalıdır.
- `create-order` Edge Function yayımlandı, JWT doğrulaması açık. Kullanıcı access token'ı gerekir; toplam tutar Supabase verisinden yeniden hesaplanır. Public publishable key ile menü okuma ve oturumsuz isteğin reddedilmesi kontrol edildi.
- `config.js`, canlı Supabase URL'si ve public `sb_publishable_...` key ile ayarlandı. Bu key'in public olması normaldir. Service-role/secret key GitHub'a konmadı.
- GitHub Actions Pages kaynağı açık; `main` push'ları otomatik yayımlar.

## 1. Müşteri hesapları için Auth ayarları

Supabase Dashboard → bu proje → **Authentication → URL Configuration** bölümünde şu ayarlar tamamlandı:

- **Site URL:** `https://mtdigital35.github.io/ankaradonercisiramazanusta/`
- **Redirect URLs** allow-list: aynı tam URL, sonundaki `/` dâhil.

Türkçe doğrulama e-postası Brevo Transactional API üzerinden gönderilecek. `send-auth-email` yayımlandı; Brevo sender doğrulandı, Türkçe transactional template ID `1` etkin ve `BREVO_API_KEY`, `BREVO_AUTH_TEMPLATE_ID`, `SEND_EMAIL_HOOK_SECRET` Supabase Edge Function Secrets'e kaydedildi. Send Email Hook doğru endpoint ve eşleşen imza secret'ıyla oluşturuldu ancak **kapalı**; sahibin onayladığı test alıcısına bir kontrollü test yapılana kadar kapalı kalacak. Hook açıldığında Supabase'in Auth e-posta şablonları kullanılmaz.

1. **Tamamlandı:** Brevo'da doğrulanmış bir sender var. Gönderen adresi ve API credential'ları herkese açık depoda tutulmaz.
2. **Tamamlandı:** `docs/brevo-auth-template.html` kaynağından oluşturulan Türkçe transactional template ID `1` ile etkinleştirildi. Supabase doğrulama bağlantıları için Brevo'da link/open tracking kapalı tutulmalıdır ([Brevo template API](https://developers.brevo.com/reference/send-transac-email), [template variables](https://help.brevo.com/hc/en-us/articles/4402386448530--Manual-Personalize-your-messages-with-dynamic-content-Brevo-Template-Language)).
3. **Tamamlandı:** Brevo Transactional API anahtarı ve template ID `1`, Supabase **Edge Functions → Secrets** bölümüne kaydedildi. API anahtarı sohbet içinde paylaşılmış olduğundan kurulum doğrulandıktan sonra Brevo'da yenileyip eski anahtarı iptal edin; gizli anahtarı frontend veya GitHub'a koymayın.
4. **Hazır, şu an kapalı:** `send-auth-email` Edge Function yayımlandı, JWT doğrulaması kapalıdır; endpoint `https://hrcbadmzoxdpmvfzeium.supabase.co/functions/v1/send-auth-email`. **Authentication → Hooks → Send Email** içindeki hook bu HTTPS endpoint'ine bağlandı; aynı `v1,whsec_...` secret'ı hook'a ve `SEND_EMAIL_HOOK_SECRET` olarak Edge Function Secrets'e kaydedildi. İmza her istekte doğrulanır. Kontrollü testten ve açık onaydan sonra switch'i etkinleştirin; etkinleşince Supabase SMTP ve e-posta şablonları devreden çıkar. Kod değişirse `supabase functions deploy send-auth-email --no-verify-jwt` ile yeniden yayımlayın.
5. Hook'u etkinleştirmeden önce sahibin onayladığı test adresine tek bir kontrollü doğrulama e-postası gönderin; Türkçe içerik, template ID `1`, doğrulama bağlantısı ve siteye dönüşü denetleyin. Alıcı henüz belirtilmediği için test e-postası gönderilmedi. E-posta doğrulamasını kapatmayın. Hook signup, doğrulama, davet, magic link, şifre yenileme, e-posta değişimi ve güvenlik bildirimlerini ortak şablondan işler.

Supabase'in yerleşik paylaşımlı SMTP hizmeti üretim için değildir: yalnızca proje ekibindeki önceden yetkilendirilmiş adreslere gönderim yapar, gönderim sayısı sınırlıdır ve SLA sunulmaz. Bu projede e-posta doğrulamasını kapatmak yerine Send Email Hook üzerinden Brevo kullanılacak; özel SMTP de alternatif bir seçenektir. Kaynak: [Supabase custom SMTP rehberi](https://supabase.com/docs/guides/auth/auth-smtp).

Uygulamanın hesap formu Supabase Auth e-posta/şifre kaydını kullanır. Brevo secrets ve Send Email Hook yapılandırılıp başarılı bir test yapılmadan gerçek müşteri kaydını üretimde kullanmayın.

## Hesapsız sipariş ve cihazda hatırlama

Checkout'ta hesap açmak zorunlu değildir. Misafir siparişi oluştururken istemci Supabase Auth `signInAnonymously()` ile bir anonim oturum açar ve aynı JWT üzerinden mevcut `create-order` Edge Function'ına sipariş gönderir. Anonim kullanıcı `authenticated` rolüyle çalıştığı için sipariş sahipliği/RLS ve admin listesi korunur. Supabase Dashboard → Authentication → Sign In / Providers → Anonymous Sign-Ins bu projede 6 Aralık 2026 tarihinde etkinleştirilip kaydedildi. Confirm email ayarı açık bırakıldı. Anonim girişte CAPTCHA/Cloudflare Turnstile ayrıca etkinleştirilmesi önerilir.

Müşteri “Bu cihazda bilgilerimi hatırla” kutusunu seçtiğinde ad, telefon, teslimat adresi ve nakit/POS seçimi yalnızca aynı tarayıcıdaki localStorage'da tutulur. Seçim kaldırılıp sipariş gönderilirse kayıtlı değerler temizlenir. Kart numarası veya güvenlik kodu alınmaz ve saklanmaz. Anonim hesap kalıcı müşteri hesabı değildir: tarayıcı verileri/oturumu silinirse veya başka cihaza geçilirse misafir sipariş geçmişine erişilemez. Supabase anonim kullanıcı temizliğini otomatik yapmıyor; kötüye kullanım riski için CAPTCHA/Cloudflare Turnstile ve limitler değerlendirilmelidir. Varsayılan anonim giriş sınırı IP başına saatte 30'dur ([Supabase Anonymous Sign-Ins](https://supabase.com/docs/guides/auth/auth-anonymous)).

## Supabase e-posta sınırı

Supabase'ın varsayılan paylaşımlı SMTP hizmeti proje genelinde saatte **2 e-posta** ile sınırlıdır ve normalde yalnızca kuruluş/proje ekibinde izinli e-posta adreslerine gönderir. Bu nedenle peş peşe üç hesap doğrulama e-postası istemek üçüncü istekte `email rate limit exceeded` / `over_email_send_rate_limit` hatasına yol açabilir. Ayrıca aynı adres için signup doğrulama isteğinde varsayılan 60 saniyelik aralık vardır. Bu projede Brevo `Send Email Hook` henüz etkin değil; yayımlanmış Edge Function tek başına Auth e-postalarını Brevo üzerinden göndermez. E-posta doğrulamasını kapatmak güvenli çözüm değildir. Özel SMTP veya imza doğrulamalı Send Email Hook ayarlanmalı, sonra test edilmelidir ([Supabase Auth rate limits](https://supabase.com/docs/guides/auth/rate-limits), [Supabase test auth flows](https://supabase.com/docs/guides/auth/testing-auth-flows)).

## 2. İlk yönetici hesabı

1. Yönetici hesabı için gerçek e-posta adresi gereklidir; yalnızca kullanıcı adı Supabase Auth hesabı oluşturmaz. İstenen `bazuka35` giriş adı, gerçek e-posta `config.js` içindeki `adminLoginEmail` alanına bağlandığında bu hesaba yönlendirilir.
2. Gerçek e-posta yanıtı geldikten sonra bu adresle doğrulanmış Auth kullanıcısı oluşturun. Ardından Supabase Dashboard → **SQL Editor** içinde `docs/admin-promote.sql` sorgusundaki `DUKKAN_SAHIBI_EPOSTASI@ORNEK.COM` metnini bu adresle değiştirip çalıştırın.
3. Bu adımlar tamamlanınca `bazuka35` + sahibin seçtiği şifre ile normal giriş, `profiles.role='admin'` rolü üzerinden yönetici panelini açar. Parola frontend/GitHub'a yazılmaz; sohbet içinde paylaşılmış zayıf geçici parolayı ilk girişten sonra değiştirin.
4. Yeni siparişler, yönetici paneli açıkken Supabase Realtime ile panel içi uyarı verir. Bu sürümde tarayıcı kapalıyken SMS, e-posta veya push sipariş bildirimi gönderilmez.

## 3. Menü ve fiyatları onaylama

Başlangıç menüsü verilen QR menüden işlendi. Bazı alternatif gramajların fiyatı kaynaktan doğrulanamadığı için o varyantlar veritabanında `price_kurus = NULL` ve `is_available = false` olarak tutulur; sepete eklenemez. Canlı sipariş almadan önce dükkan sahibi tüm ürünleri, gramajları ve fiyatları kontrol etmelidir. Yanlış/eksik fiyatları `public.product_variants` tablosunda güncelleyin; menü sitede Supabase'ten okunur.

## 4. Sipariş güvenliği ve test

`create-order` fonksiyonu kullanıcı access token'ını doğrular; istemciden gelen fiyatı kabul etmez ve ürün fiyatını DB'den okur. RLS müşterinin yalnız kendi siparişlerini, admin'in tüm siparişleri görmesini sağlar. Durum güncelleme RPC'si admin rolünü kontrol eder. Yönetici paneli açıkken yeni kayıt Realtime ile görünür.

Auth ayarlarından sonra sırayla: müşteri hesabı oluşturun/doğrulayın, kapıda ödeme seçerek test siparişi verin, sipariş geçmişinde görünmesini ve admin panelinde durum değişikliğini kontrol edin. Test tamamlanmadan gerçek müşteri siparişine açmayın.

## 5. Ödeme — PayTR sona bırakıldı

PayTR entegrasyonu etkin değildir. Online kart seçeneği görünmez; şimdilik kapıda nakit veya kapıda POS seçilebilir. PayTR merchant bilgileri alındıktan sonra [docs/PAYTR.md](./PAYTR.md) içindeki `paytr-create-session` ve `paytr-callback` sunucu fonksiyonlarını uygulayın. Merchant secrets yalnızca Supabase Edge Function secrets bölümüne konmalıdır. Callback hash doğrulanmadan siparişi ödenmiş saymayın.

## 6. Yayın ve gizli anahtarlar

Depo `ankaradonercisiramazanusta` herkese açıktır. GitHub `main` dalına yapılan push Pages dağıtımını başlatır. `config.js` içinde sadece Project URL ve public/publishable key bulunabilir. Supabase `service_role` anahtarı, SMTP şifresi ve PayTR merchant secret'ları hiçbir zaman GitHub, `config.js`, HTML veya istemci JavaScript'ine konmamalıdır.
