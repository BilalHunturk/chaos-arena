# Kaotik 2D Takım Savaşı — Tasarım Belgesi (v1)

Tarih: 2026-11-20 · Durum: onay bekliyor

> İşaretler: **[Karar]** = birlikte konuşup kararlaştırdığımız şey. **[Önerim]** = benim doldurduğum ve itiraz edilebilecek şey. **[Geliştiriciye]** = uygulama sırasında ayarlanacak ayrıntı.

---

## 1. Amaç ve neden

Arkadaşlarla telefondan, bir oda koduyla girilip oynanan; **yandan görünümlü, platformlu, çok hareketli ve kaotik** bir takım savaşı oyunu.

Oyunun ruhu: herkes havada, sürekli dash atıyor, kaçıyor, kovalıyor. Yerde durup bekleyen kaybeder; hareket eden kazanır. Savaş hiç durmaz, ölen birkaç saniyede geri döner.

**Başarı (v1):** Sen ve 5 arkadaşın, farklı evlerden telefonlarınızla aynı odaya girip 3'e 3 bayrak kapma maçı oynuyorsunuz ve eğleniyorsunuz.

## 2. Hedefler, hedef olmayanlar, kaçınılacaklar

**Hedefler (v1)**
- [Karar] 2D yan görünüm, platformlu harita.
- [Karar] Her karakterde dash; havada da kullanılabilir.
- [Karar] 3 özgün karakter: zincirli savaşçı, toprak büken, kılıç ustası.
- [Karar] Mod: bayrak kapma, 3'e 3.
- [Karar] Oda kodu ile arkadaşlarla oynama; sunucu ilk aşamada kullanıcının bilgisayarı.
- [Önerim] Bilgisayarda klavye ile de oynanabilir (geliştirme ve test için).
- [Karar] **Tarayıcı sürümü:** iPhone, Android ve bilgisayardan bir bağlantıyla oynanır. [Önerim] Android için ayrıca APK.

**Hedef olmayanlar (v1'de yok, ileride olabilir)**
- Takım kaptanlarının haritayı düzenlediği mod (ama harita yapısı buna hazır kurulacak — bkz. §7).
- Araç ilerletme ve bölge tutma modları.
- Mağaza yayını, hesap sistemi, yabancılarla eşleştirme, sıralama, karakter açma/ilerleme.
- Botlar (yapay zekâ oyuncular).
- Bulut sunucusu.
- Gerçek (App Store) iPhone uygulaması — iPhone'lular tarayıcıdan oynar.
- Son hâli çizimler, müzik — v1 basit şekiller ve renklerle oynanır.

**Kaçınılacaklar (çalışsa bile başarısızlık sayılır)**
- Dash'in ağır, gecikmeli ya da "kayan" hissettirmesi. Kendi karakterin parmağına anında tepki vermeli.
- Bekleme: uzun yeniden doğma, uzun lobi, uzun maç sonu ekranları.
- Telefonda iki başparmakla oynanamayacak kadar çok buton.
- Bir karakterin açıkça diğerlerinden üstün olması.
- Karakterlerin başka oyun/dizilerin karakterlerinin kopyası gibi görünmesi (ad, görünüş).

## 3. Kısıtlar

- **Motor:** Godot 4 (güncel kararlı sürüm), GDScript.
- **Sunucu:** Aynı Godot projesinin ekransız (headless) sunucu modu, kullanıcının Windows bilgisayarında çalışır.
- **Ağ erişimi:**
  - Aynı Wi-Fi'da: doğrudan çalışır.
  - Farklı evlerden: bir **tünel servisi** (ücretsiz, HTTPS/WSS veren; ör. Cloudflare Tunnel türü). Tarayıcı sürümü güvenli sayfadan yüklendiği için sunucuya güvenli WebSocket (wss://) ile bağlanmak zorunda; tünel hem dışarıdan erişimi (CGNAT dahil) hem de güvenli bağlantıyı çözer. [Geliştiriciye] Kullanıcının bağlantısında test etmek ve adım adım kurulum notu yazmak.
- **Dışa aktarma:**
  - **Web (asıl hedef):** Godot web dışa aktarması, tek iş parçacıklı (thread'siz) mod — iPhone Safari uyumluluğu için. iPhone'da "Ana Ekrana Ekle" ile tam ekran açılması desteklenmeli.
  - **Barındırma:** oyun dosyaları ücretsiz statik bir yerde (ör. GitHub Pages / itch.io) veya aynı tünel üzerinden kullanıcının bilgisayarından sunulur. [Geliştiriciye] En az adımlı olanı seçmek.
  - **Android APK (isteğe bağlı):** Android SDK ile.
  - **Bilgisayar:** Windows çalıştırılabilir dosyası (geliştirme ve oynama).

## 4. Yaklaşımlar (ağ mimarisi)

| Yaklaşım | Artı | Eksi | Sonuç |
|---|---|---|---|
| 1. Bir telefon oda açar, diğerleri ona bağlanır | Sunucu yok, maliyet yok | Sadece aynı Wi-Fi'da çalışır; mobil veriden bağlanılamaz | Elendi |
| 2. Telefonlar doğrudan bağlanır (WebRTC) | Sunucu yükü az | Mobil operatörler çoğu zaman engeller; yine aktarıcı sunucu gerekir; karmaşık | Elendi |
| **3. Sunucu, odalar orada** | Her ağdan çalışır; sunucu hakem olur (vuruş tartışması yok); sunucu ve oyun aynı kod | Bir bilgisayarın açık olması gerekir | **Seçildi** — ilk aşamada kullanıcının bilgisayarı, ileride istenirse bulut |

**iPhone'a ulaşma**

| Yaklaşım | Artı | Eksi | Sonuç |
|---|---|---|---|
| Gerçek iPhone uygulaması | UDP (en iyi gecikme), uygulama deneyimi | Mac + Apple geliştirici hesabı (~99$/yıl) gerekir | Elendi (ileride aynı koddan yapılabilir) |
| **Tarayıcı sürümü** | Mac ve ücret yok; herkes bir bağlantıyla oynar | Bağlantı WebSocket (TCP) — zayıf mobil veride kısa takılmalar daha belirgin; tarayıcıda biraz daha düşük performans | **Seçildi** |

## 5. Oyun

### 5.1 Maç kuralları [Önerim]
- 3'e 3; oda 2–6 oyuncuyla başlatılabilir, takımlar otomatik dengelenir (eksik oyuncuyla da oynanabilir).
- Kazanma: **3 bayrak** getiren takım kazanır; ya da **5 dakika** sonunda önde olan. Berabereyse 1 dakika uzatma, ilk sayıyı alan kazanır.
- Her takımın üssü haritanın bir ucunda. Rakibin bayrağını kendi üssüne getirince sayı.
- Sayı yapabilmek için kendi bayrağının üste olması gerekmez (kilitlenmeyi önler, tempoyu yüksek tutar).
- Bayrak taşıyan ölürse bayrak yere düşer. Rakip takım dokunursa taşımaya devam eder; sahibi takım dokunursa veya 20 saniye kimse almazsa üsse döner (düşen bayrağın çevresinde kapışma çıksın diye uzun; Teeworlds 30, TF2 60 sn). Düşen bayrağın üstünde ve skor yanındaki simgede geri sayım halkası görünür.
- Bayrak taşıyan: hareketi %10 yavaş, dash bekleme süresi 1,5 kat. (Kaçabilir ama kovalanabilir.)
- Yeniden doğma: 3 saniye, kendi üssünde, doğunca 1 saniye hasar almaz.
- Takım içinde aynı karakter iki kez seçilemez (3'e 3'te her takımda her karakterden bir tane olur — denge kolaylaşır). İki takım aynı karakterleri seçebilir.
- Takım arkadaşına hasar yok. Toprak duvarı yalnızca rakipleri ve rakip mermilerini engeller.
- Telefon ekranı yatay. Arayüz dili Türkçe.
- Sunucuyu çalıştıran bilgisayar da istemci olarak oyuna katılabilir (sunucu ayrı bir süreç olarak arka planda çalışır).

### 5.2 Hareket [Önerim, sayılar Geliştiriciye]
- Koşma, zıplama, **çift zıplama**. Platform katları arası tek zıplamadan yüksek: üst katlara çift zıplamayla çıkılır.
- **Dash:** basılı yöne (8 yön) kısa ve çok hızlı atılma. Havada da kullanılır. Atılma sırasında kısa bir an (~0,15 sn) hasar almaz — mermiden kaçmanın yolu bu.
- 1 dash hakkı; ~2,5 sn'de dolar (hak sayısı ayarlanabilir, birden çoksa sırayla dolar). Dash ~0,4 sn sürer; sırasında basılan zıplama dash bitince çıkar. Havada dash attıktan sonra yere değince hak yenilenir.
- **Coyote payı:** kenardan yürüyerek düşen ~0,1 sn (6 kare) boyunca hâlâ yer zıplaması yapabilir; sonra yalnızca hava zıplaması kalır. Tek yönlü platformdan bilerek inende pay yok.
- **Yerel deneme tuşları:** F6 kuklaları yürütür (gidip gelme, zıplama, ara sıra dash; yapay zekâ değil), M sesi kapatır/açar.
- **Ayar paneli (geliştirme, F5):** oyun sırasında sağ üstte sürüklenebilir panelden genel ve karakter sayıları canlı değiştirilir; değişiklikler kaydedilir, "Kopyala" ile koda işlenmek üzere alınır.
- Haritadan düşmek yok (yanlar ve alt kapalı) — kaos savaşta olsun, uçuruma düşmekte değil. [Geliştiriciye] Ölümcül alan sonradan eklenebilir.

### 5.3 Karakterler [Karar: arketipler — Önerim: yetenek ayrıntıları]
Hepsi özgün karakterler; tarzları esinlenme, ad ve görünüş özgün.

| | Zincirli Savaşçı | Toprak Büken | Kılıç Ustası |
|---|---|---|---|
| Mesafe | Orta / yakın | Uzak | Yakın |
| Can | Orta (100) | Düşük (85) | Orta (100) |
| Hız | Orta | Orta | En hızlı |
| Temel saldırı | 3'lü zincir kombosu: tepeden, alttan, dönen bitirici; orta menzil | Kaya fırlatma: düz giden mermi | Hızlı 3'lü kombo, yüksek hasar |
| Özel yetenek | **Kanca:** zinciri fırlatır; rakibe takılırsa onu kendine çeker, duvara/platforma takılırsa kendini oraya çeker | **Toprak duvarı:** önüne 4 sn duran, mermi ve oyuncuyu engelleyen bir duvar çıkarır | **Atılma vuruşu:** ileri doğru saplanan güçlü vuruş; içinden geçtiği her rakibe vurur ve kanatır (5 sn boyunca her saniye canın %3'ü, toplam %15); isabet ederse dash hakları dolar |
| Rolü | Kaçanı yakalar | Bölgeyi kontrol eder, bayrağı korur | Öldürücü ama yaklaşmak zorunda |

- Kılıç ustası Osmanlı esintili görünüme sahip olabilir.
- [Geliştiriciye] Hasar, bekleme süreleri, menziller: oynayarak dengelenecek; tüm sayılar tek bir ayar dosyasında toplanacak.
- **Ortak vuruş hissi (Hades esintili):** isabette vuran ve vurulan bir anlığına donar (dash donmayı kırar); kombo bitiricileri rakibi geri iter; ağır vuruşlar (bitirici, atılma) rakibin hazırlıktaki saldırısını keser — bekleme süresi geri verilmez.
- **Donma kademeleri:** hafif vuruş ~3 kare, ağır vuruş (bitirici, atılma) ~5 kare, öldüren yakın vuruşta saldıran ~9 kare (en çok 10). Vurulan donarken yerde yatay, havada dikey titrer; titreme giderek azalır.
- **Kılıç isabeti:** Kılıççının kombo yayı rakibin gövdesinin herhangi bir yerine değerse vurur (yalnızca merkezine değil); kısa menzilde zıplayan ya da farklı yükseklikteki rakip böylece ıskalanmaz. Zincirci savurması merkez kuralıyla kalır.
- **Kılıççı dash yenilemesi:** atılma isabetiyle dash dolması, bir dash bekleme süresi içinde en fazla bir kez olur (sonsuz atılma-dash zincirini önler).

### 5.4 Kontroller
**Telefon** [Önerim]
- Sol: sanal joystick — hareket ve nişan/dash yönü.
- Sağ: 4 buton — **Zıpla**, **Dash**, **Saldırı**, **Özel**.
- Saldırı ve özel yetenek joystick yönüne gider; joystick boştaysa karakterin baktığı yöne.
- Dash joystick yönüne; joystick boştaysa baktığı yöne yatay.

**Bilgisayar** [Önerim]
- A/D hareket, W/Boşluk zıplama, Shift dash, sol tık saldırı, sağ tık özel; nişan fare yönüne.

### 5.5 Harita [Önerim]
- v1'de **1 harita**, simetrik: solda mavi üs, sağda kırmızı üs, ortada çok katlı platformlar.
- Yaklaşık 3–4 ekran genişliğinde; kamera kendi karakterini takip eder.
- Hem yerden hem havadan farklı rotalar olsun (kovalama ve kaçma için).

### 5.6 Ekranlar [Önerim]
1. Ana ekran: isim gir, **Oda Aç** / **Odaya Katıl (kod)**.
2. Oda (lobi): oyuncular, takımlar, karakter seçimi, oda sahibinde **Başlat**.
3. Maç: skor, süre, can, dash ve özel yetenek doluluk göstergesi.
4. Maç sonu: kazanan takım, **Tekrar** (aynı odada yeni maç).

## 6. Ağ tasarımı

- [Karar] Sunucu yetkili (hakem). Oyun durumunun asıl sahibi sunucu.
- [Karar] Bağlantı türü **WebSocket** (Godot `WebSocketMultiplayerPeer`) — tarayıcı UDP kullanamadığı için tüm platformlarda aynı. Bağlantı katmanı ayrı tutulur; ileride yerel uygulamalar için ENet/UDP eklenebilir.
- [Önerim] İstemci her karede girdilerini gönderir; sunucu simülasyonu çalıştırır ve saniyede ~30 kez durum gönderir.
- [Önerim] **Kendi karakterin için tahmin:** telefon, sunucunun cevabını beklemeden kendi karakterini hemen hareket ettirir; sunucu farklı derse düzeltir. Dash hissinin anlık olması için şart.
- [Önerim] Diğer oyuncular kısa bir gecikmeyle yumuşatılarak (interpolasyon) gösterilir.
- [Önerim] Vuruşları sunucu karar verir.
- [Önerim] Oda kodu: 4 harf. Bir sunucu birden çok oda tutabilir; v1'de aynı anda 1–2 oda yeterli.
- [Geliştiriciye] Gecikme telafisi ayrıntıları, gönderim sıklığı, sıkıştırma.
- Hedef: 50–120 ms gecikmede oyun oynanabilir hissetmeli.
- Uygulanan (Aralık 2026, LAN öncelikli):
  - Sunucu saniyede 60 durum paketi gönderir. Her istemcinin paketine kendi dövüşçüsünün eksiksiz durumu eklenir (kombo adımı, tamponlar, coyote, dash ve kayma bilgileri); tahmin sunucuyla aynı yerden sürer. Tahmin adımı `World.predict_fighter`, sunucu adımının tek dövüşçüye düşen kısmıyla aynı sırada çalışır: hareket, saldırı, sürekli yetenekler.
  - Diğer oyuncular, mermiler ve bayraklar paket geçmişinden iki paket arasında yumuşatılarak çizilir (`NetInterp`). Geride kalma payı kendini ayarlar: paket aralığı ve son ~1,5 sn'deki varış titreşimi (en az 17, en çok 133 ms). Temiz LAN'da 1–3 tick.
  - Uzlaştırmada kalan küçük sapma ışınlanmayla değil, ~70 ms'de sönen bir görüntü kaymasıyla kapatılır. 160 px'ten büyük sapmalar (doğma, geçit) anında uygulanır.
  - Girdisi gecikmiş oyuncu için sunucu son tutulan yönü sürdürür; zıplama, dash ve saldırı gibi tek seferlik basışları tekrarlamaz. Kuyruk 1 sn boyunca hiç boşalmazsa en eski girdi atılır, basışları bir sonrakine aktarılır.
  - Ölçüm testi: `tests/test_net_smoothness.gd`. Gerçek NetSession'lar bellek içi gecikmeli hatta (`NetLoopback`) bağlanır. LAN Wi-Fi (0–33 ms) ve internet (83±33 ms) koşullarında rakibin donduğu kare ve yerel düzeltme ölçülür.
  - Bilinen bedel: paket 60 Hz'de istemci başına ~3,9 KB, yani ~230 KB/sn; 5 istemcide ev sahibinden ~9,4 Mbps. LAN için sorun değil; internet için kompakt paket biçimi sıradaki iş.

## 7. Geleceğe hazırlık

- **Haritalar parçalardan kurulur** (karo/blok tabanlı). Kaptanların haritayı düzenlediği mod geldiğinde haritalar veri olarak değiştirilebilir olmalı; harita düzeni koda gömülmemeli.
- **Mod mantığı ayrı:** bayrak kapma kuralları kendi parçasında olacak, böylece araç ilerletme ve bölge tutma sonradan eklenir.
- **Karakterler veriyle tanımlı:** yeni karakter eklemek mevcut olanları bozmadan yapılabilmeli.
- **Sunucu adresi ayarlanabilir:** ileride bulut sunucusuna geçiş tek bir ayar değişikliği olmalı.

## 8. Görsel ve ses [Önerim]
- v1: basit şekiller ve takım renkleri (mavi/kırmızı), her karakter farklı siluet. Vuruş, dash ve ölüm için basit efekt ve ekran sarsıntısı — kaos hissi için bunlar önemli.
- Sesler: birkaç basit efekt sesi. Müzik yok.
  - İlk ses seti `tools/gen_sfx.py` ile sentezlenir (`assets/sfx/`, her ses 3 çeşit, rastgele çeşit ve ±%3 perde). Vuruş sesi 3 kademeli (hafif, ağır, öldüren); kombonun her vuruşunda perde ×1,06 incelir; dash sesi ≤150 ms. Dövüş sesleri konumlu, bayrak olayları herkese tam ses. M tuşu sesi kapatır.
- Ekran sarsıntısı yalnızca yerel oyuncunun vurduğu ya da yediği vuruşlarda: biriken ve sönen "travma" değeri (0,1–0,2 sn) ve vuruş yönünde kısa bir itki. Başkalarının kavgası ekranı sarsmaz.
- Bayrak göstergeleri: skorun iki yanında bayrak durum simgeleri (üste / taşınıyor / düştü + geri sayım), ekran dışındaki bayraklara kenar okları (bayrak taşırken kendi üssüne de), "bayrak alındı / düştü / geri getirildi / sayı" yazıları, taşıyıcının etrafında taşıdığı bayrağın renginde nabız gibi atan parıltı.
- Maç sonu ekranı: kazanan, skor, oyuncu tablosu (öldürme, ölüm, hasar, sayı) ve herkese bir şaka ödülü ("Bayrak Hırsızı", "Kasap", "Yıkım Makinesi", "Bekçi", "Kamikaze", "Hiç Vuramadı", "Takım Oyuncusu"). İstatistikleri simülasyon tutar (ileride sunucu aynısını kullanır).
- **Katman ayrımı:** simülasyonda (sim/) yalnızca oyunun sonucunu etkileyenler var — donma, coyote payı, girdi tamponları, istatistikler. Sarsıntı, titreme, parlama, ses ve yazılar görüntü katmanında (game/); ağ koduna geçince sunucu bunları bilmek zorunda kalmaz.

## 9. Geliştiriciye bırakılanlar
- Tüm oyun sayılarının ilk değerleri ve dengelenmesi.
- Proje klasör yapısı, sahne/kod düzeni.
- Ağ kodunun ayrıntıları (tahmin/düzeltme yöntemi, interpolasyon tamponu).
- Tünel servisinin ve barındırmanın kurulumu — kullanıcının bağlantısında test edilerek.
- Test yaklaşımı (bilgisayarda birden çok pencereyle).

## 10. Açık sorular
- Yok. (iPhone sorusu cevaplandı: arkadaşlar arasında iPhone var → tarayıcı sürümü seçildi.)
