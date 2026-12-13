# DC Motor Kademeli Dirençle Yol Verme Analizi (MATLAB GUI)

Ayrı uyarmalı bir DC motorun **kademeli armatür direnciyle yol verilmesini** analiz eden MATLAB projesi.
Kademe dirençleri geometrik dizi ile tasarlanıyor. Moment–hız karakteristikleri ve pompa tipi (karesel) yükle denge noktaları çıkarılıyor.
Verim analizi yapılıyor ve motorun kalkışı zaman bölgesinde simüle ediliyor.
Bütün bunlar etkileşimli bir arayüzden yönetiliyor.

![Arayüz – Moment-hız zarfı](images/gui_moment_hiz.png)

## Dosyalar

| Dosya | Açıklama |
|---|---|
| `dc_motor_starter_gui.m` | Etkileşimli arayüz (uifigure). Parametre girişi, 4 grafik, sonuç ve kademe tabloları |
| `dc_motor_starter_analysis.m` | Orijinal analiz scripti (arayüzsüz, sabit parametreli sürüm) |
| `images/` | README'deki ekran görüntüleri |

## Çalıştırma

1. Depoyu indirin ve klasörü MATLAB'da açın (ya da `addpath` ile yola ekleyin).
2. Komut penceresine yazın:

```matlab
dc_motor_starter_gui
```

Arayüzsüz sürüm için:

```matlab
dc_motor_starter_analysis
```

**Gereksinim:** MATLAB R2020b veya üstü. Ek bir toolbox gerekmiyor. Proje R2022b ile test edildi.

## Arayüz Özellikleri

- **Parametre paneli:** Motor, yük, yol verici ve analiz ayarları değiştirilebilir. "Otomatik güncelle" açıkken değeri girip Enter'a basmak yeterli.
- **Kademe sayısı 1–8** arasında seçilebilir (varsayılan: 3).
- **Temel sonuçlar tablosu:** Anma akımı, I<sub>max</sub>/I<sub>min</sub>, λ, R<sub>1</sub>…R<sub>n</sub>, denge hızları, maksimum verim ve yol alma süresi.
- **Sekmeli grafikler:**
  1. Moment–hız zarfı ve yük eğrisiyle kesişim (farklı gerilimler ve alan zayıflatma)
  2. Yol verme sırasında akım–hız testere dişi yörüngesi
  3. Armatür akımına göre verim ve kayıp dağılımı
  4. Geçici rejim: hız ve akımın zamana göre değişimi (Euler integrasyonu)
  5. Kademe tablosu: dirençler, geçiş hızları, geçiş anları
- **Grafiği PNG/PDF kaydet** ve **Ayrı pencerede aç** butonları (rapor hazırlamak için)
- **Uyarılar:** Kalkış momenti yükü yenemezse ya da akım I<sub>min</sub>'e düşmeden motor dengeye gelirse (kontaktör geçişi olmazsa) arayüz uyarı veriyor.

| Geçici rejim | Kademe tablosu |
|---|---|
| ![Geçici rejim](images/gui_gecici_rejim.png) | ![Kademe tablosu](images/gui_kademe_tablosu.png) |

## Teori

### Anma değerleri

$$\omega_{nom} = \frac{2\pi N_{nom}}{60}, \qquad T_{ind} = \frac{P}{\omega_{nom}} + T_{loss}, \qquad I_{a,anma} = \frac{T_{ind}}{K\Phi}$$

### Yol verme dirençleri (geometrik dizi)

Kalkışta akım $I_{a,max}$ ile sınırlanır. Her kademede akım $I_{a,min}$'e düşünce bir direnç bölümü devreden çıkarılır:

$$R_{top,1} = \frac{V_a}{I_{a,max}}, \qquad \lambda = \left(\frac{R_a}{R_{top,1}}\right)^{1/n}, \qquad I_{a,min} = \lambda\, I_{a,max}$$

$$R_{top,k} = \lambda^{k-1} R_{top,1}, \qquad R_k = R_{top,k} - R_{top,k+1} \quad (R_{top,n+1} = R_a)$$

### Motor ve yük modeli

$$T_{motor}(\omega) = \frac{K\Phi\,(V_a - K\Phi\,\omega)}{R}, \qquad T_{yük}(\omega) = T_0 + k\,\omega^2 + T_{loss}$$

Denge noktası $T_{motor}(\omega) = T_{yük}(\omega)$ denklemi `fzero` ile çözülerek bulunur.

### Geçici rejim

$$J\,\frac{d\omega}{dt} = K\Phi\, I_a - T_{yük}(\omega), \qquad I_a = \frac{V_a - K\Phi\,\omega}{R_{kademe}}$$

Denklem 1 ms adımlı Euler yöntemiyle çözülür. Akım $I_{a,min}$'e düştüğünde bir sonraki kademeye geçilir.

## Varsayılan Parametreler ve Sonuçlar

| Parametre | Değer | | Sonuç | Değer |
|---|---|---|---|---|
| P | 25 kW | | I<sub>a,anma</sub> | 69.51 A |
| V<sub>a</sub> | 400 V | | I<sub>a,max</sub> / I<sub>a,min</sub> | 139.03 / 66.86 A |
| N<sub>nom</sub> | 1500 rpm | | λ | 0.4809 |
| R<sub>a</sub> | 0.32 Ω | | R<sub>1</sub>, R<sub>2</sub>, R<sub>3</sub> | 1.494, 0.718, 0.345 Ω |
| KΦ | 2.35 V·s/rad | | Denge hızı (400 V) | 1534 rpm |
| J | 1.85 kg·m² | | Maks. verim | %90.55 (≈ 59.9 A) |
| T<sub>0</sub>, k | 15 N·m, 5.65·10⁻³ | | Yol alma süresi (%98 hız) | 2.22 s |

![5 kademeli yol verme](images/gui_5_kademe.png)
