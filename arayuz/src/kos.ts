// Bir karşılaştırmanın arayüz tarafı: sayfa görüntülerini karşılaştır, sunucuya gönder, sonucu topla.
// Giriş ekranı ve sonuç ekranındaki "Yeniden karşılaştır" aynı yolu kullanır.
import type { AyarYaniti, Mod, Rapor, YokSayBolgesi } from "../../sunucu/src/tipler";
import { api } from "./api";
import { gorselFark, sayfaGoruntuleri, type SayfaFarki, type YukluBelge } from "./belge";

export interface Girdi {
  mod: Mod;
  a: YukluBelge;
  b: YukluBelge;
  not: string;
  yalnizYapi: boolean;
  llm: boolean;
  /** Karşılaştırmadan çıkarılacak bölgeler. */
  yokSay: YokSayBolgesi[];
}

export interface Karsilastirma {
  rapor: Rapor;
  a: YukluBelge;
  b: YukluBelge;
  sayfaFarklari: SayfaFarki[];
  /** Bu sonucu üreten girdi; yeniden karşılaştırmada aynen kullanılır. */
  girdi: Girdi;
}

export async function karsilastirmaYap(girdi: Girdi, ayar: AyarYaniti, ilerleme: (adim: string) => void, sinyal: AbortSignal): Promise<Karsilastirma | null> {
  const { a, b } = girdi;
  ilerleme("Sayfa görüntüleri karşılaştırılıyor");
  const sayfaFarklari = await gorselFark(a, b, (s, t) => ilerleme(`Sayfa görüntüleri karşılaştırılıyor (${s}/${t})`), girdi.yokSay);
  if (sinyal.aborted) return null;
  let goruntuler: { a: string[]; b: string[] } | undefined;
  if (girdi.llm && ayar.ayar.llm.gorsel) {
    ilerleme("Sayfa görüntüleri LLM için hazırlanıyor");
    goruntuler = { a: await sayfaGoruntuleri(a), b: await sayfaGoruntuleri(b) };
  }
  ilerleme(girdi.llm ? `Metin karşılaştırılıyor; ${ayar.ayar.llm.model} farkları yorumluyor` : "Metin karşılaştırılıyor");
  const rapor = await api.karsilastir(
    {
      mod: girdi.mod,
      a: await a.girdi(),
      b: await b.girdi(),
      not: girdi.not,
      yalniz_yapi: girdi.mod === "sablon" && girdi.yalnizYapi,
      llm: girdi.llm,
      gorsel_bolgeler: sayfaFarklari.flatMap((s) => s.bolgeler),
      goruntuler,
      yok_say: girdi.yokSay,
    },
    sinyal,
  );
  return { rapor, a, b, sayfaFarklari, girdi };
}

const DEPO = "ekstre-karsilastir.yok-say";

/** Yok sayılan bölgeler tarayıcıda hatırlanır: aynı şablonun sonraki ekstrelerinde yeniden çizmek gerekmez. */
export function yokSayOku(): YokSayBolgesi[] {
  try {
    const ham = JSON.parse(localStorage.getItem(DEPO) ?? "[]") as unknown;
    if (!Array.isArray(ham)) return [];
    return ham.filter((b): b is YokSayBolgesi => Boolean(b) && [b.sayfa, b.x, b.y, b.en, b.boy].every((n) => typeof n === "number" && Number.isFinite(n)) && b.en > 0 && b.boy > 0);
  } catch {
    return [];
  }
}

export function yokSayYaz(bolgeler: YokSayBolgesi[]): void {
  try {
    localStorage.setItem(DEPO, JSON.stringify(bolgeler));
  } catch {
    // depolama kapalıysa (özel pencere) yalnızca bu oturumda hatırlanır
  }
}

const MM = 0.3528;
export const bolgeAdi = (b: YokSayBolgesi) => `${b.sayfa === 0 ? "her sayfa" : `s. ${b.sayfa}`} · ${Math.round(b.en * MM)} × ${Math.round(b.boy * MM)} mm`;
const cekirdek = (liste: YokSayBolgesi[]) => JSON.stringify(liste.map((b) => [b.sayfa, b.x, b.y, b.en, b.boy]));
/** İki bölge listesi karşılaştırma açısından aynı mı? (Arayüzün kendi tuttuğu ek alanlara bakmaz.) */
export const ayniBolgeler = (x: YokSayBolgesi[], y: YokSayBolgesi[]) => cekirdek(x) === cekirdek(y);
