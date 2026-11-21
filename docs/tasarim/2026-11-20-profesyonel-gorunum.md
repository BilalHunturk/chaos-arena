# Profesyonel Görünüm ve Dövüş Hissi — Tasarım Belgesi (Plan 2)

Tarih: 2026-11-20 · Durum: kullanıcı yaklaşımı ve sırayı onayladı ("planlamayı yapalım, sonra koda başla"); ayrıntılar bu belgede.

> İşaretler: **[Karar]** kullanıcıyla kararlaştırılan · **[Önerim]** benim doldurduğum, itiraz edilebilir · **[Geliştiriciye]** uygulama sırasında ayarlanır.
> Üst belge: `docs/tasarim/2026-11-20-oyun-tasarimi.md` (oyunun ana tasarımı). Bu belge onun §5 ve §8'ini günceller.

---

## 1. Amaç ve neden

Oyun oynanabilir hâle geldi (Plan 1). Kullanıcı ilk maçı beğendi ve oyunu "profesyonelleştirmek" istiyor: karakterler gerçek bir tasarıma, vuruşlar gerçekçi animasyona, karakterler kendi şekillerine uygun vuruş alanlarına, harita da daha iyi bir tasarıma kavuşmalı.

**Başarı:** Kullanıcı oyunu açtığında karakterleri silüetinden tanıyor; kılıç savuruşu, zincir ve kaya atışı akıcı ve "gerçek" görünüyor; vurduğunu hissediyor ama oyun hiç durmuyor; bir maç 1–2 dakikada bitiyor.

## 2. Hedefler, hedef olmayanlar, kaçınılacaklar

**Hedefler**
- [Karar] Görsel tarz: **takım renkli silüetler** — karakterler düz tek renk (mavi takım koyu lacivert, kırmızı takım bordo), tek açık takım vurgusu (kuşak/atkı/göz); arka planlar sıcak ve açık.
- [Karar] Tempo: **hızlı oyun, maç 1–2 dakika**, saldırılar kısa; Kılıççı en hızlı.
- [Karar] İsabet anında: **kısa parlama + kıvılcım + kısa yavaşlama + mevcut ekran sarsıntısı**. Donma yok, sendeleme yok, savrulma yok, bayrak düşürtme yok.
- [Karar] Animasyon yolu: **parçalı iskelet (cut-out)** animasyon.
- [Karar] Sıra: dövüş hissi → karaktere göre vuruş alanları → karakter tasarımı ve animasyon → yeni harita.
- Karaktere özgü gövde boyutları (vuruş alanı).

**Hedef olmayanlar (bu planda yok)**
- Ana menü, oyun oluşturma/katılma, lobi, ağ (sonraki plan: Plan 3 — ağ).
- Ses ve müzik.
- Yeni karakter veya yeni oyun modu.
- Telefon kontrolleri ve dışa aktarma.

**Kaçınılacaklar**
- Oyunun akışını durduran her şey (donma, sendeleme, uzun animasyon kilidi). Saldıran da vurulan da her an hareket edebilmeli.
- Karakterlerin birbirine ya da zemine karışması — silüetler ekrandaki en koyu şeyler olmalı.
- Görüntünün kurallara sızması: animasyon yalnızca görüntüdür; vuruş kararı her zaman simülasyonun verisinden çıkar (sunucuda animasyon oynatılmayacak).
- Kopya karakterler (ad, görünüş).

## 3. Kısıtlar
- Plan 1'in tüm kısıtları geçerli (Godot 4.7, GDScript, `sim/` düğümsüz, sayılar `Tuning`/`CharacterDefs`'te, 60 Hz sabit adım, saniye cinsinden süreler).
- Simülasyon deterministik kalmalı (Plan 3'te sunucu aynı kodu çalıştıracak).
- Testler `bash tools/run_tests.sh` ile geçmeli; görüntü katmanı headless duman testinden (`--quit-after`) hatasız geçmeli.

## 4. Yaklaşımlar

**Karakter çizimi ve animasyonu**

| Yaklaşım | Artı | Eksi | Sonuç |
|---|---|---|---|
| **A. Parçalı iskelet (cut-out)** | Tümü bizim üretebileceğimiz; her FPS'te pürüzsüz; süre değişince yeniden çizim yok; silüette eklem görünmez | Akrobatik hareket kısıtlı | **Seçildi** |
| B. Kare kare sprite | En etkileyici | Karakter başına yüzlerce çizim, çizer gerekir; hız değişince yeniden çizim | Elendi |
| C. Kodla şekil (mevcut) | En hızlı | Profesyonel görünmez | Elendi |

**A'nın uygulanışı** [Önerim]: Parçalar **düz çokgenler** (Godot `Polygon2D`) olarak veriyle tanımlanır — silüet tarzı zaten düz dolgu olduğu için resim dosyası gerekmez, keskin ve her çözünürlükte net. Animasyonlar **poz anahtar kareleri** (kemik açıları + zaman) olarak veriyle tanımlanır ve küçük bir oynatıcı ile ara karelenir. Godot'nun AnimationPlayer'ı yerine bu seçildi çünkü: veri metin olarak okunur/düzenlenir, birim testi yazılabilir ve saldırı süreleri simülasyondaki saldırı evrelerinden doğrudan türetilebilir (süre değişince animasyon kendiliğinden uyar).

## 5. Dövüş hissi

### 5.1 Saldırı evreleri [Karar: hızlı · Önerim: yapı ve sayılar]
Her saldırı üç evreden geçer: **hazırlık → vuruş anı → toparlanma**. Yalnızca vuruş anında isabet olur. Süreler `CharacterDefs`'te, saniye cinsinden:

| Saldırı | Hazırlık | Vuruş anı | Toparlanma |
|---|---|---|---|
| Kılıççı kombo (her vuruş) | 0.05 | 0.06 | 0.08 |
| Kılıççı atılma | 0.06 | atılma süresi (0.15) | 0.10 |
| Zincirci savurma | 0.08 | 0.08 | 0.14 |
| Zincirci kanca (fırlatma) | 0.08 | mermi | 0.12 |
| Toprakçı kaya | 0.10 | mermi | 0.12 |
| Toprakçı duvar | 0.12 | anında | 0.14 |

- Kurallar [Önerim]:
  - Saldırı sırasında **hareket kilitli** (koşu girdisi yok sayılır, yönü değişmez; zıplama tampona alınır, saldırı bitince çıkar) — kullanıcı kararı 2026-11-21. Öne kayma (kök hareketi) yalnızca Kılıççı komboda; diğerlerinde 0.
  - **Dash, hazırlık ve toparlanmayı iptal eder** (akış hiç kesilmez); vuruş anını iptal etmez.
  - Vuruş anı boyunca her rakip **en fazla bir kez** vurulur; vuruş alanı dövüşçünün **o anki** konumundan ve saldırının başladığı andaki nişan yönünden hesaplanır.
  - Mermiler (kaya, kanca) hazırlık sonunda doğar; duvar hazırlık sonunda çıkar.
  - Bekleme süreleri (`*_cd`) saldırı başladığında başlar (mevcut davranış).
  - Saldıran ölürse saldırı iptal.
  - Bir saldırı sürerken yeni saldırı başlatılamaz (kombo: sonraki vuruş toparlanmada basılırsa sıraya alınır ve toparlanma bitince başlar). [Geliştiriciye: girdi tamponu 0.15 sn]

### 5.2 İsabet geri bildirimi [Karar]
- **Savrulma kaldırılır** (`KNOCKBACK` kullanılmaz; kanca çekişi ayrı ve kalır).
- **Yavaşlama:** vurulan `HIT_SLOW_TIME = 0.2` sn boyunca koşu hızının `HIT_SLOW_MULT = 0.7` katıyla hareket eder. Dash ve zıplama etkilenmez. Üst üste vuruşta süre yenilenir, katlanmaz.
- **Parlama:** vurulan silüet ~0.08 sn açık renge parlar (mevcut, yeni silüete uyarlanır).
- **Kıvılcım:** isabet noktasında saldırı türüne göre parçacık: kılıç → açık sarı kıvılcım çizgileri; zincir → beyaz metal kıvılcım; kaya → toz ve taş parçası. Kısa (≤0.25 sn), oyunu kapatmayacak kadar küçük.
- **Ekran sarsıntısı:** mevcut değerler.
- `hit` olayı isabet noktasını (`pos`) ve saldırı türünü (`kind`) taşır.

### 5.3 Maç temposu [Karar: 1–2 dk · Önerim: sayılar]
- `MATCH_TIME = 120`, `OVERTIME_TIME = 30`, `CAPTURES_TO_WIN = 3`, `RESPAWN_TIME = 2.0`.
- Harita küçülür (bkz. §8).

## 6. Karaktere göre vuruş alanları [Önerim]
- `Tuning.FIGHTER_SIZE` yerine her karakterin `body_size`'ı (`CharacterDefs`): Kılıççı **22×44** (dar; uzun başlık vuruş alanına girmez), Zincirci **20×48** (en uzun, en ince), Toprakçı **36×40** (en kısa, en geniş). Çarpışma, isabet ve bayrak teması bu kutuyla.
- Saldırı vuruş alanları veriyle: yay (merkez, menzil, açı) — zincir ve kılıç; mermi yarıçapı — kaya ve kanca; atılma kutusu. Animasyonlar bu verilere göre çizilir (kılıç izi, zincirin uzandığı mesafe vuruş alanıyla aynı).
- Geliştirici aracı [Önerim]: **F4** ile vuruş alanlarını ekranda göster/gizle (gövde kutusu ve aktif saldırı alanı) — dengeleme ve tasarım için.

## 7. Karakter tasarımı ve animasyon

### 7.1 Tarz kuralları [Karar + Önerim]
- Renkler: mavi takım gövde `#2f4f8f`, vurgu `#7fb2ff`; kırmızı takım gövde `#8f2f3a`, vurgu `#ff9aa6`.
- Silüetler ekrandaki **en koyu** öğelerdir; zemin ve platformlar orta ton, arka plan açık.
- Yüz detayı yok; karakterler **şekilleriyle** tanınır. Silah gövdeden ayrı okunmalı.
- Hareket efektleri (kılıç izi, zincir yayı, dash izi, kıvılcım) **açık renk**.

### 7.2 Karakterler
(Araştırma notu: `docs/arastirma/2026-11-20-karakter-arastirmasi.md`.)

Üç karakter üç farklı temel şekil: **öne eğik üçgen**, **geniş trapez**, **dikey ince çizgi**. Tek renk 64 px yükseklikte bile birbirinden ayırt edilmeli (silüet testi). [Önerim — araştırmaya dayalı]

**Kılıççı** — Fatih dönemi esintili özgün bir savaşçı (padişahın kendisi değil).
- Silüet: dar, öne eğik (koşuda ~20°) üçgen gövde; tepeye doğru daralan uzun börk, arkasında kısa kanat; diz boyu kaftan, eteği keskin çapraz kesikli ve geriye uçuşan; kalkansız.
- Silah: belirgin kavisli, ucu hafif genişleyen tek elli kılıç (yatağan ile pala arası özgün şekil). Boşta olan el geriye açık, denge tutar.
- Vurgu (açık takım rengi): belden geriye akan uzun **şal ucu**.
- Oran: baş:gövde ≈ 1:5, omuz ≈ 1,5 baş; başlıkla birlikte orta-uzun.

**Toprakçı** — Anadolu/Kapadokya esintili, ağır ve toprağa basan.
- Silüet: alçak ve geniş, yere doğru genişleyen kepenek (keçe pelerin) trapezi; ayaklar açık, sağlam duruş; başında peribacası şapkası gibi yassı, geniş taş başlık.
- Eller: aşırı büyük, taş gibi yuvarlak yumruklar. Fırlattığı kaya ve ördüğü duvar Göbeklitepe esinli **T biçimli blok** formunda.
- Vurgu: göğüs ortasında küçük açık renkli **taş göz** (toprak büyüsünün çekirdeği).
- Oran: baş:gövde ≈ 1:3,5, omuz ≈ 2,5 baş; en kısa, en geniş.

**Zincirci** — akıncı/göçebe esintili, uzun ve ince.
- Silüet: dikey, dar omuzlu, uzun bacaklı; üst gövde hafif geriye yaslı; dar sarık; omzu saran zincir halkası, belden sarkan halkalı zincir kuyruğu.
- Silah: ucunda yuvarlak topuz olan zincir; kanca fırlatılırken ucu **J biçimli çengel** olarak okunur. Zincir hareket hâlinde açık renkli yay çizer.
- Vurgu: zincirin kendisi ve ucundaki topuz/halka.
- Oran: baş:gövde ≈ 1:5,5; en uzun karakter.

Bu tanımlar kopya değil; dönem kıyafet ve silah türlerinden (börk, kaftan, kepenek, zincirli topuz) ve Karagöz gölge oyununun yan profil, az parça ilkesinden esinlenen özgün tasarımlardır.

### 7.3 Animasyon listesi [Önerim]
Her karakter için: bekleme, koşu, zıplama, düşme, dash, her saldırının hazırlık/vuruş/toparlanma pozları, ölüm (kısa dağılma). Parlama ve kıvılcım animasyon değil efekttir. Animasyon seçimi görüntü katmanında, dövüşçünün simülasyon durumundan (hareket, saldırı evresi ve ilerlemesi) yapılır.

## 8. Harita [Önerim]
- Yeni harita `arena_02` ("Surlar"): **~100×28 karo** (yaklaşık 2,5 ekran genişliği), sol–sağ simetrik, mavi üs solda.
- Üç rota: **alt** (zemin, siperler), **orta** (platform zinciri), **üst** (yüksek ve hızlı, ama açıkta).
- Yeni karo türleri:
  - `-` **tek yönlü platform**: alttan geçilir, üstüne basılır; **aşağı + zıpla** ile içinden aşağı inilir.
  - `^` **zıplama pedi**: üstüne basan yukarı fırlatılır (`PAD_VELOCITY`).
- Üsler biraz korunaklı (arkası duvar, önünde alçak siper) ama tek girişli değil.
- Görünüm: arka planda katmanlı, açık sıcak tonlarda şehir/sur silüeti (paralaks); zemin karoları orta ton kumtaşı, üst kenarı daha açık.
- `arena_01` kalır (test haritası olarak), oyun `arena_02` ile açılır.

## 9. Geliştirici notları
- Geçici FPS sayacı kaldırılır (Plan 1'den ertelenen).
- Mevcut kuklalar kalır; F1/F2/F3 karakter değiştirme kalır.

## 10. Geliştiriciye bırakılanlar
- Tüm süre/hasar/menzil değerlerinin ince ayarı (oynayarak).
- Poz anahtar karelerinin tam açıları, çokgen noktaları.
- Kıvılcım parçacık sayısı/boyutu, paralaks katman sayısı.
- Harita karo yerleşimi (§8 kurallarına uyarak).

## 11. Geliştirici kontrolünden çıkan kararlar [Önerim]
- Kombo penceresi (`combo_window`) bir vuruşun **toparlanması bittikten sonra** sayılmaya başlar.
- Yavaşlama yalnızca koşu hedef hızını (yerde ve havada) etkiler; dash, zıplama, kanca çekişi ve atılma etkilenmez.
- Saldırı evresi ve ilerlemesi `Fighter` üzerinde alan olarak tutulur (görüntü ve Plan 3'te ağ okur).
- Tek yönlü platform: aşağı doğru dash ile üstüne inilir (içinden geçilmez); yalnızca **aşağı + zıpla** ile içinden inilir. Zıplama pedi `PAD_VELOCITY = 1100` px/sn yukarı, çift zıplama hakkını yeniler.
- Ölüm animasyonu yalnızca görüntüdür: silüet parçaları kısa süre dağılıp söner (~0.5 sn).
- Kullanıcı uyurken çalışıldığı için açık soru biriktirilmedi; bu belgedeki tüm [Önerim] maddeleri sabah gözden geçirilmek üzere işaretli.
