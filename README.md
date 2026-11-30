# Ekstre Karşılaştır

İki kredi kartı ekstresi PDF'ini karşılaştırır, farkları sayfa üzerinde işaretler ve kurum içi LLM'e yorumlatır. İki kullanım biçimi var: tarayıcıdan (varsayılan; yalnızca bu bilgisayarda çalışır) ve başka uygulamaların ağdan çağırdığı bir REST servisi olarak ([docs/API.md](docs/API.md)).

| Mod | Soru | Ne zaman |
|---|---|---|
| **Dönüşüm karşılaştırma** | Eski ve yeni sistemin ekstresi aynı mı? | Eski (legacy) uygulama ile yeni uygulamanın aynı müşteri, aynı dönem için ürettiği iki ekstre. Her fark olası bir hatadır. |
| **Şablon fark analizi** | Şablonda ne değişti, istenen bu mu? | Şablonda değişiklik istendiğinde ya da "şunun gibi olsun" denen bir örnek verildiğinde. Farklar hata değil değişikliktir. |

## Başlangıç

Node 22.13+ gerekir (24 ve sonrası da olur). Başka kurulum (Docker, Python, yerel derleme) gerekmez.

```bash
npm install
npm run build
npm start
```

Sonra http://127.0.0.1:8790 adresini açın. Elinizde dosya yoksa giriş ekranındaki "Dönüşüm örneği" ve "Şablon örneği" uydurma ekstreleri yükler.

### Windows'ta: kurulumsuz paket

Node kurmadan ve internetten paket indirmeden çalışan hazır bir paket vardır. GitHub'ın Windows makinesi her sürümde paketi üretir, açıp dener ve yayımlar.

1. Deponun **Releases** sayfasından `ekstre-karsilastir-windows-<sürüm>.zip` dosyasını indirin.
2. Zip'e sağ tıklayıp **Tümünü ayıkla** deyin (zip'in içinden çalıştırmayın).
3. Çıkan klasördeki **`Baslat.bat`** dosyasına çift tıklayın. Tarayıcı kendiliğinden açılır.

| Pakette | Ne |
|---|---|
| `Baslat.bat` | Başlatıcı. Başka port için: `Baslat.bat 9000` |
| `node\` | Node.js çalışma zamanı; bilgisayarda Node gerekmez |
| `uygulama\` | Kaynak kod, derlenmiş arayüz, çalışma zamanı bağımlılıkları, örnek ekstreler |
| `BENIOKU.txt` | Kısa kullanım notu |

- Kurum içi HTTPS sertifikaları Windows sertifika deposundan okunur; kurum LLM'i için ayrıca sertifika ayarı gerekmez.
- **Kurum bilgisayarında** internetten indirilen bir uygulamayı çalıştırmak kurumunuzun kurallarına tabidir; emin değilseniz BT ya da bilgi güvenliği ekibine sorun.
- Paketi kendiniz üretmek için Windows'ta `paketle.bat` çalıştırın (Node 22.13+ ve npm deposu erişimi ister); çıktı `dist\ekstre-karsilastir-windows.zip` olur.

### Windows'ta: kaynak koddan

1. [Node.js](https://nodejs.org) 22.13 ya da daha yenisini kurun (LTS sürümü yeter).
2. Projeyi indirin: GitHub sayfasında **Code → Download ZIP**.
3. **ZIP'i yerel diske açın:** dosyaya sağ tıklayıp **Tümünü ayıkla** deyin ve hedef olarak yerel bir klasör seçin (ör. `C:\ekstre`). Kurum bilgisayarlarında Masaüstü ve Belgeler çoğu zaman ağ paylaşımındadır; oradan da çalışır ama kurulum çok yavaşlar. ZIP'in içine girip oradan çalıştırmayın; Windows o zaman yalnızca tıkladığınız dosyayı geçici bir klasöre çıkarır ve uygulama dosyalarını bulamaz.
4. Çıkan klasördeki **`Baslat.cmd`** dosyasına çift tıklayın.

`Baslat.cmd` Node sürümünü denetler, ilk açılışta bağımlılıkları kurar, arayüzü derler, uygulamayı açar ve tarayıcıyı başlatır. Sonraki açılışlarda yine aynı dosyaya çift tıklamak yeter. Uygulamayı kapatmak için açılan siyah pencereyi kapatın.

- **Kurum bilgisayarında** yazılım kurmak ve internetten paket indirmek çoğu zaman BT onayına bağlıdır. Node.js'i, npm paketlerini ve bu uygulamayı kurmadan önce kurumunuzun kurallarına bakın; onay gerekiyorsa alın.
- İlk açılışta kurulum için internete ya da kurumun npm paket deposuna erişim gerekir.
- Windows, internetten indirilen `.cmd` dosyası için güvenlik uyarısı gösterebilir ("Windows kişisel bilgisayarınızı korudu"): **Ek bilgi → Yine de çalıştır**.
- Komut satırını tercih ederseniz yukarıdaki üç `npm` komutu Windows'ta da aynen çalışır.

LLM tanımlamadan da çalışır: farkları makine bulur, yalnızca yorum ve gruplama olmaz.

Projeyi geliştirecek ya da kurum LLM'ine bağlayacak yazılımcı için adım adım not: [YAZILIMCI.md](YAZILIMCI.md).

## Nasıl çalışır

```mermaid
flowchart LR
  A[A: eski sistem / referans] --> T[Metin katmanı<br/>konumlarıyla]
  B[B: yeni sistem / yeni şablon] --> T
  A --> G[Sayfa görüntüleri<br/>tarayıcıda]
  B --> G
  T --> M[Fark motoru]
  G -->|metnin açıklamadığı<br/>görsel bölgeler| M
  M -->|ham farklar F1, F2...| L[LLM<br/>yorumlar, gruplar]
  M --> R[Rapor]
  L -->|bulgular| R
```

1. **Metin** sunucuda okunur (pdf.js): her etiket, değer ve tablo hücresi konumu ve puntosuyla bir parçadır.
2. **Fark motoru** iki belgenin parçalarını eşleştirir ve ham farkları çıkarır. LLM kullanmaz; aynı girdiye her zaman aynı sonucu verir.
3. **Sayfa görüntüleri** çizilir ve hücre hücre karşılaştırılır. Metnin açıklamadığı bölgeler (logo, çizgi, kutu, renk) görsel fark olur. Arayüzde bu iş tarayıcıda yapılır; servis API'sinde aynı hesabı sunucu yapar.
4. **LLM** ham farkları okur, ilgili olanları tek bulguda toplar, önem verir ve kullanıcının notuyla eşleştirir. Belgeleri baştan okumaz.

### Bulunan fark türleri

| Tür | Örnek | Dönüşümde önem |
|---|---|---|
| Tutar ya da sayı | `12.450,75` → `12.450,57` | Kritik |
| Tarih | `07 Kasım 2026` → `08 Kasım 2026` | Kritik |
| Eksik ya da fazla satır | Bir işlem satırı yeni sistemde yok | Rakam içeriyorsa kritik, yoksa orta |
| Metin | Etiket değişmiş, Türkçe karakter kaybolmuş | Orta |
| Biçim (değer aynı) | `7 Aralık 2026` → `07.12.2026`, `1.000,00` → `1,000.00` | Orta |
| Görsel | Logo yok, kutu ya da çizgi farklı | Orta |
| Sayfa | Sayfa sayısı farklı; içerik başka sayfaya geçmiş | Sayfa sayısı kritik, diğeri orta |
| Yerleşim | Bir blok 3 mm aşağı kaymış | 10 noktadan azsa düşük |
| Punto, yazı tipi genişliği | 7 → 6,2 punto | Düşük |
| Yazım | `HESAP BİLGİLERİ` → `Hesap Bilgileri` | Düşük |

Şablon modunda hiçbir fark kritik sayılmaz: değişiklik hata değildir.

### Bir bölgeyi karşılaştırmadan çıkarmak (ör. barkod)

Her ekstrede farklı olması beklenen yerler (barkod, karekod, sıra numarası) her karşılaştırmada fark olarak çıkar. Bunları nota yazmak yerine **bölge olarak işaretleyin**; işaretlenen bölgenin içindeki metin ve görüntü karşılaştırmaya hiç girmez. LLM gerektirmez.

1. Karşılaştırın. Sonuç ekranında **Yok sayılacak bölge çiz**'e tıklayın.
2. Sayfada, yok sayılacak yerin üstünde fareyle bir dikdörtgen çizin. Hangi tarafta çizdiğiniz fark etmez; bölge iki tarafa da uygulanır.
3. Bölge her sayfanın aynı yerindeyse **her sayfada** kutusunu işaretleyin.
4. **Yeniden karşılaştır**'a tıklayın.

- Bölgeler tarayıcıda hatırlanır: aynı şablonun sonraki ekstrelerinde yeniden çizmek gerekmez. Giriş ekranı kaç bölgenin çıkarılacağını söyler; oradan temizleyebilirsiniz.
- Yok sayılan bölgeler sayfada taralı görünür; sonuç ekranı ve indirilen rapor kaç bölgenin yok sayıldığını ve bu yüzden kaç metin parçasının karşılaştırılmadığını yazar.
- Bir metin parçasının **merkezi** bölgenin içindeyse parça karşılaştırılmaz. Bölgeyi gereğinden büyük çizmeyin: içinde kalan gerçek bir fark da görünmez olur.
- "Bilinen farklar" notu bunun yerini tutmaz: notu yalnızca LLM okur. LLM tanımlı değilse not hiç dikkate alınmaz ve rapor bunu uyarı olarak yazar.

### LLM'e güven sınırı

Farkları makine bulur; LLM yalnızca yorumlar. `sunucu/src/analiz.ts` şu kuralları uygular ve testler korur:

- **LLM fark silemez.** Değinmediği her ham fark makine bulgusu olarak rapora girer.
- **LLM fark uyduramaz.** Bilinmeyen kimlikler atılır; hiçbir farka dayanmayan bulgu "Kanıtsız" işaretlenir ve hükmü etkilemez.
- **LLM türleri karıştıramaz.** Bir bulgu yalnızca aynı türden farkları toplar; tutar farkını biçim farkıyla aynı başlığa koyarsa o bulgu alınmaz.
- **Dönüşümde LLM önemi düşüremez.** Kuralın verdiği önem tabandır. Tek istisna: "bilinen farklar" notunuzun o farkı kapsadığına LLM karar verirse fark "Bilinen fark" olur. Bu karar LLM'indir; bilinen fark sayılanları gözden geçirin.
- **Hüküm kuralla verilir.** Üstteki hüküm LLM'in özetinden değil bulgulardan hesaplanır.

Ekranda LLM'in yazdığı her bulgunun altında dayandığı ham fark görünür: yorum ile kanıt yan yana durur.

## Ayarlar

Sağ üstteki **Ayarlar** düğmesinden yapılır. Ayarlar proje klasörünün dışında, `~/.ekstre-karsilastir/ayar.json` dosyasında durur (klasörü `EKSTRE_AYAR_KLASORU` ile değiştirebilirsiniz).

### Kurum içi LLM

OpenAI uyumlu bir servis gerekir (`POST /v1/chat/completions`; `GET /v1/models` varsa model listesi gelir).

| Ayar | Açıklama | Varsayılan |
|---|---|---|
| Servis adresi | Taban adres, genellikle `/v1` ile biter. Örnek: `http://llm.kurum.local/v1` | boş (LLM kapalı) |
| Model | Servisteki model adı. "Bağlantıyı sına" listeyi getirir. | boş |
| Anahtar nasıl gönderilsin | `Authorization: Bearer`, `api-key`, `x-api-key` ya da anahtarsız | Bearer |
| API anahtarı | Yalnızca bu oturum için bellekte ya da bu bilgisayarda dosyada saklanır | yok |
| Model görsel girdi kabul ediyor | Açıksa ilk altı sayfanın görüntüsü de modele gider | kapalı |
| Zaman aşımı | Tek LLM isteği için saniye | 600 |
| En fazla çıktı token'ı | Düşünen modellerde düşünme de bu sınırdan yer | 4096 |
| Sıcaklık | | 0 |
| İstek gövdesine ek (JSON) | Her isteğe eklenen alanlar. Düşünmeyi kapatmak için kullanılır (aşağıya bakın). | `{}` |
| Sistem istemine ek | Sistem isteminin sonuna eklenen metin | boş |

**Bağlantıyı sına** kaydetmeden dener: model listesi, kısa bir sohbet ve (açıksa) görsel girdi.

**Anahtar.** Ayar dosyasına yazılmaz, hiçbir API yanıtında ya da hata mesajında yer almaz. Üç kaynaktan, bu öncelikle okunur:

1. `EKSTRE_LLM_ANAHTAR` ortam değişkeni
2. `~/.ekstre-karsilastir/anahtar` dosyası (yalnızca sahibi okuyabilir; Windows'ta bu izin uygulanmaz)
3. Bellek (uygulama kapanınca unutulur)

**Düşünen modeller (Qwen3 gibi).** Yanıttan önce uzun uzun düşünürler; bu süreyi birkaç kat uzatır. Düşünmeyi kapatan alan sunucuya göre değişir:

| Sunucu | İstek gövdesine ek | Durum |
|---|---|---|
| Ollama | `{"reasoning_effort": "none"}` | Denendi, çalışıyor |
| vLLM (Qwen3) | `{"chat_template_kwargs": {"enable_thinking": false}}` | Denenmedi |

Ollama'da sistem istemine `/no_think` eklemek düşünmeyi kapatmadı.

### Karşılaştırma

| Ayar | Açıklama | Varsayılan |
|---|---|---|
| Konum toleransı | Aynı metin bu kadar noktadan az oynadıysa kayma sayılmaz (1 nokta ≈ 0,35 mm) | 2 |
| Punto toleransı | | 0,4 |
| LLM'e en fazla fark | Aşılırsa en önemlileri gider, gerisi kuralla değerlendirilir | 120 |
| Uzun numaraları maskele | LLM'e giden metinde 10 haneden uzun rakam dizilerinin yalnızca son dört hanesi kalır | açık |

İki sistem farklı çizim motoru kullanıyorsa ve her şey "kaymış" görünüyorsa konum toleransını artırın.

## Servis olarak çalıştırmak

Başka uygulamalar karşılaştırmayı ağdan isteyebilir: iki PDF gönderilir, iş numarası alınır, sonuç sonra sorulur. Ağa açmak bilinçli bir adımdır; servis anahtarı tanımlanmadan sunucu ağa açılmaz.

```bash
EKSTRE_SERVIS_ANAHTARLARI=<anahtar> npm start -- --dinle 0.0.0.0
```

| Konu | Davranış |
|---|---|
| Kimlik doğrulama | Her istekte servis anahtarı (`Authorization: Bearer` ya da `x-api-key`). Çağıran her uygulamaya ayrı anahtar verilebilir; biri diğerinin işini göremez. |
| Uzun süren iş | İstek açık bekletilmez: `POST` iş numarası döner, sonuç `GET` ile sorulur. İşler sırayla çalışır. |
| Görüntü farkı | Sunucuda hesaplanır; tarayıcı gerekmez. |
| Arayüz ve ayarlar | Ağdan açılmaz; yalnızca sunucunun kendi bilgisayarından. LLM ayarını çağıran uygulama değiştiremez. |
| Şifreleme | Yok (HTTP). Önüne TLS sonlandıran bir vekil koyun. |

Uçlar, istek ve yanıt biçimleri, örnekler: [docs/API.md](docs/API.md).

## Veri nereye gider

- Dosyalar tarayıcıda ve sunucuda işlenir. **Diske yazılmaz, günlüğe girmez.** Arayüzden yapılan karşılaştırma sunucuda saklanmaz.
- Servis API'sinde biten işin raporu, çağıran alsın diye **bellekte** bekler: varsayılan 30 dakika, ya da çağıran silene kadar. Sunucu kapanınca hepsi gider.
- Sunucu varsayılan olarak yalnızca `127.0.0.1` üzerinde dinler; başka siteden gelen isteği reddeder. Ağa açıldığında bile arayüz ve ayarlar yalnızca sunucunun kendi bilgisayarından açılır.
- Dışarıya giden tek şey ayarladığınız LLM'e gönderilen istektir: bulunan farkların metni (etiket, eski ve yeni değer, satırın kalanı) ve yazdığınız not. Belgenin tamamı gitmez. Görsel girdi açıksa ilk altı sayfanın görüntüsü de gider.
- Maskeleme kart, hesap, kimlik ve IBAN gibi uzun numaraları kapatır. **İsim, adres ve tutarlar maskelenmez**; LLM kurum dışındaysa bunu hesaba katın.
- İndirilen rapor ekstre içeriği taşır.

## Ölçüm

Tek bir ölçüm yapıldı: bu depodaki örnek ekstreler, `qwen3:8b` (Ollama, dizüstü bilgisayar), birer koşu. Kurum LLM'iyle ve gerçek dönüşüm çıktılarıyla henüz denenmedi.

| Koşu | Düşünme | Süre | Sonuç |
|---|---|---|---|
| Dönüşüm, 14 ham fark | kapalı | 126 sn | Kritik farkların hepsi raporda ve doğru önemde. Modelin türleri karıştırdığı bulgular alınmadı; o farklar makine bulgusu olarak göründü. |
| Dönüşüm, 14 ham fark (uygulama dışından, aynı istem) | açık | 281 sn | Gruplama ve açıklamalar belirgin biçimde daha isabetli |
| Şablon + istek notu, 15 ham fark | kapalı | 113 sn | İstenen iki değişikliği doğru eşleştirdi; **karşılanmayan isteği kaçırdı, yerine yanlış bir istek yazdı** |
| Şablon + istek notu, 15 ham fark | açık | 269 sn | Yapılan beş isteği doğru eşleştirdi, karşılanmayan isteği buldu. İstenmemiş etiket değişikliğini işaretlemedi (hüküm onu "eşleştirilemedi, elle bakın" diye öne çıkardı); ilgisiz iki kaymayı logo taşınmasına bağladı. |

Çıkan sonuç:

- Makine farkları ve hüküm modelden etkilenmez; iki ayarda da kritik farkların hepsi raporda.
- 8 milyar parametreli model düşünme açıkken işe yarar bir yorum veriyor ama kusursuz değil; düşünme kapalıyken şablon modundaki istek eşleştirmesine güvenilmez.
- "İstenen", "İstenmemiş" ve "Karşılanmayan istekler" LLM'in kararıdır. Daha büyük bir modelle yeniden ölçülmeli.

## Sınırlar

- **Şablon eşleştirmesi LLM'e bağlıdır.** İstek notu ile farkların eşleştirilmesini yalnızca LLM yapar; LLM yoksa ya da zayıfsa yalnızca "ne değişti" listesi güvenilirdir.
- **"Yalnızca şablonu karşılaştır" yaklaşıktır.** Rakamlar ve tarihler yok sayılır, ama işlem sayısı farklıysa satırlar eksik ya da fazla görünür.
- **Taranmış ekstre (metin katmanı olmayan PDF, PNG, JPG)** için yalnızca görüntü farkı çıkar; metin karşılaştırılmaz. OCR yoktur.
- **Görüntü farkı aynı sayfa numaralarını karşılaştırır.** İçerik başka sayfaya kaydıysa o sayfaların görüntüsü bütünüyle farklı çıkar; metin karşılaştırması bundan etkilenmez.
- **İki sistem farklı yazı tipi kullanıyorsa** görüntü farkı metnin her yerinde yanar. Bu yüzden metnin üstüne düşen görüntü farkları bulgu yapılmaz; yalnızca "Görüntü farkı" katmanında görünür.
- **Çok ince ve soluk çizgiler** görüntü karşılaştırmasında kaçabilir.
- **LLM istekleri akışsızdır:** yanıt bitene kadar ekranda yalnızca süre görünür.
- **Hazır bir toplu çalıştırma aracı yok.** Arayüzde bir seferde bir çift karşılaştırılır; çok sayıda çift için servis API'sini çağıran bir betik yazmak gerekir.
- **Servis modu sade tutuldu:** TLS yok (vekil gerekir), işler bellekte durur (yeniden başlatınca kaybolur), tek bir ortak LLM ayarı vardır, istek hızı sınırı yoktur.
- En fazla 200 sayfa, dosya başına 40 MB.
- Windows'ta yalnızca otomatik denetimle sınandı: kurulum, testler, derleme, sunucunun açılışı, servis API'si, `Baslat.cmd` ve kurulumsuz paketin Node'suz bir ortamda açılıp karşılaştırma yapması. Ekran bir Windows tarayıcısında ve başlatıcıların tarayıcıyı açan son adımı elle denenmedi.

## Sorun giderme

| Belirti | Neden ve çözüm |
|---|---|
| `LLM servisine ulaşılamadı (ECONNREFUSED / ENOTFOUND)` | Adres yanlış ya da servis kapalı. Adresi ve ağ erişimini kontrol edin. |
| `LLM servisi anahtarı kabul etmedi (401 / 403)` | Anahtar ya da anahtar başlığı yanlış. Ayarlarda diğer başlık türlerini deneyin. |
| `adres ya da model bulunamadı (404)` | Taban adres `/v1` ile bitmiyor olabilir ya da model adı yanlış. |
| `sertifikası doğrulanamadı` | Servis kurum içi bir sertifika kullanıyor. Kök sertifikayı tanıtın: `NODE_EXTRA_CA_CERTS=/yol/kurum-kok.pem npm start` |
| `LLM N saniyede yanıt vermedi` | Zaman aşımını artırın, düşünmeyi kapatın ya da "LLM'e en fazla fark" değerini düşürün. Dizüstünde kapağı kapatmak isteği yarıda bırakır. |
| `LLM boş yanıt döndü` | Çıktı token sınırı düşünme aşamasında tükendi. Sınırı artırın ya da düşünmeyi kapatın. |
| `Model iki denemede de geçerli JSON üretmedi` | Model küçük ya da sıcaklık yüksek. Sıcaklığı 0 yapın; olmuyorsa daha büyük bir model deneyin. Rapor yine makine farklarıyla çıkar. |
| Uyarı: `LLM'in N bulgusu ... alınmadı` | Model farklı türden farkları tek başlıkta topladı. Bilgi amaçlıdır; o farklar makine bulgusu olarak raporda durur. |
| Her şey "kaymış" görünüyor | İki sistemin çizim motoru farklı. Konum toleransını artırın. |
| `metin katmanı yok` uyarısı | Dosya taranmış görüntü. Yalnızca görüntü farkı çıkar. |
| `Bu uygulama Node.js 22.13 ya da daha yenisini ister` | Node eski; güncelleyin. PDF kütüphanesi (pdf.js) Node 22.13+ ister; Node 20 ile testler geçmiyor. |
| Servis API'si `401` dönüyor | Servis anahtarı eksik ya da yanlış; ya da sunucuda hiç anahtar tanımlı değil (`EKSTRE_SERVIS_ANAHTARLARI`). LLM anahtarı servis anahtarı değildir. |
| Servis API'si `429` dönüyor | Kuyruk dolu. `Retry-After` kadar bekleyin; kalıcıysa `EKSTRE_AZAMI_SIRA` değerini artırın. |
| `403: Arayüz ve ayarlar yalnızca sunucunun çalıştığı bilgisayardan açılır` | Arayüze ağdan girilmeye çalışıldı. Başka uygulamalar `/api/v1` uçlarını kullanır. |
| `Sunucu ... adresini dinleyecek ama servis anahtarı tanımlı değil` | Anahtarsız ağa açılmaz. Anahtar tanımlayın ya da `--dinle` seçeneğini kaldırın. |
| Uyarı: `Görüntü farkı hesaplanamadı` | Sunucuda çizim kütüphanesi (`@napi-rs/canvas`) kurulamamış; `npm install` çıktısına bakın. Metin farkları yine çıkar. |
| `Baslat.bat`: `Paket eksik` | Kurulumsuz paket zip açılmadan içinden çalıştırılmış ya da `node` / `uygulama` klasörü taşınmamış. Zip'i **Tümünü ayıkla** ile açın. |
| `Baslat.bat`: `Paketteki Node calistirilamadi` | Güvenlik yazılımı `node.exe`'yi engelliyor olabilir. BT ekibine danışın. |
| `Baslat.cmd`: `Proje dosyaları bu dosyanın yanında değil`; ya da `npm error enoent Could not read package.json` ve yolda `Temp\..._PrintedStatementCompare-main.zip...` | `Baslat.cmd` ZIP açılmadan içinden çalıştırılmış. ZIP'e sağ tıklayıp **Tümünü ayıkla** deyin, çıkan klasördeki `Baslat.cmd`'yi çalıştırın. |
| `npm error ... path C:\Windows\package.json` ya da `EPERM ... C:\Windows\package-lock.json` | Proje bir ağ klasöründe (`\\sunucu\...`) ve başlatıcının eski sürümü kullanılıyor: Windows komut satırı ağ yolunu geçerli klasör yapamadığı için `C:\Windows`'ta kalmış. Güncel `Baslat.cmd` bunu çözer; ayrıca ZIP'i yerel diske (ör. `C:\ekstre`) çıkarmak kurulumu hızlandırır. |
| `Baslat.cmd`: `Node.js bulunamadı` ya da `eski` | Node.js 22.13+ kurun; kurduktan sonra `Baslat.cmd`'yi yeniden açın (açık komut pencereleri yeni kurulumu görmez). |
| `Baslat.cmd`: `Kurulum başarısız oldu` | Paket deposuna erişim yok. Kurum deposunu tanıtın: `npm config set registry <depo adresi>` |
| Nota "barkoda bakma" yazdım ama rapor yine barkodu gösteriyor | Notu yalnızca LLM okur; LLM tanımlı değilse not dikkate alınmaz (rapor bunu uyarır). Sonuç ekranında **Yok sayılacak bölge çiz** ile barkodun üstüne bir dikdörtgen çizip **Yeniden karşılaştır** deyin. |
| Daha önce işaretlediğim bölge yeni karşılaştırmada da yok sayılıyor | Bölgeler tarayıcıda hatırlanır. Giriş ekranındaki **Bölgeleri temizle** ile kaldırın. |
| `Port 8790 kullanımda` | Uygulama zaten açık ya da port dolu: `npm start -- --port 9000` |
| Sayfada "Arayüz derlenmemiş" yazıyor | `npm run build` çalıştırın. |

## Geliştirme

| Komut | Ne yapar |
|---|---|
| `npm start` | Sunucu ve derlenmiş arayüz: http://127.0.0.1:8790 (`--port` ya da `EKSTRE_PORT` ile değişir) |
| `npm run gelistir` | Vite (5190); API isteklerini çalışan sunucuya yönlendirir |
| `npm run build` | Arayüzü `arayuz/dist`'e derler |
| `npm test` | Vitest. Ağa çıkmaz; LLM yerine sahte bir OpenAI uyumlu sunucu kullanır |
| `npm run typecheck` | Sunucu ve arayüz |
| `npm run duman` | Uygulamayı gerçekten açar, örnek ekstreleri LLM'siz karşılaştırır (önce `npm run build`) |
| `npm run ornek` | `ornekler/` altındaki uydurma ekstre PDF'lerini yeniden üretir |
| `paketle.bat` (Windows) | Kurulumsuz Windows paketini üretir: `dist\ekstre-karsilastir-windows.zip` |

Bir değişikliği bitmiş saymadan önce: `npm run typecheck && npm test && npm run build`.

Her gönderimde aynı denetimler ve duman testi GitHub'da Windows (Node 22 ve 24), Linux ve macOS üzerinde otomatik koşar ve `Baslat.cmd` temiz bir Windows kopyasında denenir (`.github/workflows/denetim.yml`). Kurulumsuz paket de her gönderimde üretilip Node'suz bir ortamda uçtan uca sınanır (`.github/workflows/windows-paket.yml`). Bu, kurulumun ve sunucunun o işletim sistemlerinde çalıştığını gösterir; tarayıcıdaki ekranı sınamaz.

| Yol | Ne |
|---|---|
| `sunucu/src/pdf.ts` | PDF metin katmanını konumlarıyla okur, parçalara böler |
| `sunucu/src/fark.ts` | Fark motoru: eşleştirme, sınıflandırma, kuralla önem |
| `sunucu/src/metin.ts` | Tutar ve tarih çözme, benzerlik, maskeleme |
| `sunucu/src/istem.ts` | LLM'e giden istem |
| `sunucu/src/llm.ts` | OpenAI uyumlu istemci, bağlantı sınama |
| `sunucu/src/analiz.ts` | Karşılaştırmanın tamamı; LLM'e güven sınırı; hüküm |
| `sunucu/src/gorsel-fark.ts`, `ciz.ts` | Görüntü karşılaştırma hesabı (tarayıcıyla ortak) ve sunucuda sayfa çizimi |
| `sunucu/src/isler.ts`, `servis.ts` | Servis API'sinin iş kuyruğu; ağa açma ve servis anahtarları |
| `sunucu/src/ayarlar.ts` | Ayar dosyası, doğrulama, anahtar |
| `sunucu/src/sunucu.ts`, `tipler.ts` | Fastify API; sunucu ile arayüzün paylaştığı tipler |
| `arayuz/src/belge.ts` | Sayfa çizimi (tarayıcıda) |
| `docs/API.md` | Servis API'sinin belgesi |
| `arayuz/src/` | Vite + React arayüz |
| `araclar/ornek-uret.ts` | Örnek ekstre üreticisi |
| `ornekler/` | Uydurma örnekler: banka, müşteri, kart ve işlemler gerçek değildir |

Gerçek ekstreleri depoya koymayın. Denemek için `gercek/` klasörünü kullanabilirsiniz; `.gitignore` onu dışarıda tutar.
