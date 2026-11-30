import { useCallback, useEffect, useRef, useState } from "react";
import type { AyarYaniti, YokSayBolgesi } from "../../sunucu/src/tipler";
import { api } from "./api";
import { Ayarlar } from "./Ayarlar";
import { Giris } from "./Giris";
import { karsilastirmaYap, yokSayOku, yokSayYaz, type Karsilastirma } from "./kos";
import { Sonuc } from "./Sonuc";

export type { Karsilastirma } from "./kos";

export function App() {
  const [ayar, setAyar] = useState<AyarYaniti | null>(null);
  const [ayarHatasi, setAyarHatasi] = useState("");
  const [ayarAcik, setAyarAcik] = useState(false);
  const [sonuc, setSonuc] = useState<Karsilastirma | null>(null);
  // Karşılaştırmadan çıkarılacak bölgeler: giriş ve sonuç ekranı paylaşır, tarayıcıda hatırlanır.
  const [yokSay, setYokSayHam] = useState<YokSayBolgesi[]>(yokSayOku);
  const [yenidenAdim, setYenidenAdim] = useState("");
  const [yenidenHata, setYenidenHata] = useState("");
  const yenidenIptal = useRef<AbortController | null>(null);
  const setYokSay = useCallback((bolgeler: YokSayBolgesi[]) => {
    setYokSayHam(bolgeler);
    yokSayYaz(bolgeler);
  }, []);

  // Sonuç ekranından, aynı dosyalar ve seçeneklerle, güncel yok sayılan bölgelerle yeniden karşılaştırır.
  const yenidenKos = async () => {
    if (!sonuc || !ayar || yenidenAdim) return;
    const denetci = new AbortController();
    yenidenIptal.current = denetci;
    setYenidenHata("");
    try {
      const yeni = await karsilastirmaYap({ ...sonuc.girdi, yokSay }, ayar, setYenidenAdim, denetci.signal);
      if (yeni) setSonuc(yeni);
    } catch (e) {
      if (!denetci.signal.aborted) setYenidenHata((e as Error).message);
    } finally {
      setYenidenAdim("");
      yenidenIptal.current = null;
    }
  };

  const ayarYukle = useCallback(() => {
    api.ayar().then(setAyar, (e: Error) => setAyarHatasi(e.message));
  }, []);
  useEffect(ayarYukle, [ayarYukle]);

  const llmHazir = Boolean(ayar?.ayar.llm.adres && ayar.ayar.llm.model);

  return (
    <div className="uygulama">
      <header className="serit">
        <div className="marka">
          <svg width="26" height="26" viewBox="0 0 32 32" aria-hidden="true">
            <rect x="3" y="5" width="15" height="22" rx="2" fill="var(--a)" />
            <rect x="14" y="5" width="15" height="22" rx="2" fill="var(--b)" fillOpacity="0.9" />
          </svg>
          Ekstre Karşılaştır
        </div>
        <div className="bosluk" />
        {ayar && (
          <span className="llm-durum" title={llmHazir ? ayar.ayar.llm.adres : "LLM tanımlanmadı: yalnızca makine farkları çıkar"}>
            <span className={`nokta${llmHazir ? " acik" : ""}`} />
            {llmHazir ? `LLM: ${ayar.ayar.llm.model}` : "LLM ayarlanmamış"}
          </span>
        )}
        <button className="dugme" onClick={() => setAyarAcik(true)} disabled={!ayar}>
          Ayarlar
        </button>
      </header>

      {ayarHatasi && !ayar && (
        <div className="giris">
          <div className="giris-ic">
            <div className="hata">{ayarHatasi}</div>
          </div>
        </div>
      )}

      {ayar && (
        <>
          <div className="giris" hidden={sonuc !== null}>
            <Giris ayar={ayar} llmHazir={llmHazir} ayarAc={() => setAyarAcik(true)} sonucGeldi={setSonuc} yokSay={yokSay} yokSayDegistir={setYokSay} />
          </div>
          {sonuc && (
            <Sonuc
              {...sonuc}
              geri={() => {
                yenidenIptal.current?.abort();
                setYenidenHata("");
                setSonuc(null);
              }}
              yokSay={yokSay}
              yokSayDegistir={setYokSay}
              yenidenKos={yenidenKos}
              yenidenAdim={yenidenAdim}
              yenidenHata={yenidenHata}
            />
          )}
          {ayarAcik && (
            <Ayarlar
              ilk={ayar}
              kapat={() => setAyarAcik(false)}
              kaydedildi={(yeni) => {
                setAyar(yeni);
                setAyarAcik(false);
              }}
            />
          )}
        </>
      )}
    </div>
  );
}
