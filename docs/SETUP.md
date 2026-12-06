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

Türkçe doğrulama e-postasının Brevo'da saklanan şablonla gönderilmesi isteniyor. Bu nedenle standart SMTP değil, Supabase **Send Email Hook → Brevo Transactional API** akışı kullanılacak. Hook açıkken Auth e-postalarını hook gönderir; Supabase SMTP devre dışı kalır. `send-auth-email` fonksiyonu yayımlandı ve `docs/brevo-auth-template.html` dosyası hazır, ancak Brevo sender/template/API key ve Hook secret ayarlanmadan Send Email Hook etkinleştirilmeyecek; bu ayarlara kadar Auth e-postası tamamlanmış değildir.

1. Brevo hesabı oluşturun/giriş yapın. Özel alan adı olmadığı için erişiminiz olan bir e-posta adresini Brevo'da sender olarak ekleyip gelen 6 haneli kodla doğrulayın (**Settings → Senders, Domains, IPs → Senders**). Brevo ücretsiz alan adlarını DKIM/DMARC ile doğrulayamaz; gönderen adresini geçici olarak kendi transactional alan adıyla değiştirebilir. Bu yöntem teslimat ve marka görünümü bakımından geçici/test amaçlıdır; üretimde işletmeye ait alan adı doğrulanmalıdır ([sender doğrulama](https://help.brevo.com/hc/en-us/articles/208836149-Create-a-new-sender-From-name-and-From-email), [gönderici gereklilikleri](https://help.brevo.com/hc/en-us/articles/14925263522578-Comply-with-Gmail-Yahoo-and-Microsoft-s-requirements-for-email-senders)).
2. Brevo'da yeni bir **transactional email template** oluşturun. Şablonun HTML gövdesine `docs/brevo-auth-template.html` içeriğini koyun; Brevo'nun **New Template Language** değişkenleri (`{{ params.action_title }}`, `{{ params.action_message }}`, `{{ params.button_label }}`, `{{ params.action_url }}`, `{{ params.otp }}`) kullanılmalıdır. Gönderen olarak doğruladığınız adresi, gönderen adını `Ankara Dönercisi Ramazan Usta`, konuyu `Hesabınız için bir işlem gerekiyor` seçin ve template ID'sini not edin. Supabase doğrulama bağlantıları bozulmasın diye Brevo'da click/open link tracking'i kapalı tutun ([Brevo template API](https://developers.brevo.com/reference/send-transac-email), [Brevo template değişkenleri](https://help.brevo.com/hc/en-us/articles/4402386448530--Manual-Personalize-your-messages-with-dynamic-content-Brevo-Template-Language), [Supabase e-posta şablonları](https://supabase.com/docs/guides/auth/auth-email-templates)).
3. Brevo'da bu proje için bir **API key** oluşturun (SMTP key değil). Yeni hesapta transactional gönderim kapalıysa Brevo desteğinden etkinleştirme gerekebilir. Supabase Dashboard → **Edge Functions → Secrets** bölümüne `BREVO_API_KEY` ve `BREVO_AUTH_TEMPLATE_ID` değerlerini girin. Bu değerleri sohbete, GitHub'a, HTML'ye veya istemci JavaScript'ine koymayın.
4. `send-auth-email` Edge Function yayımlandı ve JWT doğrulaması kapalıdır; herkese açık endpoint'i `https://hrcbadmzoxdpmvfzeium.supabase.co/functions/v1/send-auth-email` adresidir. Supabase Dashboard → **Authentication → Hooks → Send Email** bölümünde bu HTTPS endpoint'ine bir hook hazırlayın. Oluşturulan `v1,whsec_...` imza secret'ını hem Edge Function secrets'te `SEND_EMAIL_HOOK_SECRET` olarak hem de hook ayarındaki secret alanında aynı şekilde kullanın. Önce tüm üç değer girilip sonrasında Hook etkinleştirilmelidir. Function her istekte Supabase imzasını doğrular; JWT doğrulamasının kapalı olması tek başına erişim izni vermez. Hook açıkken Supabase SMTP kullanılmaz. Kod güncellenirse CLI ile `supabase functions deploy send-auth-email --no-verify-jwt` komutuyla yeniden yayımlanabilir.
5. Canlı sitede test hesabı oluşturun. Türkçe e-posta, Brevo template ID'si, doğrulama butonu/linki ve kayıt sonrası siteye dönüşü kontrol edin. E-posta doğrulamasını kapatmayın. Hook kodu signup, e-posta doğrulama, davet, magic link, şifre yenileme, e-posta değişimi ve Auth güvenlik bildirimlerini ortak Türkçe şablon üzerinden işler.

Supabase'in yerleşik paylaşımlı SMTP hizmeti üretim için değildir: yalnızca proje ekibindeki önceden yetkilendirilmiş adreslere gönderim yapar, gönderim sayısı sınırlıdır ve SLA sunulmaz. Bu projede e-posta doğrulamasını kapatmak yerine Send Email Hook üzerinden Brevo kullanılacak; özel SMTP de alternatif bir seçenektir. Kaynak: [Supabase custom SMTP rehberi](https://supabase.com/docs/guides/auth/auth-smtp).

Uygulamanın hesap formu Supabase Auth e-posta/şifre kaydını kullanır. Brevo secrets ve Send Email Hook yapılandırılıp başarılı bir test yapılmadan gerçek müşteri kaydını üretimde kullanmayın.

## Hesapsız sipariş ve cihazda hatırlama

Checkout'ta hesap açmak zorunlu değildir. Misafir siparişi oluştururken istemci Supabase Auth `signInAnonymously()` ile bir anonim oturum açar ve aynı JWT üzerinden mevcut `create-order` Edge Function'ına sipariş gönderir. Anonim kullanıcı `authenticated` rolüyle çalıştığı için sipariş sahipliği/RLS ve admin listesi korunur. Supabase Dashboard → Authentication → Sign In / Providers → Anonymous Sign-Ins bu projede 6 Aralık 2026 tarihinde etkinleştirilip kaydedildi. Confirm email ayarı açık bırakıldı. Anonim girişte CAPTCHA/Cloudflare Turnstile ayrıca etkinleştirilmesi önerilir.

Müşteri “Bu cihazda bilgilerimi hatırla” kutusunu seçtiğinde ad, telefon, teslimat adresi ve nakit/POS seçimi yalnızca aynı tarayıcıdaki localStorage'da tutulur. Seçim kaldırılıp sipariş gönderilirse kayıtlı değerler temizlenir. Kart numarası veya güvenlik kodu alınmaz ve saklanmaz. Anonim hesap kalıcı müşteri hesabı değildir: tarayıcı verileri/oturumu silinirse veya başka cihaza geçilirse misafir sipariş geçmişine erişilemez. Supabase anonim kullanıcı temizliğini otomatik yapmıyor; kötüye kullanım riski için CAPTCHA/Cloudflare Turnstile ve limitler değerlendirilmelidir. Varsayılan anonim giriş sınırı IP başına saatte 30'dur ([Supabase Anonymous Sign-Ins](https://supabase.com/docs/guides/auth/auth-anonymous)).

## Supabase e-posta sınırı

Supabase'ın varsayılan paylaşımlı SMTP hizmeti proje genelinde saatte **2 e-posta** ile sınırlıdır ve normalde yalnızca kuruluş/proje ekibinde izinli e-posta adreslerine gönderir. Bu nedenle peş peşe üç hesap doğrulama e-postası istemek üçüncü istekte `email rate limit exceeded` / `over_email_send_rate_limit` hatasına yol açabilir. Ayrıca aynı adres için signup doğrulama isteğinde varsayılan 60 saniyelik aralık vardır. Bu projede Brevo `Send Email Hook` henüz etkin değil; yayımlanmış Edge Function tek başına Auth e-postalarını Brevo üzerinden göndermez. E-posta doğrulamasını kapatmak güvenli çözüm değildir. Özel SMTP veya imza doğrulamalı Send Email Hook ayarlanmalı, sonra test edilmelidir ([Supabase Auth rate limits](https://supabase.com/docs/guides/auth/rate-limits), [Supabase test auth flows](https://supabase.com/docs/guides/auth/testing-auth-flows)).

## 2. İlk yönetici hesabı

1. SMTP ve e-posta teslimi hazır olduktan sonra dükkan sahibi canlı site üzerinden kendi kişisel e-posta adresiyle normal hesap oluşturur ve doğrulama e-postasını tamamlar.
2. Supabase Dashboard → **SQL Editor** içinde `docs/admin-promote.sql` dosyasındaki sorguyu çalıştırıp yalnızca `DUKKAN_SAHIBI_EPOSTASI@ORNEK.COM` bölümünü gerçek hesap e-postasıyla değiştirin.
3. Siteye aynı hesapla tekrar giriş yapınca yönetici paneli açılır. Ortak admin şifresi yoktur; rol yalnızca güvenilir SQL işlemiyle verilir.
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
