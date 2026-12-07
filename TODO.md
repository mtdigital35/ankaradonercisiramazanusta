# TODO

## 1. Menü ve sipariş deneyimi
- [x] Kullanıcının verdiği menü sitesini temel alarak Ankara Dönercisi Ramazan Usta markalı, mobil öncelikli dijital menüyü oluştur; Tavuk Döner, Et Döner ve İçecekler kategorilerini, ürüne ait açıklama ve gerçek fiyat/gramaj seçeneklerini göster. QR menüden doğrulanamayan alternatif gramajlar satış dışı tutulur; işletme sahibi canlı sipariş öncesi fiyatları son kez kontrol etmelidir.
- [x] Müşteri ürün ve gramaj seçebilsin, sepete ekleyebilsin, miktarı düzenleyebilsin ve sipariş oluşturma adımına geçebilsin.
- [x] PayTR henüz etkin değilken online kart tahsilatı yapıldığı izlenimi verme; ödeme yöntemi durumunu açıkça göster ve ödeme entegrasyonunu sunucu tarafında tamamlanacak şekilde hazır bırak.
- [x] QR menü görsellerindeki ürün ve görsel içine basılmış yazılar tam görünsün; kart, detay penceresi ve üstteki yuvarlak hero alanında kaynak görsel kırpılmasın.

## 2. Müşteri hesapları ve sipariş geçmişi
- [ ] Hesap oluşturma ve giriş isteğe bağlı olsun: müşteriler e-posta/şifre hesabı açıp giriş yapabilsin; giriş yapmayan müşteri de ad, telefon, teslimat adresi ve kapıda nakit/kart seçimini girerek sipariş verebilsin; misafir siparişi sipariş detaylarıyla admin paneline düşsün.
- [ ] Müşteri açıkça “Bu cihazda bilgilerimi hatırla” seçtiğinde ad, telefon, adres ve seçtiği kapıda ödeme yöntemi sonraki ziyaretlerde aynı cihazda önceden doldurulsun; tercih kapatılırsa bu hatırlatılan bilgiler silinsin; kart numarası/CVV veya başka ödeme sırrı saklanmasın.
- [ ] Misafir siparişi Supabase anonim Auth oturumuna bağlansın; aynı tarayıcı oturumu sürerken kullanıcı sipariş durumunu görebilsin; oturum/veri temizlenirse anonim sipariş geçmişi kaybolabileceği anlaşılır olsun. Supabase Auth Anonymous Sign-Ins etkin (6 Aralık 2026); spam önlemleri/CAPTCHA üretim öncesi hâlâ değerlendirilmelidir.
- [ ] Müşteri hesap oluşturabilsin ve giriş yapabilsin. Hesap akışı opsiyoneldir. Frontend ve Supabase Auth bağlantısı hazır; Supabase Dashboard'da Site URL ve redirect allow-list yapılandırıldı. Türkçe Brevo transactional şablonu hazır ve `send-auth-email` Edge Function yayımlandı; Brevo sender/template/API key ve Auth Hook secret'ı kullanıcı hesabında ayarlanıp canlı kayıt/doğrulama testi yapılmalı.
- [ ] Supabase Auth doğrulama e-postaları Brevo'da oluşturulan Türkçe şablondan gönderilsin. Yayımlanan hook imzayı doğrular ve token hash üzerinden güvenli doğrulama linki oluşturur; Brevo hesabı, API key, template ID ve Hook secret yapılandırılmalı, API key/Hook secret yalnızca Edge Function secrets'te tutulmalıdır.
- [ ] Müşteri kendi geçmiş siparişlerini ve her siparişin güncel durumunu görüntüleyebilsin; başka müşterilerin siparişlerine erişemesin. UI ve RLS hazır; Auth ayarları sonrası uçtan uca müşteri hesabıyla doğrulanmalı.
- [x] Sipariş oluşturma güvenli sunucu fonksiyonundan geçsin; toplam tutar veritabanındaki aktif ürün/gramaj fiyatlarından hesaplansın.

## 3. İşletme yönetici paneli ve bildirim
- [ ] Dükkan sahibi gerçek e-posta adresini sağladıktan sonra normal giriş formundaki `bazuka35` adı e-posta hesabına yönlendirilsin; Auth kullanıcısı oluşturulup `profiles.role=admin` olarak yükseltilsin. Geçici parola frontend veya GitHub'a yazılmasın ve ilk kullanımdan sonra değiştirilsin.
- [x] Dükkan sahibi için ayrı admin rolü ve giriş yapan yöneticiye özel sipariş paneli olsun.
- [x] Admin yeni siparişleri gerçek zamanlı görebilsin ve yeni sipariş geldiğinde panel içi bildirim/toast alsın. Bu bildirim yönetici paneli açıkken çalışır; kapalıyken SMS/e-posta/push kurulmamıştır.
- [x] Admin sipariş durumunu güncelleyebilsin; müşteri kendi siparişinde güncel durumu görsün.
- [x] İlk admin hesabının Supabase Auth'ta nasıl oluşturulacağı ve admin rolünün güvenli biçimde nasıl verileceği açıklansın; hiçbir ortak admin şifresi uygulamaya gömülmesin.

## 4. Supabase backend hazırlığı
- [x] Projede çalıştırılabilir SQL migration ile ürün/gramaj, profil, sipariş ve sipariş kalemi tabloları, indeksler, seed menü, RLS ve yetki kuralları sağlansın.
- [x] Sipariş oluşturma için Edge Function kaynak kodu ve Supabase kurulum/yayınlama adımları bulunsun. Function yeni Supabase projesine yayımlandı ve JWT doğrulaması açık.
- [x] Supabase proje URL'si ile yalnızca public/anon istemci anahtarının ön yüze nerede ekleneceği açıklansın; service-role anahtarı hiçbir zaman frontend'e veya GitHub deposuna konmasın. Public publishable key `config.js` içinde kullanılmaktadır.

## 5. PayTR ve yayınlama
- [x] PayTR entegrasyonu uygulanmamışsa bunu açıkça belirt; token üretimi ve callback için sunucu tarafında ayrılmış kod noktaları, gereken değişkenler, URL'ler ve test adımları belgede olsun.
- [x] Proje `ankaradonercisiramazanusta` adlı GitHub deposunda, GitHub Pages ile statik olarak yayınlanabilsin; Actions iş akışı ve GitHub ayarı belgede bulunsun. Canlı URL: https://mtdigital35.github.io/ankaradonercisiramazanusta/.
- [x] Kamuya açık depoya hiçbir API anahtarı, parola, canlı mağaza bilgisi veya service-role credential yazılmasın. Tarayıcıda görünen publishable key public kullanım içindir; service-role ve ödeme/SMTP secrets repoda değildir.
