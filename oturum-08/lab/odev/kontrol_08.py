"""Oturum 8'den sonraki ödevin kontrolü.

Kullanım: make odev-kontrol N=08
Betik ödev dosyasını, 5 dakikalık kart türü tablosunu ve ajanın bağlam dosyasını sınar; ardından tabloyu AI ajanının
kimliğiyle okur. Bütün adımlar TAMAM olduğunda altı karakterlik kanıt kodunu yazar. Kanıt kodu ve depo bağlantısı
Airtable'a yüklenir.
"""
import hashlib
import os
import re
import subprocess
import sys
from pathlib import Path

LAB_KOK = Path(os.environ.get("LAB_KOK", Path(__file__).resolve().parents[2]))
DURUM = LAB_KOK / ".lab"
DOSYA = "bulut/odev_kart_turu_5dk.sql"
BAGLAM = "bulut/ajan_baglami.yml"
TABLO = "lake.gold.durak_kart_turu_5dk"
KOLONLAR = ("durak", "pencere", "kart_turu", "gecis")
BEKLENEN = (335, 20808)  # satır ve geçiş toplamı
GOLD_TABLOLARI = ("lake.gold.durak_yogunluk", "lake.gold.durak_kart_turu", TABLO)


def baglanti(dosya="baglan.sql"):
    import duckdb
    b = duckdb.connect()
    b.execute((DURUM / dosya).read_text(encoding="utf-8"))
    return b


def tek(b, sorgu):
    return b.execute(sorgu).fetchall()[0][0]


def tablo_var(b, tam_ad):
    _, sema, tablo = tam_ad.split(".")
    return tek(b, f"SELECT count(*) FROM duckdb_tables() WHERE database_name = 'lake' AND schema_name = '{sema}' "
                  f"AND table_name = '{tablo}'") > 0


def kolonlar(b, tam_ad):
    return [k[0].lower() for k in b.execute(f"SELECT * FROM {tam_ad} LIMIT 0").description]


def yorumsuz(metin):
    metin = re.sub(r"/\*.*?\*/", "", metin, flags=re.S)
    return "\n".join(satir.split("--")[0] for satir in metin.splitlines())


def not_cevaplari(metin):
    """Notun cevaplanmamış sorularının numaraları. Cevap, sorunun Cevap: satırından bir sonraki soruya kadar olan
    yorum satırlarında durur."""
    bos = []
    for no in (1, 2, 3):
        m = re.search(rf"^--\s*{no}\.(.*?)(?=^--\s*{no + 1}\.|\Z)", metin, flags=re.S | re.M)
        cevap = ""
        if m:
            parca = m.group(1)
            i = parca.lower().find("cevap:")
            if i >= 0:
                cevap = " ".join(s.strip().lstrip("-").strip() for s in parca[i + 6:].splitlines())
        if len(re.sub(r"\W", "", cevap)) < 10:
            bos.append(str(no))
    return bos


def dosya():
    yol = LAB_KOK / DOSYA
    if not yol.exists():
        return False, f"{DOSYA} bulunamadı; dosya make oturum N=08 ile gelir"
    metin = yol.read_text(encoding="utf-8")
    sade = re.sub(r"\s+", " ", yorumsuz(metin)).lower()
    if not re.search(rf"create table {re.escape(TABLO)}\b", sade):
        return False, f"{DOSYA} dosyasında {TABLO} tablosunu kuran CREATE TABLE yok"
    if not re.search(rf"drop table if exists {re.escape(TABLO)}\b", sade):
        return False, "dosya ikinci kez çalışabilsin diye CREATE TABLE'dan önce DROP TABLE IF EXISTS gelir"
    bos = not_cevaplari(metin)
    if bos:
        return False, f"notta {', '.join(bos)}. sorunun cevabı boş; cevap Cevap: satırının altına yazılır"
    return True, "CREATE TABLE var, notun üç sorusu cevaplı"


def tablo(b):
    if not tablo_var(b, TABLO):
        return False, f"{TABLO} bulunamadı; DuckDB terminalinde .read {DOSYA}", None
    var = kolonlar(b, TABLO)
    if "kart_no" in var:
        return False, "tabloda kart_no kolonu var; kart numarası gold katmanına girmez", None
    if sorted(var) != sorted(KOLONLAR):
        return False, f"tablonun kolonları {', '.join(var)}; beklenen {', '.join(KOLONLAR)}", None
    en_az = tek(b, f"SELECT min(gecis) FROM {TABLO}")
    if en_az is not None and en_az < 5:
        return False, f"tabloda {en_az} geçişli grup var; 5'ten az geçişli gruplar tabloya girmez (HAVING)", None
    yanlis = tek(b, f"""
        WITH dogru AS (
            SELECT durak, time_bucket(INTERVAL 5 MINUTE, zaman) AS pencere, kart_turu,
                   count(DISTINCT olay_id) AS gecis
            FROM lake.bronze.kart_gecis GROUP BY ALL HAVING count(DISTINCT olay_id) >= 5)
        SELECT count(*)
        FROM {TABLO} t
        FULL JOIN dogru d ON d.durak = t.durak AND d.pencere = t.pencere AND d.kart_turu = t.kart_turu
        WHERE d.gecis IS DISTINCT FROM t.gecis""")
    if yanlis:
        satir, toplam = b.execute(f"SELECT count(*), sum(gecis) FROM {TABLO}").fetchall()[0]
        if toplam and toplam > BEKLENEN[1]:
            ipucu = "aynı olay iki kez sayılıyor: count(DISTINCT olay_id)"
        elif en_az is not None and en_az > 5 and satir < BEKLENEN[0]:
            ipucu = "5 geçişli gruplar tabloya girer; koşul >= 5"
        else:
            ipucu = "pencere time_bucket(INTERVAL 5 MINUTE, zaman) ile, olay zamanından kurulur"
        return False, f"{yanlis} grupta geçiş sayısı beklenenden farklı ({satir} satır, {toplam} geçiş); {ipucu}", None
    satir, toplam = b.execute(f"SELECT count(*), sum(gecis)::BIGINT FROM {TABLO}").fetchall()[0]
    if (satir, toplam) != BEKLENEN:
        return False, f"tabloda {satir} satır, {toplam} geçiş; beklenen {BEKLENEN[0]} satır, {BEKLENEN[1]} geçiş", None
    return True, f"{satir} satır, {toplam} geçiş; kart numarası yok, en küçük grup {en_az}", (satir, toplam)


def kelime(metin):
    return len(re.findall(r"\w+", str(metin or "")))


def baglam(b):
    import yaml
    yol = LAB_KOK / BAGLAM
    if not yol.exists():
        return False, f"{BAGLAM} bulunamadı; dosya make oturum N=08 ile gelir"
    try:
        icerik = yaml.safe_load(yol.read_text(encoding="utf-8")) or {}
    except yaml.YAMLError as e:
        yer = getattr(e, "problem_mark", None)
        satir = f"{yer.line + 1}. satır" if yer else "dosya"
        return False, f"{BAGLAM} okunamadı ({satir}): açıklama tırnak içinde, girinti iki boşlukla yazılır"
    if kelime((icerik.get("metrikler") or {}).get("gecis")) < 4:
        return False, "metrikler altındaki gecis tanımı boş ya da çok kısa: geçişin nasıl sayıldığını bir cümleyle yazın"
    tablolar = icerik.get("tablolar") or {}
    yasak = [ad for ad in tablolar if ".bronze." in ad or ".silver." in ad]
    if yasak:
        return False, f"bağlamda {', '.join(yasak)} var; ajan yalnızca gold katmanını okur"
    for ad in GOLD_TABLOLARI:
        if ad not in tablolar:
            return False, f"bağlamda {ad} tablosu yok"
        if not tablo_var(b, ad):
            kuran = {"lake.gold.durak_yogunluk": "komut terminalinde bash oturumlar/08/hazirlik.sh",
                     "lake.gold.durak_kart_turu": "DuckDB terminalinde .read bulut/u8_3_kart_turu.sql"}.get(
                         ad, f"DuckDB terminalinde .read {DOSYA}")
            return False, f"{ad} katalogda yok; önce {kuran}"
        bilgi = tablolar[ad] or {}
        if kelime(bilgi.get("aciklama")) < 4:
            return False, f"{ad} tablosunun açıklaması boş ya da çok kısa"
        yazilan = bilgi.get("kolonlar") or {}
        for kolon in kolonlar(b, ad):
            if kelime(yazilan.get(kolon)) < 3:
                return False, f"{ad} tablosunun {kolon} kolonunun açıklaması boş ya da çok kısa"
    return True, "üç gold tablosunun bütün kolonları ve geçiş metriği açıklanmış"


def ajan(sayilar):
    if not (DURUM / "ajan_baglan.sql").exists():
        return False, "ajanın bağlantısı yok; komut terminalinde bash oturumlar/08/hazirlik.sh"
    b = baglanti("ajan_baglan.sql")
    try:
        satir = tek(b, f"SELECT count(*) FROM {TABLO}")
    except Exception as e:
        ilk = next((s.strip() for s in str(e).splitlines() if s.strip()), type(e).__name__)
        return False, f"ajan {TABLO} tablosunu okuyamadı: {ilk[:160]}"
    if satir != sayilar[0]:
        return False, f"ajan tabloda {satir} satır görüyor; beklenen {sayilar[0]}"
    try:
        b.execute("SELECT count(*) FROM lake.bronze.kart_gecis").fetchall()
        return False, "ajan bronze tablosunu da okuyabiliyor; komut terminalinde bash oturumlar/08/hazirlik.sh"
    except Exception as e:
        if "Forbidden" not in str(e) and "not authorized" not in str(e):
            ilk = next((s.strip() for s in str(e).splitlines() if s.strip()), type(e).__name__)
            return False, f"ajanın bronze denemesi beklenmeyen bir hata verdi: {ilk[:160]}"
    return True, f"ajan yeni tabloyu okuyor ({satir} satır), bronze tablosunu okuyamıyor"


def main():
    os.chdir(LAB_KOK)
    print("Oturum 8 ödevi sınanıyor.\n")
    sonuclar = []
    tamam1, ayrinti1 = dosya()
    sonuclar.append(("Ödev dosyası", "TAMAM" if tamam1 else "HATA", ayrinti1))
    b = baglanti()
    tamam2, ayrinti2, sayilar = tablo(b)
    sonuclar.append(("5 dakikalık tablo", "TAMAM" if tamam2 else "HATA", ayrinti2))
    tamam3, ayrinti3 = baglam(b)
    sonuclar.append(("Ajanın bağlamı", "TAMAM" if tamam3 else "HATA", ayrinti3))
    b.close()
    if tamam2:
        tamam4, ayrinti4 = ajan(sayilar)
        sonuclar.append(("Ajanın erişimi", "TAMAM" if tamam4 else "HATA", ayrinti4))
    else:
        tamam4 = False
        sonuclar.append(("Ajanın erişimi", "-", "5 dakikalık tablo TAMAM olduğunda sınanır"))
    genislik = max(len(a) for a, _, _ in sonuclar)
    for ad, sonuc, ayrinti in sonuclar:
        print(f"  {ad:<{genislik}}  {sonuc:<5}  {ayrinti}")
    print()
    if tamam1 and tamam2 and tamam3 and tamam4:
        kullanici = os.environ.get("GITHUB_USER") or subprocess.run(["git", "config", "user.name"], capture_output=True,
                                                                    text=True).stdout.strip() or "bilinmiyor"
        kod = hashlib.sha256(f"odev-08|{kullanici}|{sayilar[0]}|{sayilar[1]}".encode()).hexdigest()[:6].upper()
        print(f"Ödev tamam. Kanıt kodu: {kod} (GitHub kullanıcısı: {kullanici})")
        sys.exit(0)
    print("Ödev tamamlanmadı. HATA satırındaki açıklama eksik adımı gösterir.")
    sys.exit(1)


if __name__ == "__main__":
    main()
