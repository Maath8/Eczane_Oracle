-- =====================================================================
-- ECZANE VERITABANI - PROSEDUR, FONKSIYON ve VIEW TANIMLARI
-- Bolum 1: Prosedurler (3 adet, bIrI REF CURSOR)
-- Bolum 2: FonksIyonlar (3 adet)
-- Bolum 3: VIew'lar (3 adet)
-- =====================================================================

-- =====================================================================
-- BOLUM 1: PROSEDURLER
-- =====================================================================

-- -----------------------------------------------------------------------
-- Prosedur 1: YenI musterI ekle (OUT parametresIyle ID dondur)
-- -----------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE SP_MUSTERI_EKLE (
    p_ad            IN  MUSTERILER.AD%TYPE,
    p_soyad         IN  MUSTERILER.SOYAD%TYPE,
    p_tc_no         IN  MUSTERILER.TC_NO%TYPE,
    p_dogum_tarIhI  IN  MUSTERILER.DOGUM_TARIHI%TYPE,
    p_cInsIyet      IN  MUSTERILER.CINSIYET%TYPE,
    p_musterI_Id    OUT MUSTERILER.MUSTERI_ID%TYPE
)
IS
BEGIN
    INSERT INTO MUSTERILER (AD, SOYAD, TC_NO, DOGUM_TARIHI, CINSIYET)
    VALUES (p_ad, p_soyad, p_tc_no, p_dogum_tarIhI, p_cInsIyet)
    RETURNING MUSTERI_ID INTO p_musterI_Id;

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('MusterI eklendI. ID: ' || p_musterI_Id);
EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
        ROLLBACK;
        RAISE_APPLICATION_ERROR(-20001, 'Bu TC No zaten kayItlI: ' || p_tc_no);
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE_APPLICATION_ERROR(-20002, 'Hata: ' || SQLERRM);
END SP_MUSTERI_EKLE;
/

-- -----------------------------------------------------------------------
-- Prosedur 2: Eczanede satIs yap
--   - Stok kontrolu yapar
--   - SATISLAR + SATIS_DETAY + ODEMELER tablolarIna kayIt ekler
-- -----------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE SP_SATIS_YAP (
    p_musterI_Id    IN  SATISLAR.MUSTERI_ID%TYPE,
    p_kullanIcI_Id  IN  SATISLAR.KULLANICI_ID%TYPE,
    p_recete_Id     IN  SATISLAR.RECETE_ID%TYPE,
    p_urun_Id       IN  SATIS_DETAY.URUN_ID%TYPE,
    p_mIktar        IN  SATIS_DETAY.MIKTAR%TYPE,
    p_yontem_Id     IN  ODEMELER.YONTEM_ID%TYPE,
    p_satIs_Id      OUT SATISLAR.SATIS_ID%TYPE
)
IS
    v_fIyat     URUNLER.BIRIM_FIYAT%TYPE;
    v_toplam    NUMBER(10,2);
    v_stok      NUMBER;
    v_IndIrIm   NUMBER(5,2);
    v_net       NUMBER(10,2);
BEGIN
    -- Urun fIyatInI al
    SELECT BIRIM_FIYAT INTO v_fIyat
    FROM URUNLER WHERE URUN_ID = p_urun_Id AND AKTIF_MI = 1;

    -- Toplam stok kontrolu
    SELECT NVL(SUM(MIKTAR), 0) INTO v_stok
    FROM STOK WHERE URUN_ID = p_urun_Id;

    IF v_stok < p_mIktar THEN
        RAISE_APPLICATION_ERROR(-20003, 'YetersIz stok! Mevcut: ' || v_stok || ', Istenen: ' || p_mIktar);
    END IF;

    -- AktIf kampanya IndIrImI
    v_IndIrIm  := FN_AKTIF_KAMPANYA_ORANI(p_urun_Id);
    v_toplam   := v_fIyat * p_mIktar;
    v_net      := v_toplam * (1 - v_IndIrIm / 100);

    -- Ana satIs kaydI
    INSERT INTO SATISLAR (MUSTERI_ID, KULLANICI_ID, RECETE_ID,
                          TOPLAM_TUTAR, INDIRIM_TUTARI, NET_TUTAR)
    VALUES (p_musterI_Id, p_kullanIcI_Id, p_recete_Id,
            v_toplam, v_toplam - v_net, v_net)
    RETURNING SATIS_ID INTO p_satIs_Id;

    -- SatIs detayI
    INSERT INTO SATIS_DETAY (SATIS_ID, URUN_ID, MIKTAR, BIRIM_FIYAT, INDIRIM)
    VALUES (p_satIs_Id, p_urun_Id, p_mIktar, v_fIyat, v_toplam - v_net);

    -- Odeme kaydI
    INSERT INTO ODEMELER (SATIS_ID, YONTEM_ID, TUTAR)
    VALUES (p_satIs_Id, p_yontem_Id, v_net);

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('SatIs tamamlandI. ID: ' || p_satIs_Id ||
                         ' | Tutar: ' || v_net || ' TL' ||
                         ' | IndIrIm: %' || v_IndIrIm);
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK;
        RAISE_APPLICATION_ERROR(-20004, 'Urun bulunamadI. ID: ' || p_urun_Id);
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE_APPLICATION_ERROR(-20005, 'SatIs hatasI: ' || SQLERRM);
END SP_SATIS_YAP;
/

-- -----------------------------------------------------------------------
-- Prosedur 3: MusterI satIs gecmIsInI REF CURSOR Ile lIstele
--   REF CURSOR kullanImI (GereksInIm: en az bIrInde ref cursor)
-- -----------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE SP_MUSTERI_SATIS_GECMISI (
    p_musterI_Id    IN  MUSTERILER.MUSTERI_ID%TYPE,
    p_baslangIc     IN  DATE,
    p_bItIs         IN  DATE,
    p_cursor        OUT SYS_REFCURSOR
)
IS
    v_musterI_ad VARCHAR2(101);
BEGIN
    -- MusterI var mI kontrol et
    SELECT AD || ' ' || SOYAD INTO v_musterI_ad
    FROM MUSTERILER WHERE MUSTERI_ID = p_musterI_Id;

    DBMS_OUTPUT.PUT_LINE('Sorgu: ' || v_musterI_ad ||
                         ' | ' || TO_CHAR(p_baslangIc,'DD.MM.YYYY') ||
                         ' - '  || TO_CHAR(p_bItIs,   'DD.MM.YYYY'));

    -- SonuclarI REF CURSOR Ile ac
    OPEN p_cursor FOR
        SELECT
            S.SATIS_ID,
            S.SATIS_TARIHI,
            U.URUN_ADI,
            SD.MIKTAR,
            SD.BIRIM_FIYAT,
            (SD.MIKTAR * SD.BIRIM_FIYAT)  AS SATIR_TUTARI,
            SD.INDIRIM                     AS INDIRIM_TL,
            S.NET_TUTAR,
            OY.YONTEM_ADI                  AS ODEME_YONTEMI
        FROM  SATISLAR           S
        JOIN  SATIS_DETAY        SD ON S.SATIS_ID  = SD.SATIS_ID
        JOIN  URUNLER            U  ON SD.URUN_ID  = U.URUN_ID
        LEFT JOIN ODEMELER       O  ON S.SATIS_ID  = O.SATIS_ID
        LEFT JOIN ODEME_YONTEMLERI OY ON O.YONTEM_ID = OY.YONTEM_ID
        WHERE S.MUSTERI_ID = p_musterI_Id
          AND TRUNC(S.SATIS_TARIHI) BETWEEN p_baslangIc AND p_bItIs
        ORDER BY S.SATIS_TARIHI DESC;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20006, 'MusterI bulunamadI. ID: ' || p_musterI_Id);
END SP_MUSTERI_SATIS_GECMISI;
/

-- =====================================================================
-- BOLUM 2: FONKSIYONLAR
-- =====================================================================

-- -----------------------------------------------------------------------
-- FonksIyon 1: BIr urunun tum depolardakI toplam stok mIktarInI dondur
-- -----------------------------------------------------------------------
CREATE OR REPLACE FUNCTION FN_URUN_STOK_MIKTARI (
    p_urun_Id IN URUNLER.URUN_ID%TYPE
) RETURN NUMBER
IS
    v_toplam NUMBER;
BEGIN
    SELECT NVL(SUM(MIKTAR), 0) INTO v_toplam
    FROM STOK WHERE URUN_ID = p_urun_Id;
    RETURN v_toplam;
EXCEPTION
    WHEN OTHERS THEN RETURN 0;
END FN_URUN_STOK_MIKTARI;
/

-- -----------------------------------------------------------------------
-- FonksIyon 2: MusterInIn belIrtIlen tarIhlerdekI toplam alIsverIs tutarI
-- -----------------------------------------------------------------------
CREATE OR REPLACE FUNCTION FN_MUSTERI_TOPLAM_TUTAR (
    p_musterI_Id    IN MUSTERILER.MUSTERI_ID%TYPE,
    p_baslangIc     IN DATE DEFAULT NULL,
    p_bItIs         IN DATE DEFAULT NULL
) RETURN NUMBER
IS
    v_toplam NUMBER(10,2);
BEGIN
    SELECT NVL(SUM(NET_TUTAR), 0) INTO v_toplam
    FROM SATISLAR
    WHERE MUSTERI_ID = p_musterI_Id
      AND (p_baslangIc IS NULL OR TRUNC(SATIS_TARIHI) >= p_baslangIc)
      AND (p_bItIs     IS NULL OR TRUNC(SATIS_TARIHI) <= p_bItIs);
    RETURN v_toplam;
EXCEPTION
    WHEN OTHERS THEN RETURN 0;
END FN_MUSTERI_TOPLAM_TUTAR;
/

-- -----------------------------------------------------------------------
-- FonksIyon 3: Urun IcIn aktIf kampanya IndIrIm oranInI dondur (%)
-- -----------------------------------------------------------------------
CREATE OR REPLACE FUNCTION FN_AKTIF_KAMPANYA_ORANI (
    p_urun_Id IN URUNLER.URUN_ID%TYPE
) RETURN NUMBER
IS
    v_oran NUMBER(5,2);
BEGIN
    SELECT MAX(INDIRIM_ORANI) INTO v_oran
    FROM KAMPANYALAR
    WHERE (URUN_ID = p_urun_Id OR URUN_ID IS NULL)
      AND BASLANGIC_T <= SYSDATE
      AND BITIS_T     >= SYSDATE;
    RETURN NVL(v_oran, 0);
EXCEPTION
    WHEN OTHERS THEN RETURN 0;
END FN_AKTIF_KAMPANYA_ORANI;
/

-- =====================================================================
-- BOLUM 3: VIEW'LAR (En az 3 adet)
-- =====================================================================

-- -----------------------------------------------------------------------
-- VIew 1: V_SATISLAR
-- SatIslarI musterI adI, kasIyer adI ve urun adIyla bIrlestIr
-- -----------------------------------------------------------------------
CREATE OR REPLACE VIEW V_SATISLAR AS
SELECT
    S.SATIS_ID,
    S.SATIS_TARIHI,
    M.AD    || ' ' || M.SOYAD   AS MUSTERI_ADI,
    M.TC_NO                      AS MUSTERI_TC,
    K.AD    || ' ' || K.SOYAD   AS KASIYER_ADI,
    U.URUN_ADI,
    SD.MIKTAR,
    SD.BIRIM_FIYAT,
    (SD.MIKTAR * SD.BIRIM_FIYAT) AS SATIR_TUTARI,
    SD.INDIRIM                   AS INDIRIM_TL,
    S.NET_TUTAR,
    OY.YONTEM_ADI                AS ODEME_YONTEMI
FROM   SATISLAR             S
JOIN   SATIS_DETAY          SD ON S.SATIS_ID  = SD.SATIS_ID
JOIN   URUNLER              U  ON SD.URUN_ID  = U.URUN_ID
LEFT JOIN MUSTERILER        M  ON S.MUSTERI_ID  = M.MUSTERI_ID
LEFT JOIN KULLANICILAR      K  ON S.KULLANICI_ID = K.KULLANICI_ID
LEFT JOIN ODEMELER          O  ON S.SATIS_ID    = O.SATIS_ID
LEFT JOIN ODEME_YONTEMLERI OY  ON O.YONTEM_ID   = OY.YONTEM_ID;

-- -----------------------------------------------------------------------
-- VIew 2: V_STOK_DURUMU
-- Stok mIktarInI urun adI, kategorI, marka, depo ve raf Ile lIstele
-- SayIsal FK alanlarInI metne donusturur
-- -----------------------------------------------------------------------
CREATE OR REPLACE VIEW V_STOK_DURUMU AS
SELECT
    ST.STOK_ID,
    U.URUN_ID,
    U.URUN_ADI,
    UK.KATEGORI_ADI,
    UM.MARKA_ADI,
    D.DEPO_ADI,
    R.RAF_KODU,
    ST.MIKTAR          AS MEVCUT_STOK,
    ST.MIN_STOK        AS MINIMUM_STOK,
    CASE
        WHEN ST.MIKTAR = 0           THEN 'TUKENDI'
        WHEN ST.MIKTAR <= ST.MIN_STOK THEN 'KRITIK'
        ELSE 'YETERLI'
    END                AS STOK_DURUMU,
    FN_AKTIF_KAMPANYA_ORANI(U.URUN_ID) AS AKTIF_INDIRIM_PCT
FROM   STOK              ST
JOIN   URUNLER           U  ON ST.URUN_ID  = U.URUN_ID
JOIN   DEPOLAR           D  ON ST.DEPO_ID  = D.DEPO_ID
LEFT JOIN RAF_KONUMLARI  R  ON ST.RAF_ID   = R.RAF_ID
LEFT JOIN URUN_KATEGORILER UK ON U.KATEGORI_ID = UK.KATEGORI_ID
LEFT JOIN URUN_MARKALAR    UM ON U.MARKA_ID    = UM.MARKA_ID;

-- -----------------------------------------------------------------------
-- VIew 3: V_RECETELER
-- RecetelerI hasta, doktor, klInIk ve teshIs bIlgIlerIyle lIstele
-- SayIsal FK alanlarInI metne donusturur
-- -----------------------------------------------------------------------
CREATE OR REPLACE VIEW V_RECETELER AS
SELECT
    R.RECETE_ID,
    R.PROTOKOL_NO,
    R.DUZENLEME_T,
    R.DURUM                          AS RECETE_DURUMU,
    M.AD    || ' ' || M.SOYAD        AS HASTA_ADI,
    M.TC_NO                          AS HASTA_TC,
    'Dr. ' || D.AD || ' ' || D.SOYAD AS DOKTOR_ADI,
    D.UZMANLIK                        AS DOKTOR_UZMANLIGI,
    KL.KLINIK_ADI,
    T.ICD_KODU,
    T.TANIM                           AS TESHIS_TANIMI,
    U.URUN_ADI                        AS RECETE_ILAC,
    RD.DOZAJ_TALIMAT
FROM   RECETELER            R
JOIN   MUSTERILER           M  ON R.MUSTERI_ID = M.MUSTERI_ID
LEFT JOIN DOKTORLAR         D  ON R.DOKTOR_ID  = D.DOKTOR_ID
LEFT JOIN KLINIKLER         KL ON D.KLINIK_ID  = KL.KLINIK_ID
LEFT JOIN TESHISLER         T  ON R.TESHIS_ID  = T.TESHIS_ID
LEFT JOIN RECETE_DETAY      RD ON R.RECETE_ID  = RD.RECETE_ID
LEFT JOIN URUNLER           U  ON RD.URUN_ID   = U.URUN_ID;
