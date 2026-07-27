# Exposure Text Editor

Küçük ve hızlı, macOS için yazılmış yerel bir metin editörü. Alışveriş
listesinden başlıklı ve resimli belgelere kadar her şeyi yazabilir, istediğiniz
dosya tipinde kaydedebilirsiniz.

Electron yok, web view yok, hiçbir bağımlılık yok — uygulamanın tamamı
**332 KB**.

![Swift ile yazıldı](https://img.shields.io/badge/Swift-AppKit-orange)
![boyut](https://img.shields.io/badge/uygulama%20boyutu-332%20KB-brightgreen)

---

## Kurulum

Tek gereken, Xcode komut satırı araçlarının kurulu olduğu bir Mac. Başka hiçbir
şeye ihtiyaç yok.

```bash
git clone https://github.com/emingurbuz9483/exposure_text_editor.git
cd exposure_text_editor
./build.sh
open "build/Exposure Text Editor.app"
```

Uygulamayı kalıcı olarak kullanmak isterseniz
`build/Exposure Text Editor.app` dosyasını `/Applications` klasörüne sürükleyin.

> **"Apple bu uygulamayı doğrulayamadı"** uyarısı alırsanız: uygulama ücretli bir
> geliştirici sertifikası yerine ad-hoc imza ile imzalanmış durumda. Uygulamaya
> sağ tıklayıp **Aç**'ı seçin ve onaylayın. Bunu yalnızca bir kez yapmanız
> yeterli.

---

## İlk bir dakika

Editör boş bir sayfayla açılır. Yazmaya başlayın.

1. Bir satır yazın, ardından **⌥⌘1** tuşlayın — satır Başlık (Title) olur.
2. **Return**'e, sonra **⌥⌘0**'a basarak normal metne (Body) dönün.
3. Bir kelimeyi seçip **⌘B** ile kalınlaştırın.
4. **⇧⌘I** ile araya bir resim ekleyin.
5. **⌘S** ile kaydedin; bir isim ve dosya tipi seçin.

Bundan sonra kaydetmeyi hatırlamanıza hiç gerek kalmaz —
[Kaydetme](#kaydetme-ve-dosya-tipleri) bölümüne bakın.

---

## Yazma

### Yazı stilleri

Google Docs'taki stil menüsü gibi dört paragraf stili var. Araç çubuğundaki
açılır menüden, **Format ▸ Style** menüsünden ya da klavyeden seçebilirsiniz:

| Stil | Kısayol | Görünüm |
| --- | --- | --- |
| Title (Başlık) | **⌥⌘1** | 30pt kalın |
| Heading (Ara başlık) | **⌥⌘2** | 22pt kalın |
| Subheading (Alt başlık) | **⌥⌘3** | 17pt orta |
| Body (Metin) | **⌥⌘0** | 14pt normal |

Stil, imlecin bulunduğu paragrafın tamamına uygulanır. Birden fazla paragrafı
seçerek hepsini bir kerede değiştirebilirsiniz. Araç çubuğundaki açılır menü her
zaman imlecin o an içinde bulunduğu stili gösterir.

### Kalın, italik, altı çizili

**⌘B**, **⌘I**, **⌘U** — seçili metne uygulanır; hiçbir şey seçili değilse bundan
sonra yazacaklarınıza. Stillerin üzerine uygulandıkları için bir başlığın içindeki
tek bir kelimeyi kalınlaştırabilirsiniz.

### Hizalama

**⌘{** sola, **⌘|** ortaya, **⌘}** sağa. Ayrıca **Format ▸ Alignment** menüsünde
iki yana yaslama (Justify) seçeneği de var.

### Girinti ve Tab tuşu

Tab tuşu bir belgede beklediğiniz şeyi yapar:

- İmleç **satırın başındayken** → Tab o satırın tamamını ileri iter.
- İmleç **satırın ortasındayken** → daktilodaki gibi bir tab durağı ekler.
- **Birden fazla satır seçiliyken** → hepsini birlikte girintiler.
- **⇧Tab** her durumda satırı geri çeker.
- **⌘]** ve **⌘[** imleç neredeyse olsun aynı işi klavyeden yapar.

Düz metin veya kaynak kod dosyalarında (`.txt`, `.py`, `.json` …) Tab bunun
yerine gerçek bir tab karakteri ekler; çünkü paragraf girintisi bir `.py`
dosyasının saklayabileceği bir şey değildir.

### Geri alma

**⌘Z** ve **⇧⌘Z**. Bu yalnızca yazmayı değil her şeyi kapsar — başlık uygulamak,
paragraf girintilemek ve resim boyutlandırmak da geri alınabilir. Bir resmi
sürükleyerek boyutlandırmanın tamamı tek bir adım sayılır.

---

## Resimler

### Resim ekleme

Şu yolların hepsi çalışır:

- **⇧⌘I** ya da **Format ▸ Insert Image…**
- Bir resim dosyasını doğrudan sayfaya **sürükleyip bırakma**
- Herhangi bir yerden **kopyalayıp yapıştırma**

Resim imlecin bulunduğu yere yerleştirilir ve sayfaya sığacak şekilde küçültülür.
Dikey (portre) bir fotoğrafın yüksekliği ayrıca sınırlanır; böylece tüm pencereyi
kaplamaz.

### Resim boyutlandırma

**Resme tıklayın.** Çevresinde bir çerçeve ve sağ alt köşesinde yuvarlak bir
tutamaç belirir.

- **Tutamacı sürükleyerek** boyutu anlık olarak değiştirin.
- **⌘+** (veya **⌘=**) büyütür, **⌘-** küçültür.
- **Format ▸ Image ▸ Fit to Page Width** sayfa genişliğine yayar.
- **Format ▸ Image ▸ Actual Size** fotoğrafın kendi boyutuna döndürür.

En-boy oranı her zaman korunur, yani resimler asla ezilmiş görünmez. Bir resim
sayfadan geniş yapılamaz ve görünmeyecek kadar küçültülemez.

### Dosya tipi hakkında bir not

Resimler yalnızca **Rich Text with Images (`.rtfd`)** biçiminde saklanabilir. Yeni
bir belgeye resim eklerseniz editör sessizce bu biçime geçer. Belgeniz zaten
`.rtf` veya düz metin olarak kaydedilmişse durum çubuğu resmin
saklanamayacağını söyler — **File ▸ Save As…** ile Rich Text with Images'ı seçin.

---

## Kaydetme ve dosya tipleri

### Otomatik kaydetme

**⌘S'ye basmanıza gerek yok.** Yazmayı bıraktıktan iki saniye sonra çalışmanız
kaydedilir. Pencerenin sağ altı durumu size söyler:

| Yazan | Anlamı |
| --- | --- |
| `Draft` | Henüz bir dosyaya kaydedilmedi — ama yine de güvende, uygulama beklenmedik şekilde kapanırsa geri gelir |
| `Saving soon…` | Kaydedilmemiş değişiklikler var, birazdan yazılacak |
| `Saving…` | Şu anda diske yazılıyor |
| `Saved` / `All changes saved` | Her şey diskte |

### Dosya tipi seçme

İlk seferde **⌘S** (veya istediğiniz zaman **⇧⌘S**) kaydetme panelini bir **File
Format** menüsüyle açar:

| Biçim | Ne için | Biçimlendirme? | Resim? |
| --- | --- | --- | --- |
| **Rich Text** (`.rtf`) | Paylaşılacak biçimli belgeler | Evet | Hayır |
| **Rich Text with Images** (`.rtfd`) | Resimli belgeler | Evet | Evet |
| **Plain Text** (`.txt`) | Not, kod, yapılandırma, veri | Hayır | Hayır |

Bu üç uzantıyla sınırlı değilsiniz. **Plain Text**'i seçip istediğiniz dosya adını
yazabilirsiniz — `notlar.md`, `script.py`, `veri.json`, `hosts`, ne olursa.
Editör tam olarak gördüğünüz karakterleri yazar.

### Dosya açma

**⌘O** her şeyi açar. `.rtf` ve `.rtfd` biçimli belge olarak, diğer her şey
düzenleyebileceğiniz metin olarak açılır. Kaynak kod dosyaları otomatik olarak
eşaralıklı (monospace) yazı tipiyle gösterilir.

UTF-8 olmayan dosyalar — Türkçe Windows-1254 metinleri dâhil — doğru algılanıp
okunur ve **geldikleri kodlamayla** geri kaydedilir. Böylece birinin eski
dosyasını açmanız o dosyayı sessizce bozmaz.

---

## Görünüm

- **⌃⌘N — Night Paper.** Gece yazmak için sayfayı karartır. Bu yalnızca sizin
  gördüğünüzü değiştirir; diskteki dosya normal siyah-beyaz metin olarak kalır,
  yani gönderdiğiniz herkeste doğru görünür.
- **⌃⌘F** — tam ekran.
- Sayfa kesintisiz kayar ve siz yazdıkça uzar. Sayfa sonu yoktur.

---

## Tüm klavye kısayolları

Uygulama içinde **⌘/** ile bu listeye her an ulaşabilirsiniz.

| | |
| --- | --- |
| **Dosya** | |
| ⌘N | Yeni belge |
| ⌘O | Herhangi bir dosyayı aç |
| ⌘S / ⇧⌘S | Kaydet / Farklı kaydet |
| ⌘P | Yazdır |
| ⌘W | Kapat |
| **Düzenleme** | |
| ⌘Z / ⇧⌘Z | Geri al / İleri al |
| ⌘X ⌘C ⌘V | Kes / Kopyala / Yapıştır |
| ⌥⇧⌘V | Biçimi eşleyerek yapıştır |
| ⌘A | Tümünü seç |
| ⌘F | Bul |
| ⌘G / ⇧⌘G | Sonrakini / öncekini bul |
| **Biçimlendirme** | |
| ⌘B / ⌘I / ⌘U | Kalın / İtalik / Altı çizili |
| ⌥⌘1 ⌥⌘2 ⌥⌘3 ⌥⌘0 | Title / Heading / Subheading / Body |
| ⌘{ ⌘\| ⌘} | Sola / ortaya / sağa hizala |
| Tab / ⇧Tab | Girinti ekle / kaldır |
| ⌘] / ⌘[ | Girintiyi artır / azalt |
| **Resimler** | |
| ⇧⌘I | Resim ekle |
| ⌘+ veya ⌘= | Seçili resmi büyüt |
| ⌘- | Küçült |
| **Görünüm** | |
| ⌃⌘N | Night Paper |
| ⌃⌘F | Tam ekran |
| ⌘/ | Bu kısayol listesi |

---

## Görev tanımı karşılığı

| Gereksinim | Durum | Nasıl |
| --- | --- | --- |
| Herhangi bir dosya tipinde text yazı yazabiliyor mu? | ✅ | `.rtf` ve `.rtfd` zengin metin; **diğer tüm uzantılar** (`.txt`, `.md`, `.py`, `.json`, `.csv`, `.log`, uzantısız dosyalar) düz metin olarak açılıp kaydediliyor. UTF-8 olmayan dosyalar (Windows-1254 dâhil) doğru okunuyor ve **aynı kodlamayla** geri yazılıyor. |
| italic, bold, header/title/body tip yazı türleri | ✅ | ⌘B / ⌘I / ⌘U ve Title / Heading / Subheading / Body stilleri (⌥⌘1–3, ⌥⌘0). Araç çubuğundaki açılır menü imlecin bulunduğu stili gösterir. |
| undo/redo | ✅ | ⌘Z / ⇧⌘Z. Sadece yazma değil, **biçimlendirme, girinti ve resim boyutlandırma da** geri alınabiliyor. |
| Auto-save | ✅ | `NSDocument` autosave-in-place. Yazmayı bıraktıktan 2 sn sonra kaydeder. Hiç kaydedilmemiş belgeler taslak olarak saklanır, çökme sonrası geri gelir. Durum çubuğu "Saving… / Saved" gösterir. |
| Shortcutlar | ✅ | Tam menü çubuğu + ⌘/ ile açılan kısayol listesi. |
| Tab tuşu satırı ileri itiyor mu? | ✅ | Satır başındayken veya çok satırlı seçimde paragrafı bir adım girintiler; satır ortasında tab durağı ekler. ⇧Tab geri alır. Kod/düz metin dosyalarında gerçek `\t` karakteri yazar. |
| **Bonus:** Resim eklenebiliyor mu? | ✅ | ⇧⌘I, sürükle-bırak veya yapıştır. Resme tıklayınca çerçeve ve sağ alt köşede tutamaç çıkar; **tutamacı sürükleyerek** ya da **⌘+ / ⌘-** ile boyutlandırılır. En-boy oranı korunur, tek adımda geri alınır, kaydedilince boyut korunur. |
| **Bonus:** Tüm program 2 MB'dan küçük mü? | ✅ | **332 KB** — sınırın %16'sı. `build.sh` her derlemede doğrular, aşılırsa derleme hata verir. |

---

## Geliştiriciler için

### Derleme ve test

```bash
./build.sh   # derler, .app paketini oluşturur, 2 MB altında olduğunu doğrular
./test.sh    # 77 başsız (headless) kontrol
```

Ortada bir Xcode projesi ya da paket dosyası yok — `build.sh` doğrudan `swiftc`
çağırıyor ve uygulama paketini elle kuruyor.

### Neden yerel AppKit

Mimariyi belirleyen şey 2 MB hedefi. Electron ~150 MB'lık bir Chromium taşıyor;
Tauri macOS'ta 4–8 MB civarında kalıyor. `swiftc` ile derlenmiş bir AppKit
binary'si ise 244 KB. Üstelik doğruluk açısından da öne geçiyor: `NSTextView` ve
`NSDocument`, undo/redo, autosave-in-place, çökme kurtarma, RTFD resim gömme,
arama, yazım denetimi ve yazdırmayı taklit olarak değil **gerçek sistem
davranışı** olarak veriyor.

### Kaynak dosyalar

| Dosya | Sorumluluk |
| --- | --- |
| `src/Document.swift` | `NSDocument`: biçim algılama, kodlama tespiti, okuma/yazma, otomatik kaydetme durumu, resim boyutları |
| `src/TextStyle.swift` | Title / Heading / Subheading / Body — uygulama ve tespit |
| `src/EditorTextView.swift` | Yazma yüzeyi: tab, girinti, stiller, resim ekleme ve boyutlandırma |
| `src/EditorViewController.swift` | Sayfa yerleşimi, durum çubuğu, Night Paper |
| `src/DocumentWindowController.swift` | Pencere ve biçimlendirme araç çubuğu |
| `src/AppDelegate.swift` | Tamamen kodla kurulan menü çubuğu |
| `src/ShortcutsPanel.swift` | ⌘/ kısayol listesi |

### Bilinmesi gereken kararlar

**Stiller özel öznitelik değil, sıradan font öznitelikleridir.** Özel bir
öznitelik anahtarı, belge RTF'e yazıldığı anda kaybolurdu. Title "30pt kalın"
demektir ve `TextStyle.detect` stili punto boyutundan geri okur. Böylece stiller
kaydet/aç döngüsünden sağ çıkar *ve* dosya TextEdit, Pages veya Word'de doğru
açılır.

**Biçimlendirme değişiklikleri `shouldChangeText` üzerinden geçtiği için geri
alınabilir.** `NSTextView` yazma işlemleri için undo'yu kendiliğinden kaydeder
ama yalnızca öznitelik değiştiren düzenlemeler için kaydetmez. Her stil ve girinti
değişikliği `shouldChangeText(inRanges:replacementStrings:)` ile sarmalanmıştır;
bu aynı zamanda belgeyi "değişti" olarak işaretleyerek otomatik kaydetmeyi
tetikler.

**Kalın ve italik `NSFontManager.addFontTrait` üzerinden gider.** Bu standart
Cocoa yolu `NSTextView.changeFont:` üzerinden geri döner; karışık seçimlerde
doğru çalışır ve geri alınabilirliği bedavaya gelir.

**TextKit 1 yığını storage → layout manager → container → view sırasıyla
kurulur.** Metin deposu olmayan bir `NSLayoutManager` eksik bir yığındır;
`NSTextView` o durumda `layoutManager` için `nil` döndürür ve sessizce
düzenlemeyi reddeder.

**Resim imlecin olduğu yere gider.** Dosya seçme panelini açmak metin görünümünden
first responder'ı alır ve seçimi belgenin başına düşürür; bu yüzden ekleme noktası
panel açılmadan önce saklanıp sonrasında geri yükleniyor.

**Seçim çerçevesi satırı değil resmi ölçer.**
`boundingRect(forGlyphRange:)` satır parçasının tamamını döndürür ve bu resimden
daha yüksektir; bu yüzden çerçeve ve sürükleme tutamacı taban çizgisi ile
eklentinin kendi boyutundan hesaplanıyor.

**Resim boyutları metnin yanında saklanır.** RTFD bir resmin hangi boyutta
çizildiğini kaydeder, ama AppKit'in okuyucusu bu değerleri atar ve eklentiyi tam
piksel boyutunda geri verir. Seçilen boyutlar `.rtfd` paketinin içine, belge
sırasına göre küçük bir property list olarak yazılıyor. Hiçbir şey yeniden
kodlanmadığı için boyutlandırma görüntü kalitesine mal olmuyor; diğer uygulamalar
da bu ek dosyayı görmezden geliyor.

### Testler

`./test.sh`, uygulama kaynaklarını başsız bir test koşumuyla derleyip sessizce
bozulmaya en açık şeyleri kontrol eder: RTF/RTFD/düz metin gidiş-dönüşleri,
kaydedip yeniden açtıktan sonra kalın ve Title'ın korunması, resim ölçekleme ve
gömme, UTF-8 olmayan kod çözme, tab ve girinti davranışı, biçimlendirmenin geri
alınması, resim boyutlandırma (en-boy oranı, sınırlar, geri alma, kalıcılık) ve
düzenleme yüzeyinin belgeye gerçekten bağlı olması — sayfanın ortasına tıklamak
metin görünümüne düşmeli ve yazılan metin belgeye ulaşmalı.

```
77/77 kontrol geçti
```
