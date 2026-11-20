# Karakter Araştırması: Siluet Okunabilirliği, Dönem Referansları, Saldırı Zamanlaması, Animasyon Listesi

Tarih: 2026-11-20. Kapsam: Kılıççı, Toprakçı, Zincirci (cut-out iskelet rig, takım renkli düz siluet).

Not: Web aramaları genel bilgiyi doğruladı ama bazı alanlarda (platform-fighter ms değerleri, Fatih dönemi kaftan kesimi) doğrudan kaynak vermedi. Bu bölümler "genel pratik / tahmin" olarak işaretlendi; tasarım hedefi olarak kullanılmalı, prototip testiyle ayarlanmalı.

---

## A. Siluet okunabilirliği

### A1. Karagöz'den çıkan dersler (aranan kaynaklarla doğrulandı)
- Karagöz figürleri düz, 2 boyutlu siluetlerdir; izlenen şey figürün kendisi değil perdeye düşen izdir.
- Klasik Karagöz görünümü: yüz tam profil, gövde yaklaşık 45 derece. Yani "yan görünüm ama gövde biraz açık" okunurluk için işe yarıyor. Rig'de gövdeyi tam profil değil, hafif açılı/geniş omuzlu çizmek aynı etkiyi verir.
- Figürler boyunda, belde, bacaklarda, bazılarında kollarda eklemlidir. Bu zaten cut-out rig mantığıdır: az sayıda büyük parça, eklemler belirgin.
- Her karakterin eklem farkları kendine özgü pozlar üretir; yani karakter kimliği sadece çizimden değil hareket repertuvarından da gelir.
- Figürler bilinçli basitleştirilmiştir (stilizasyon = sadeleştirme). Karagöz'de Hacivat ile Karagöz'ün ayrımı boy, sakal, başlık ve duruşla yapılır, iç detayla değil. Bizim için doğrudan model.

### A2. Somut pratik kurallar (genel oyun/animasyon pratiği)
1. **Silüet testi:** Her karakteri tek renkle doldur, 64 px yüksekliğe küçült. Üç karakter tek bakışta ayırt edilmeli. Başarısızsa iç detay ekleme, dış formu değiştir.
2. **Şekil dili:** Kılıççı = keskin, açısal, öne eğik (üçgen/ok). Toprakçı = geniş, yuvarlak, alçak ağırlık merkezi (kare/daire, ağır). Zincirci = dikey, ince gövde + dalgalı/eğri hat (zincir ve fular kıvrımları). Üç karakter üç farklı temel şekil: üçgen / kare-daire / uzun dikdörtgen+eğri.
3. **Boyut hiyerarşisi:** Büyük formlar kimlik taşır (baş, omuz, silah), ince formlar hareket taşır (kolçak, kuyruk, zincir).
4. **Silahı gövdeden ayır:** Silah gövdenin üstüne binmesin; silahı vücut siluetinin dışına taşır, el ile gövde arasında boşluk (negatif alan) bırak. Silah uzun ekseni vücut ekseninden farklı açıda dursun. Silahın takım rengi yerine açık tonda (aksan) olması, koyu gövdeye karşı kontrast sağlar.
5. **Negatif alan:** Kolun gövdeden ayrıldığı üçgen boşluklar okunurluk verir. Kolları gövdeye yapıştırma; saldırı ve koşu pozlarında kollar gövdeden ayrı okunmalı.
6. **Abartılı pozlar:** Anticipation pozunda vücut hareket yönünün tersine ~15-25 derece fazla eğilir; aktif karede uzuvlar tam uzanır (çizgi uzunluğu maksimum). Poz silueti tek karede bile "ne yapıyor" demeli.
7. **Anticipation:** Kısa ama net. Hızlı saldırıda 2-4 kare (60 fps) bile yeter, ama poz farklı olmalı (silah geriye, gövde sıkışık).
8. **Smear/yay efektleri:** Açık renkli (takım tonunun açık hali veya krem-beyaz) yarım ay yayı, aktif karelerde 1-3 kare görünür, sonra solar. Koyu karakter + açık yay = kontrast. Yayın şekli saldırı tipini anlatır: ince uzun yay = kılıç, kalın/küt = zincir, çarpışma dairesi = taş.
9. **İç detay minimum:** Tek aksan (sash/göz) dışında iç çizgi yok. Detay yerine dış kontur çıkıntıları (püskül, saç, etek ucu) kullan.
10. **Takım ayrımı:** Gövde rengi takım, aksan açık ton. Aksan karakter başına tek yerde ve tek şekilde olmalı ki siluette de "işaret" gibi okunsun.
11. **Zemin kontrastı:** Sıcak açık arka planda koyu lacivert/bordo zaten güçlü kontrast. Arka plan objelerini açık/düşük doygunlukta tut; karakter rengine yakın koyu arka plan nesnesi kullanma.
12. **Hareket okunurluğu:** Her animasyonun en az 2 ayırt edici poz anahtarı olsun (örn. koşuda temas pozu + havada poz). Fazla ara kare gerekmez, cut-out'ta kuvvetli anahtar pozlar yeter.

---

## B. Karakter referansları ve öneriler

### B1. Kılıççı (Fatih dönemi, 15. yy, özgün savaşçı)

**Dönem referansları (kısmen aramayla, kısmen genel bilgi):**
- Başlık: Yeniçeri **börk** (uzun keçe külah; arkaya boyuna katlanan bir kanat, önde silindirik metal "kaşıklık/yuva" kısmı). Kaynaklara göre 15. yy sonunda daha alçak, 16. yy'da yükseliyor; Gentile Bellini'nin ~1480 tarihli Yeniçeri çizimi ve 1499 Zonchio gravürü başvuru. Üst rütbe/Solak için **üsküf** (uzun sivri külah). Alternatif: **sarık sarılı miğfer** (turban helmet): sivri miğfer gövdesi üzerine sarık, tepede çıkıntı (Met Museum "turban helmet" koleksiyonu).
- Kaftan: önden açık, diz-baldır boyu, uzun kollu (bazen sırt arkasında sallanan kol), belde kuşak/**şal**. Savaşta etek kenarı yukarı sıvanır (hareket için). Kesim detayı için kesin kaynak bulunamadı; "kaftan" siluetini bel kuşağı + uzun etek + etek ucu dalgası olarak kuracağız.
- Kılıç: **kılıç (kilij)** tek elle, hafif yay şeklinde kavisli, uca doğru genişleyen ("yelman" ucu) olabilir; **pala** daha kısa-kalın, belirgin tek yüzlü kavis; **yatagan** Yeniçeri'ye özgü, ileri kavisli. Biz silüet için kavisi abartılı, ucu hafif genişleyen bir kılıç seçiyoruz (yatağanla pala arası, özgün şekil).
- Kalkan: Bu oyunda kılıççı hızlı olduğu için **kalkansız** öneriyoruz (silüet temiz, silah ayrı okunur). İsteğe bağlı: sırtta küçük yuvarlak **kalkan (ters çevrilmiş)** sadece siluet çeşitliliği için.

**Silüet (özgün tasarım):**
Dar ve öne eğik, üçgen bir gövde: geniş sivri başlık, ince bel, rüzgâr alan uzun kaftan eteği geriye uçar. Tek elde kavisli kılıç öne uzanır; diğer el geriye açık denge tutar. Hızlı koşuda gövde yaklaşık 20-25 derece öne yatık.

**Oran:** Baş:gövde ≈ 1:5 (başlık dahil ≈ 1:4.2). Gövde genişliği dar (omuz ≈ baş genişliğinin 1.5 katı), yükseklik üç karakter arasında orta. Başlıkla toplam siluet yüksekliği ortalama karakterden %10 fazla.

**Açık aksan:** Belde uzun, geriye akan açık renkli **kuşak/şal ucu** (takım tonunun açık hali). Hareket yönünü gösterir.

**3 ayırt edici şekil özelliği:**
1. Tek, tepeye doğru daralan uzun börk/üsküf + arkada kısa kanat (tepe-ağır, "ok başı" baş).
2. Belden geriye akan uzun şal ucu ve eteğin keskin çapraz kesik ucu (öne eğik üçgen gövde).
3. Belirgin kavisli, uca doğru hafif genişleyen kılıç; saldırıda silahın kavisi tek başına okunur.

### B2. Toprakçı (özgün Anadolu/Kapadokya toprak teması)

**Referanslar (genel bilgi):**
- **Peribacaları (Kapadokya):** üstte şapka gibi sert taş başlık, altta konik gövde; "kapaklı sütun" formu. Tüf ve bazalt şapka kontrastı.
- Anadolu taş motifleri: höyük/tümülüs yuvarlaklığı, taş kapı lentosu, Selçuklu taş kabartma geometrisi (yıldız, geçme), Göbeklitepe T-pilleri (T biçimli blok). Bu T biçimi özgün ve çok güçlü bir siluet ögesi.
- Giyim: kalın **aba/kepenek** (keçe pelerin, Anadolu çoban ve köylü giysisi, geniş omuzlu, yere kadar), geniş **şalvar**, bel kuşağı, **yün/keçe külah** veya başında taş-kaya benzeri başlık. Ağır, topraklanmış görünüm.

**Silüet:**
Alçak ve geniş, yamuk/trapez gövde: kepenek omuzdan yere doğru genişler (dağ gibi). Başın üzerinde peribacası şapkası gibi yassı taş başlık. Büyük, kaba, yuvarlak yumruk/eldiven formu; taş tutan el belirgin büyük. Yerde sağlam duruş, ayaklar geniş açık.

**Oran:** Baş:gövde ≈ 1:3.5 (en iri karakter). Gövde genişliği üç karakter arasında en geniş (omuz ≈ baş genişliğinin 2.5 katı), toplam yükseklik kısa-orta (başlık hariç diğerlerinden %10 kısa), ama genişlik daha fazla.

**Açık aksan:** Göğüste veya başlık altında **tek açık renkli taş/kristal gözü** (alın veya göğüs ortasında küçük açık oval), toprak büyüsü "çekirdeği". Siluette çentik olarak da okunur.

**3 ayırt edici şekil özelliği:**
1. Trapez/çan gövde (kepenek) ve yere basan geniş taban.
2. Peribacası kapağı gibi yassı, geniş, tepesi hafif eğik taş başlık (başın boyunu ve genişliğini artırır).
3. Aşırı büyük, yuvarlak, taş gibi yumruklar/eller; fırlatılan kaya ve ördüğü duvar T-pilli blok formunda (Göbeklitepe esinli) olsun.

### B3. Zincirci (özgün, tarihî zincir/gürz esinli)

**Referanslar (genel bilgi, sınırlı doğrulama):**
- Tarihî zincir tipi silahlar: **zincirli gürz/flail (Doğu'da "zincirli topuz")**, **kusarigama benzeri ağırlıklı zincir** (Japon, birebir kopyalanmamalı), **kement/zincir halat** (Orta Asya göçebe kültürü: urgan, kement). Osmanlı'da zincir daha çok ağır gürz/topuz sapı ve kuşak zinciri olarak görülür; bu yüzden tasarım özgün tutulmalı.
- Hareket halinde zincir tasviri: zincir yay çizen **S/ark eğrisi**, halkalar küçük açık daireler/noktalar, ucundaki ağırlık (topuz) en belirgin form. Zincir ince çizgi olduğundan koyu gövdeye karşı **açık renkte** çizilmeli.
- Giyim: Göçebe/akıncı esinli: uzun **kuşak**, dar pantolon/çizme, omuzda zincir halkası/sargı, **sarık** veya dar başlık. Boyunda kısa pelerin değil, **zincir kemer**.

**Silüet:**
Uzun, dikey, ince ama dengeli: dar omuz, uzun bacak, bel hizasında asılı halkalı zincir sarkıtı. Aktif poz: bir kolu önde, zincir geniş yay çizer; diğer kolu geriye ağırlık için. Üst gövde hafif geriye yaslı (zinciri sallamak için denge).

**Oran:** Baş:gövde ≈ 1:5.5 (en uzun/ince karakter). Gövde dar, yükseklik üç karakter arasında en fazla (Kılıççı'dan %5 uzun); zincir uzatıldığında yatayda en geniş menzil.

**Açık aksan:** Zincirin kendisi ve ucundaki **açık renkli halka/topuz** (zincir takım tonunun açık hali). Böylece siluette zincirin yolu tek başına okunur.

**3 ayırt edici şekil özelliği:**
1. Dikey ince gövde + uzun bacaklar; Kılıççı'nın öne eğik üçgeninden ve Toprakçı'nın geniş trapezinden tam zıt.
2. Boynu ve omzu saran zincir halkası, belde sarkan halkalı zincir kuyruğu (S eğri siluet).
3. Ucunda büyük yuvarlak/dikenli topuz veya kanca olan zincir; kanca ayrı, ters çengel (J şekli) olarak okunur.

---

## C. Saldırı zamanlaması ve geri bildirim

Not: Aşağıdaki ms değerleri fighting game (SF V normal saldırı startup ≈ 4-8 kare @ 60 fps, aranan kaynakla doğrulandı) ve genel platform-fighter pratiğinden türetilmiş **hedef aralıklar**dır; platform fighter'lar için doğrudan kaynak bulunamadı. 1 kare @ 60 fps = ~16.7 ms. 1-2 dakikalık kaotik maçta, mobil dokunmatik gecikmesi nedeniyle fighting game değerlerinden **biraz daha uzun** startup önerilir (okunabilirlik için).

| Hareket | Startup (ms) | Aktif (ms) | Recovery (ms) | Not |
|---|---|---|---|---|
| Hafif melee (kılıç, 3'lü kombo vuruşları) | 50-100 (kılıç: 50-70) | 60-100 | 80-150 | Kılıççı en hızlı; kombo vuruşları arası iptal penceresi 100-150 ms |
| Ağır / atılma (lunge) | 120-200 | 100-150 (hareket süresince) | 250-400 | Atılma mesafesi 1.5-2.5 karakter boyu; kaçırırsan cezalı recovery |
| Projektil fırlatma (kaya) | 150-250 | tek kare (çıkış) + uçuş | 150-250 | Daha yavaş startup, uzak menzil bedeli; bırakma anı net poz |
| Kanca / çekme (zincir) | 150-250 | 150-300 (fırlatma + geri çekme) | 250-400 | Ucu uzayan hitbox; tutunursa çekme 200-350 ms; ıskalarsa uzun recovery |
| Toprak duvarı | 200-300 | duvar kalıcı (örn. 3-4 s) | 200-300 | Duvar yerden yükselme anı 100-150 ms'de "tehlike" olarak okunmalı |
| Zincir savurma yayı | 120-180 | 150-250 | 150-250 | Orta menzil, yayın geniş vurma alanı |

Genel kurallar:
- Karakter hız sırası: Kılıççı < Zincirci < Toprakçı (startup uzunluğu, kısadan uzuna).
- Her saldırıda startup'ta "tell" (poz değişimi) en az 50 ms görünsün; yoksa kaotik oyunda haksız hissedilir.
- Recovery'yi hareketle iptal edebilir yapmak (dash cancel) akışı bozmaz, ama sadece isabetli vuruşta ver.

### Vuruş geri bildirimi (akışı kesmeyen)
- **Hit flash (hasar alan):** karakter 1-3 kare (50-100 ms) beyaza/açık tona döner; gövde renk değişimi + silüet korunur. Tüm gövde tek renk beyaz parlama, bu siluet oyununda en net geri bildirim.
- **Kıvılcım parçacıkları:** 4-8 küçük açık renkli çizgi/nokta, 120-250 ms ömürlü, vuruş noktasından saldırı yönünde saçılır; ağır vuruşta 10-14.
- **Hit-stop yerine kısa yavaşlama (slow-down):** 40-80 ms boyunca zaman ölçeği 0.3-0.5 (hafif), ağır vuruş/öldürmede 80-120 ms, 0.2-0.4. Tam dondurma (hit-stop) yerine yavaşlama; oyun akışını durdurmaz, mobilde input gecikmesi hissi yaratmaz.
- **Ekran sarsıntısı:** hafif vuruş 1-2 px (veya 0.5-1 birim) 60-100 ms; ağır vuruş 3-5 px 100-150 ms; öldürme/bayrak kapma 5-8 px 150-250 ms. Azalan (decay) genlik, yatay ağırlıklı. Mobilde ve erişilebilirlik için ayarlardan kapatılabilir.
- **Knockback:** kısa geri itme (80-150 ms), kontrol kaybı süresi çok kısa (hitstun 100-200 ms), ya da hiç yok; chaotic CTF'de akışı korur.
- **Ses/titreşim:** hafif vuruşta 10-20 ms titreşim (mobil), ağırda 30-50 ms.

---

## D. Cut-out rig animasyon listesi

**Parça seti (hepsi için):** baş (+başlık), gövde, üst kol x2, alt kol/el x2, üst bacak x2, alt bacak/ayak x2, silah (ayrı), aksan (şal/zincir/göz ayrı parça), etek/kaftan (ikincil hareket, 1-2 parça).

### Ortak animasyonlar (hepsi)
| Animasyon | Not |
|---|---|
| idle | 4-8 kare döngü, nefes (gövde 1-2 px), aksan hafif sallanır |
| run | 6-8 kare döngü; öne eğik, kol sallanır; 2 anahtar poz (temas/havada) |
| jump (başlangıç) | 2-3 kare; çömelme (anticipation) + yükselme |
| fall | tek/iki poz; uzuvlar yukarı, etek/aksan yukarı savrulur |
| land | 2-3 kare squash, toz efekti |
| dash | 3-4 kare; gövde çok öne yatık, silah geride, açık renk hız çizgisi |
| hit flash / hurt | 2-3 kare; geri savrulma pozu + beyaz flash (shader) |
| death | 8-12 kare; geriye uçma + parçalara ayrılma (cut-out avantajı: parçalar dağılır) veya yere yıkılma, tek seferlik |
| respawn | 6-10 kare; yukarıdan düşme veya parlama, takım renginde |

### Kılıççı
| Animasyon | Anticipation | Aktif | Recovery |
|---|---|---|---|
| Kombo 1 (yatay kesik) | kılıç omuz üstü geriye, gövde sıkışık (2-3 kare) | yatay yay, kollar tam uzanmış, açık smear | kılıç öne, ayak yerleşir (3-4 kare) |
| Kombo 2 (ters kesik) | kılıç karşı tarafa, gövde dönük | ters yatay yay | hafif geri çekilme |
| Kombo 3 (dikey/çapraz bitiş) | kılıç yukarı, çömelme | aşağı çapraz güçlü yay, öne adım | uzun recovery, tek diz yere yakın |
| Atılma (lunge) | gövde çok geriye, kılıç arkada (4-6 kare) | düz ileri hamle, kılıç ucu önde, uzun smear | kaydırma ile durma, kılıç aşağıda |
| ek: blok yok | | | |

### Toprakçı
| Animasyon | Anticipation | Aktif | Recovery |
|---|---|---|---|
| Taş fırlat | el yere, taşı kaldırır, gövde geriye (4-6 kare) | tam uzanmış kol, taş elden çıkar | kol aşağı sarkar, toz |
| Toprak duvarı | iki el yere, çömelme | eller yukarı, yerden blok yükselir (efekt sprite) | ayağa kalkma |
| ek: koşu ağır | kepenek sallanır, adımlar ağır | | |

### Zincirci
| Animasyon | Anticipation | Aktif | Recovery |
|---|---|---|---|
| Zincir savurma | zinciri baş üstü/yan döndürür, gövde yaslanır (3-4 kare) | geniş yay, zincir S eğri (sprite zincir parçaları + açık smear) | zincir geri sarılır |
| Kanca fırlat | kol geriye, kanca elde | kol öne tam uzanmış, zincir düz çizgi (uzayan sprite) | iskalarsa zinciri çeker (uzun); tutunursa çekme pozu |
| Kanca çekme (kendini) | zincir gergin, gövde geriye | gövde zincir yönüne uçar, bacaklar arkada | duvara ayakla iniş (kısa) |
| Kanca çekme (düşman) | zincir gergin, sırtüstü geriye | geri çekme | zinciri toplar |

### Uygulama notları
- Hit flash ve ölüm parçalanması shader/part-based; her rig parçası ayrı sprite olduğu için ölüm animasyonunda parçaları fiziksel (RigidBody2D) uçurmak ucuz ve etkileyici.
- Smear/yay efektleri rig'den ayrı sprite/particle katmanı olsun; animasyonda event track ile aktif karelerde tetiklensin.
- Hitbox'ları animasyon aktif karelerine bağla (AnimationPlayer method track); süreler Bölüm C tablosundan, tek yerden (veri dosyası) ayarlanabilir olsun.

---

## Önerilerin Özeti
1. Üç karakter üç temel şekil: Kılıççı üçgen/öne eğik, Toprakçı trapez/geniş, Zincirci dikey/ince.
2. Silah ve aksan gövdeden ayrı, açık tonda; tek aksan/karakter (şal ucu, taş göz, zincir+topuz).
3. Startup: Kılıççı 50-70 ms hafif, ağır/atılma 120-200 ms; kaya 150-250 ms; kanca 150-250 ms; her saldırıda en az 50 ms "tell".
4. Hit-stop yerine 40-80 ms yavaşlama + 1-3 kare beyaz flash + 4-8 kıvılcım + 1-5 px sarsıntı.
5. Karagöz mirası: yan profil + hafif açılı gövde, az parça, belirgin eklemler.

---

## Kaynaklar
(Aramada gerçekten görülenler; içerik doğrulaması başlık/özet düzeyindedir, tam metin okunmamıştır.)
- https://dergipark.org.tr/en/download/article-file/711995 : Karagöz figürlerinin yapısı, profil/45 derece gövde, eklemler hakkında akademik makale.
- https://wepa.unima.org/en/?p=7100 : UNIMA, Karagöz gölge tiyatrosu tanıtımı.
- https://www.critical-stages.org/27/?p=80 : Cengiz Özek röportajı, Karagöz figür yapımı ve profil/gövde açısı.
- https://en.unesco.org/silkroad/silk-road-themes/intangible-cultural-heritage/karagoz : UNESCO, Karagöz mirası.
- https://warfarehistorynetwork.com/?p=59729 : Yeniçeri börk'ü ve kilij/pala/yatagan genel tanımı.
- https://dergipark.org.tr/tr/download/article-file/4478646 : Yeniçeri giyimi ve börk (Türkçe akademik makale).
- https://camisado1500s.blogspot.com/2020/05 : ak börk / üsküf ayrımı; Bellini ~1480 ve Zonchio 1499 referansları (blog, düşük güvenilirlik).
- https://www.metmuseum.org/toah/works-of-art/1995.68 : Met Museum, Osmanlı silah/zırh koleksiyon örneği (turban helmet türü referans).
- https://primagames.com/eguides/street-fighter-v-eguide/primer/reading-frame-data : startup/aktif/recovery tanımı ve SF V normal saldırı startup 4-8 kare.
- https://gamerjournalist.com/how-to-read-frame-data-in-fighting-games/ : kare verisi temelleri, 60 fps = 16.7 ms.
- https://rocketbrush.com/blog/shape-language-in-game-character-design-how-to-make-characters-readable-and-consistent : şekil dili ve siluet kuralları.
- https://medium.com/@xavierck/character-readability-in-team-fortress-2-and-overwatch-68c41d454465 : TF2/Overwatch karakter okunabilirliği.
- https://binus.ac.id/bandung/dkv/?p=959 : hareket halindeki karakterde siluet okunabilirliği.
- Peribacaları, Göbeklitepe, kepenek/aba, zincirli topuz/kement ve ms zamanlama aralıkları için ayrıca doğrulanmış kaynak yok: genel bilgiye dayanır, prototip ve görsel referans taramasıyla teyit edilmeli.
