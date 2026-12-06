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

Kalan işlem, Auth e-posta doğrulaması açık kalacak şekilde bir özel SMTP sağlayıcısı bağlayıp doğrulama bağlantısını test etmektir. Bu projede harici SMTP sağlayıcısı henüz kurulmamıştır.

1. Seçilen sağlayıcı **Brevo**'dur. Özel alan adı olmadığı için önce erişiminiz olan bir e-posta adresini Brevo'da gönderici olarak ekleyip, o adrese gelen 6 haneli kodla doğrulayın (**Settings → Senders, Domains, IPs → Senders**). Brevo, ücretsiz e-posta alan adlarının DKIM/DMARC ile doğrulanamayacağını ve gönderici adresini geçici olarak kendi transactional alan adıyla değiştirebileceğini belirtiyor; bu yöntem geçici test içindir ve teslimat/markalı gönderici garantisi vermez. Üretim için daha sonra işletmeye ait alan adının doğrulanması önerilir ([sender oluşturma](https://help.brevo.com/hc/en-us/articles/208836149-Create-a-new-sender-From-name-and-From-email), [gönderici gereklilikleri](https://help.brevo.com/hc/en-us/articles/14925263522578-Comply-with-Gmail-Yahoo-and-Microsoft-s-requirements-for-email-senders)).
2. Brevo **Settings → SMTP & API → SMTP** bölümünden SMTP login değerini alın ve bu uygulama için ayrı bir **SMTP key** üretin. SMTP key, API key'den farklıdır. Yeni hesapta transactional e-posta gönderimi etkin değilse Brevo desteğinden etkinleştirme gerekebilir ([SMTP key rehberi](https://help.brevo.com/hc/en-us/articles/7959631848850-Create-and-manage-your-SMTP-keys), [Brevo transactional SMTP](https://help.brevo.com/hc/en-us/articles/7924908994450-Send-transactional-emails-using-Brevo-SMTP)).
3. Supabase Dashboard → **Authentication → Emails → SMTP Settings** bölümünde **Enable custom SMTP** seçeneğini açın. **Host** `smtp-relay.brevo.com`, **Port** `587`, **Username** Brevo SMTP sayfasında görünen login, **Password** Brevo SMTP key olmalıdır. Brevo'nun önerdiği port 587'dir; gönderici adı `Ankara Dönercisi Ramazan Usta`, sender e-postası ise Brevo'da doğruladığınız adres olsun ([Brevo port rehberi](https://help.brevo.com/hc/en-us/articles/10905415650322-Which-SMTP-port-should-I-use-Port-587-465-or-2525)).
4. Kaydedip canlı sitede test hesabı oluşturun; gelen doğrulama e-postasını, gönderen adını/adresini ve doğrulama bağlantısının siteye dönüşünü kontrol edin. SMTP key'i sohbete, GitHub'a, bu depoya veya istemci dosyalarına koymayın; yalnızca Supabase Dashboard'daki SMTP password alanına girin. E-posta doğrulamasını kapatmayın.

Supabase'in yerleşik paylaşımlı SMTP hizmeti üretim için değildir: yalnızca proje ekibindeki önceden yetkilendirilmiş adreslere gönderim yapar, gönderim sayısı sınırlıdır ve SLA sunulmaz. E-posta doğrulamasını kapatmak yerine özel SMTP kurun. Kaynak: [Supabase custom SMTP rehberi](https://supabase.com/docs/guides/auth/auth-smtp).

Uygulamanın hesap formu Supabase Auth e-posta/şifre kaydını kullanır. SMTP ve doğrulama e-postası tamamlanmadan gerçek müşteri kaydı ile e-posta dönüşünü üretim koşulunda test etmeyin.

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
