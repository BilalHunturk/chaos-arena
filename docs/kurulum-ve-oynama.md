# Kaos Arena — Çok Oyunculu, Mobil ve Web Kurulum Rehberi

## 1. Aynı Bilgisayarda 2 Pencereyle Test
1. Oyunu aç → adını yaz → **ODA AÇ (Ev Sahibi)** tıkla. Sağ üstte 4 harfli **ODA KODU** görünür.
2. İkinci bir oyun penceresi aç → **Sunucu:** `ws://127.0.0.1:7777`, **Oda Kodu:** 1. penceredeki 4 harf → **ODAYA KATIL**.
3. Lobi açıkken haritada koşup dövüşebilir, `Tab` ile karakter & 2 özel yetenek seçebilir, ev sahibi **MAÇI BAŞLAT** diyebilir.

## 2. Farklı Evlerden Arkadaşlarla Oynama (Cloudflare Tüneli)
1. Bir kez `cloudflared` kur:
   ```powershell
   winget install Cloudflare.cloudflared
   ```
2. Sunucuyu ve tüneli tek komutla başlat:
   ```powershell
   powershell -ExecutionPolicy Bypass -File tools\start_server_tunnel.ps1 -Port 7777
   ```
3. Ekranda çıkan `KAOS_SERVER_READY ... code=XXXX` kodunu ve `https://xxx.trycloudflare.com` adresini (`wss://xxx.trycloudflare.com` şeklinde) arkadaşlarına at.

## 3. Tarayıcı / iPhone & Android Web Dışa Aktarma
1. Godot Editör → **Project → Export → Web (Safari & Android)** (`export_presets.cfg` hazır, tek iş parçacıklı mod açık).
2. `build/web/` klasörünü Cloudflare Pages, GitHub Pages veya itch.io'ya yükle.
3. Arkadaşlarına tek tıkla katılacakları bağlantıyı gönder:
   `https://<oyun-adresin>/?oda=XXXX&sunucu=wss://xxx.trycloudflare.com`
4. **iPhone:** Safari'de Paylaş → **Ana Ekrana Ekle** ile tam ekran açılır. **Android:** "Oynamak İçin Dokun" tek dokunuşla sesi açar, tam ekrana geçer ve yatay kilitler.
5. Masaüstünde dokunmatik tuşları görmek/test etmek için **`F9`** tuşuna basabilirsin.
