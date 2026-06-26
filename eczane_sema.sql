-- =====================================================================
-- ECZANE YONETIM SISTEMI - ORACLE VERITABANI SEMASI
-- Turkce Tablo IsImlerI | PrImary Key | ForeIgn Key | UnIque | Check
-- =====================================================================

-- =====================================================================
-- 1. ROLLER
-- =====================================================================
CREATE TABLE ROLLER (
    ROL_ID      NUMBER          CONSTRAINT PK_ROLLER PRIMARY KEY,
    ROL_ADI     VARCHAR2(50)    NOT NULL CONSTRAINT UQ_ROLLER_ADI UNIQUE,
    ACIKLAMA    VARCHAR2(255)
);

-- =====================================================================
-- 2. KULLANICILAR
-- =====================================================================
CREATE TABLE KULLANICILAR (
    KULLANICI_ID    NUMBER          CONSTRAINT PK_KULLANICILAR PRIMARY KEY,
    KULLANICI_ADI   VARCHAR2(50)    NOT NULL CONSTRAINT UQ_KULL_ADI UNIQUE,
    SIFRE_HASH      VARCHAR2(255)   NOT NULL,
    AD              VARCHAR2(50),
    SOYAD           VARCHAR2(50),
    EPOSTA          VARCHAR2(100)   CONSTRAINT UQ_KULL_EPOSTA UNIQUE,
    TELEFON         VARCHAR2(20),
    AKTIF_MI        NUMBER(1)       DEFAULT 1
                    CONSTRAINT CHK_KULL_AKTIF CHECK (AKTIF_MI IN (0,1)),
    OLUSTURMA_T     TIMESTAMP       DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================================
-- 3. KULLANICI_ROLLER (JunctIon)
-- =====================================================================
CREATE TABLE KULLANICI_ROLLER (
    KR_ID           NUMBER  CONSTRAINT PK_KULLANICI_ROLLER PRIMARY KEY,
    KULLANICI_ID    NUMBER  NOT NULL
                    CONSTRAINT FK_KR_KULLANICI REFERENCES KULLANICILAR(KULLANICI_ID) ON DELETE CASCADE,
    ROL_ID          NUMBER  NOT NULL
                    CONSTRAINT FK_KR_ROL REFERENCES ROLLER(ROL_ID) ON DELETE CASCADE
);

-- =====================================================================
-- 4. MUSTERILER
-- =====================================================================
CREATE TABLE MUSTERILER (
    MUSTERI_ID      NUMBER          CONSTRAINT PK_MUSTERILER PRIMARY KEY,
    AD              VARCHAR2(50)    NOT NULL,
    SOYAD           VARCHAR2(50)    NOT NULL,
    TC_NO           VARCHAR2(11)    CONSTRAINT UQ_MUSTERI_TC UNIQUE,
    DOGUM_TARIHI    DATE,
    CINSIYET        VARCHAR2(15)
                    CONSTRAINT CHK_MUSTERI_CINSIYET CHECK (CINSIYET IN ('Erkek','KadIn','BelIrtIlmemIs')),
    KAYIT_TARIHI    TIMESTAMP       DEFAULT CURRENT_TIMESTAMP
);


-- =====================================================================
-- 6. URUN_KATEGORILER
-- =====================================================================
CREATE TABLE URUN_KATEGORILER (
    KATEGORI_ID     NUMBER          CONSTRAINT PK_URUN_KATEGORILER PRIMARY KEY,
    KATEGORI_ADI    VARCHAR2(100)   NOT NULL CONSTRAINT UQ_KAT_ADI UNIQUE
);

-- =====================================================================
-- 7. URUN_MARKALAR
-- =====================================================================
CREATE TABLE URUN_MARKALAR (
    MARKA_ID        NUMBER          CONSTRAINT PK_URUN_MARKALAR PRIMARY KEY,
    MARKA_ADI       VARCHAR2(100)   NOT NULL CONSTRAINT UQ_MARKA_ADI UNIQUE
);

-- =====================================================================
-- 8. URUNLER
-- =====================================================================
CREATE TABLE URUNLER (
    URUN_ID         NUMBER          CONSTRAINT PK_URUNLER PRIMARY KEY,
    URUN_ADI        VARCHAR2(200)   NOT NULL,
    KATEGORI_ID     NUMBER
                    CONSTRAINT FK_URN_KATEGORI REFERENCES URUN_KATEGORILER(KATEGORI_ID) ON DELETE SET NULL,
    MARKA_ID        NUMBER
                    CONSTRAINT FK_URN_MARKA REFERENCES URUN_MARKALAR(MARKA_ID) ON DELETE SET NULL,
    BARKOD          VARCHAR2(100)   CONSTRAINT UQ_URN_BARKOD UNIQUE,
    BIRIM_FIYAT     NUMBER(10,2)    NOT NULL
                    CONSTRAINT CHK_URN_FIYAT CHECK (BIRIM_FIYAT >= 0),
    RECETELI_MI     NUMBER(1)       DEFAULT 0
                    CONSTRAINT CHK_URN_RECETELI CHECK (RECETELI_MI IN (0,1)),
    AKTIF_MI        NUMBER(1)       DEFAULT 1
                    CONSTRAINT CHK_URN_AKTIF CHECK (AKTIF_MI IN (0,1)),
    ACIKLAMA        CLOB
);


-- =====================================================================
-- 11. DEPOLAR
-- =====================================================================
CREATE TABLE DEPOLAR (
    DEPO_ID         NUMBER          CONSTRAINT PK_DEPOLAR PRIMARY KEY,
    DEPO_ADI        VARCHAR2(100)   NOT NULL,
    KONUM           VARCHAR2(255)
);

-- =====================================================================
-- 12. RAF_KONUMLARI
-- =====================================================================
CREATE TABLE RAF_KONUMLARI (
    RAF_ID          NUMBER          CONSTRAINT PK_RAF_KONUMLARI PRIMARY KEY,
    DEPO_ID         NUMBER          NOT NULL
                    CONSTRAINT FK_RK_DEPO REFERENCES DEPOLAR(DEPO_ID) ON DELETE CASCADE,
    RAF_KODU        VARCHAR2(50)    NOT NULL,
    ACIKLAMA        VARCHAR2(255)
);

-- =====================================================================
-- 13. STOK
-- =====================================================================
CREATE TABLE STOK (
    STOK_ID         NUMBER          CONSTRAINT PK_STOK PRIMARY KEY,
    URUN_ID         NUMBER          NOT NULL
                    CONSTRAINT FK_STK_URUN REFERENCES URUNLER(URUN_ID) ON DELETE CASCADE,
    DEPO_ID         NUMBER          NOT NULL
                    CONSTRAINT FK_STK_DEPO REFERENCES DEPOLAR(DEPO_ID) ON DELETE CASCADE,
    RAF_ID          NUMBER
                    CONSTRAINT FK_STK_RAF REFERENCES RAF_KONUMLARI(RAF_ID) ON DELETE SET NULL,
    MIKTAR          NUMBER          DEFAULT 0 NOT NULL
                    CONSTRAINT CHK_STK_MIKTAR CHECK (MIKTAR >= 0),
    MIN_STOK        NUMBER          DEFAULT 10
);

-- =====================================================================
-- 14. STOK_HAREKETLERI
-- =====================================================================
CREATE TABLE STOK_HAREKETLERI (
    HAREKET_ID      NUMBER          CONSTRAINT PK_STOK_HAREKETLERI PRIMARY KEY,
    URUN_ID         NUMBER          NOT NULL
                    CONSTRAINT FK_SH_URUN REFERENCES URUNLER(URUN_ID) ON DELETE CASCADE,
    DEPO_ID         NUMBER          NOT NULL
                    CONSTRAINT FK_SH_DEPO REFERENCES DEPOLAR(DEPO_ID) ON DELETE CASCADE,
    HAREKET_TIPI    VARCHAR2(20)    NOT NULL
                    CONSTRAINT CHK_SH_TIP CHECK (HAREKET_TIPI IN ('GIRIS','CIKIS','TRANSFER','IADE')),
    MIKTAR          NUMBER          NOT NULL
                    CONSTRAINT CHK_SH_MIKTAR CHECK (MIKTAR > 0),
    HAREKET_T       TIMESTAMP       DEFAULT CURRENT_TIMESTAMP,
    KULLANICI_ID    NUMBER
                    CONSTRAINT FK_SH_KULLANICI REFERENCES KULLANICILAR(KULLANICI_ID) ON DELETE SET NULL,
    ACIKLAMA        VARCHAR2(500)
);

-- =====================================================================
-- 15. SON_KULLANMA_TAKIP
-- =====================================================================
CREATE TABLE SON_KULLANMA_TAKIP (
    SKT_ID          NUMBER          CONSTRAINT PK_SON_KULLANMA PRIMARY KEY,
    URUN_ID         NUMBER          NOT NULL
                    CONSTRAINT FK_SKT_URUN REFERENCES URUNLER(URUN_ID) ON DELETE CASCADE,
    LOT_NO          VARCHAR2(100),
    SON_KULLANMA    DATE            NOT NULL,
    MIKTAR          NUMBER          NOT NULL
                    CONSTRAINT CHK_SKT_MIKTAR CHECK (MIKTAR > 0)
);

-- =====================================================================
-- 16. TEDARIKCILER
-- =====================================================================
CREATE TABLE TEDARIKCILER (
    TEDARIKCI_ID    NUMBER          CONSTRAINT PK_TEDARIKCILER PRIMARY KEY,
    FIRMA_ADI       VARCHAR2(200)   NOT NULL,
    VERGI_NO        VARCHAR2(50)    CONSTRAINT UQ_TED_VERGI UNIQUE,
    EPOSTA          VARCHAR2(100),
    TELEFON         VARCHAR2(20)
);

-- =====================================================================
-- 17. TEDARIKCI_ILETISIM
-- =====================================================================
CREATE TABLE TEDARIKCI_ILETISIM (
    ILETISIM_ID     NUMBER          CONSTRAINT PK_TEDARIKCI_ILET PRIMARY KEY,
    TEDARIKCI_ID    NUMBER          NOT NULL
                    CONSTRAINT FK_TI_TEDARIKCI REFERENCES TEDARIKCILER(TEDARIKCI_ID) ON DELETE CASCADE,
    YETKILI_AD      VARCHAR2(100)   NOT NULL,
    TELEFON         VARCHAR2(20),
    EPOSTA          VARCHAR2(100)
);

-- =====================================================================
-- 18. SATIN_ALMALAR
-- =====================================================================
CREATE TABLE SATIN_ALMALAR (
    SATIN_ALMA_ID   NUMBER          CONSTRAINT PK_SATIN_ALMALAR PRIMARY KEY,
    TEDARIKCI_ID    NUMBER          NOT NULL
                    CONSTRAINT FK_SA_TED REFERENCES TEDARIKCILER(TEDARIKCI_ID) ON DELETE CASCADE,
    KULLANICI_ID    NUMBER
                    CONSTRAINT FK_SA_KULL REFERENCES KULLANICILAR(KULLANICI_ID) ON DELETE SET NULL,
    SATIN_ALMA_T    TIMESTAMP       DEFAULT CURRENT_TIMESTAMP,
    TOPLAM_TUTAR    NUMBER(10,2)    NOT NULL
                    CONSTRAINT CHK_SA_TUTAR CHECK (TOPLAM_TUTAR >= 0),
    DURUM           VARCHAR2(20)    DEFAULT 'BEKLEMEDE'
                    CONSTRAINT CHK_SA_DURUM CHECK (DURUM IN ('BEKLEMEDE','TAMAMLANDI','IPTAL'))
);

-- =====================================================================
-- 19. SATIN_ALMA_DETAY
-- =====================================================================
CREATE TABLE SATIN_ALMA_DETAY (
    DETAY_ID        NUMBER          CONSTRAINT PK_SA_DETAY PRIMARY KEY,
    SATIN_ALMA_ID   NUMBER          NOT NULL
                    CONSTRAINT FK_SAD_SA REFERENCES SATIN_ALMALAR(SATIN_ALMA_ID) ON DELETE CASCADE,
    URUN_ID         NUMBER          NOT NULL
                    CONSTRAINT FK_SAD_URUN REFERENCES URUNLER(URUN_ID) ON DELETE CASCADE,
    MIKTAR          NUMBER          NOT NULL
                    CONSTRAINT CHK_SAD_MIKTAR CHECK (MIKTAR > 0),
    BIRIM_FIYAT     NUMBER(10,2)    NOT NULL
                    CONSTRAINT CHK_SAD_FIYAT CHECK (BIRIM_FIYAT >= 0)
);

-- =====================================================================
-- 20. KLINIKLER
-- =====================================================================
CREATE TABLE KLINIKLER (
    KLINIK_ID       NUMBER          CONSTRAINT PK_KLINIKLER PRIMARY KEY,
    KLINIK_ADI      VARCHAR2(200)   NOT NULL,
    ADRES           VARCHAR2(500),
    TELEFON         VARCHAR2(20)
);

-- =====================================================================
-- 21. DOKTORLAR
-- =====================================================================
CREATE TABLE DOKTORLAR (
    DOKTOR_ID       NUMBER          CONSTRAINT PK_DOKTORLAR PRIMARY KEY,
    KLINIK_ID       NUMBER
                    CONSTRAINT FK_DOK_KLINIK REFERENCES KLINIKLER(KLINIK_ID) ON DELETE SET NULL,
    AD              VARCHAR2(50)    NOT NULL,
    SOYAD           VARCHAR2(50)    NOT NULL,
    UZMANLIK        VARCHAR2(100),
    DIPLOMA_NO      VARCHAR2(50)    CONSTRAINT UQ_DOK_DIPLOMA UNIQUE
);

-- =====================================================================
-- 22. TESHISLER
-- =====================================================================
CREATE TABLE TESHISLER (
    TESHIS_ID       NUMBER          CONSTRAINT PK_TESHISLER PRIMARY KEY,
    ICD_KODU        VARCHAR2(20)    NOT NULL CONSTRAINT UQ_ICD_KODU UNIQUE,
    TANIM           VARCHAR2(255)   NOT NULL
);

-- =====================================================================
-- 23. RECETELER
-- =====================================================================
CREATE TABLE RECETELER (
    RECETE_ID       NUMBER          CONSTRAINT PK_RECETELER PRIMARY KEY,
    MUSTERI_ID      NUMBER          NOT NULL
                    CONSTRAINT FK_REC_MUSTERI REFERENCES MUSTERILER(MUSTERI_ID) ON DELETE CASCADE,
    DOKTOR_ID       NUMBER
                    CONSTRAINT FK_REC_DOKTOR REFERENCES DOKTORLAR(DOKTOR_ID) ON DELETE SET NULL,
    TESHIS_ID       NUMBER
                    CONSTRAINT FK_REC_TESHIS REFERENCES TESHISLER(TESHIS_ID) ON DELETE SET NULL,
    DUZENLEME_T     DATE            NOT NULL,
    PROTOKOL_NO     VARCHAR2(100)   CONSTRAINT UQ_REC_PROTOKOL UNIQUE,
    DURUM           VARCHAR2(20)    DEFAULT 'BEKLEMEDE'
                    CONSTRAINT CHK_REC_DURUM CHECK (DURUM IN ('BEKLEMEDE','KARSILANDI','IPTAL'))
);

-- =====================================================================
-- 24. RECETE_DETAY
-- =====================================================================
CREATE TABLE RECETE_DETAY (
    RECETE_DETAY_ID NUMBER          CONSTRAINT PK_RECETE_DETAY PRIMARY KEY,
    RECETE_ID       NUMBER          NOT NULL
                    CONSTRAINT FK_RD_RECETE REFERENCES RECETELER(RECETE_ID) ON DELETE CASCADE,
    URUN_ID         NUMBER          NOT NULL
                    CONSTRAINT FK_RD_URUN REFERENCES URUNLER(URUN_ID) ON DELETE CASCADE,
    DOZAJ_TALIMAT   VARCHAR2(255)
);

-- =====================================================================
-- 25. ODEME_YONTEMLERI
-- =====================================================================
CREATE TABLE ODEME_YONTEMLERI (
    YONTEM_ID       NUMBER          CONSTRAINT PK_ODEME_YONTEMLERI PRIMARY KEY,
    YONTEM_ADI      VARCHAR2(50)    NOT NULL CONSTRAINT UQ_YONT_ADI UNIQUE
);

-- =====================================================================
-- 26. SATISLAR
-- =====================================================================
CREATE TABLE SATISLAR (
    SATIS_ID        NUMBER          CONSTRAINT PK_SATISLAR PRIMARY KEY,
    MUSTERI_ID      NUMBER
                    CONSTRAINT FK_SAT_MUSTERI REFERENCES MUSTERILER(MUSTERI_ID) ON DELETE SET NULL,
    KULLANICI_ID    NUMBER
                    CONSTRAINT FK_SAT_KULL REFERENCES KULLANICILAR(KULLANICI_ID) ON DELETE SET NULL,
    RECETE_ID       NUMBER
                    CONSTRAINT FK_SAT_RECETE REFERENCES RECETELER(RECETE_ID) ON DELETE SET NULL,
    SATIS_TARIHI    TIMESTAMP       DEFAULT CURRENT_TIMESTAMP,
    TOPLAM_TUTAR    NUMBER(10,2)    NOT NULL
                    CONSTRAINT CHK_SAT_TOPLAM CHECK (TOPLAM_TUTAR >= 0),
    INDIRIM_TUTARI  NUMBER(10,2)    DEFAULT 0
                    CONSTRAINT CHK_SAT_INDIRIM CHECK (INDIRIM_TUTARI >= 0),
    NET_TUTAR       NUMBER(10,2)    NOT NULL
                    CONSTRAINT CHK_SAT_NET CHECK (NET_TUTAR >= 0)
);

-- =====================================================================
-- 27. SATIS_DETAY
-- =====================================================================
CREATE TABLE SATIS_DETAY (
    DETAY_ID        NUMBER          CONSTRAINT PK_SATIS_DETAY PRIMARY KEY,
    SATIS_ID        NUMBER          NOT NULL
                    CONSTRAINT FK_SATD_SATIS REFERENCES SATISLAR(SATIS_ID) ON DELETE CASCADE,
    URUN_ID         NUMBER          NOT NULL
                    CONSTRAINT FK_SATD_URUN REFERENCES URUNLER(URUN_ID) ON DELETE CASCADE,
    MIKTAR          NUMBER          NOT NULL
                    CONSTRAINT CHK_SATD_MIKTAR CHECK (MIKTAR > 0),
    BIRIM_FIYAT     NUMBER(10,2)    NOT NULL
                    CONSTRAINT CHK_SATD_FIYAT CHECK (BIRIM_FIYAT >= 0),
    INDIRIM         NUMBER(10,2)    DEFAULT 0
                    CONSTRAINT CHK_SATD_IND CHECK (INDIRIM >= 0)
);

-- =====================================================================
-- 28. ODEMELER
-- =====================================================================
CREATE TABLE ODEMELER (
    ODEME_ID        NUMBER          CONSTRAINT PK_ODEMELER PRIMARY KEY,
    SATIS_ID        NUMBER          NOT NULL
                    CONSTRAINT FK_OD_SATIS REFERENCES SATISLAR(SATIS_ID) ON DELETE CASCADE,
    YONTEM_ID       NUMBER          NOT NULL
                    CONSTRAINT FK_OD_YONTEM REFERENCES ODEME_YONTEMLERI(YONTEM_ID) ON DELETE CASCADE,
    TUTAR           NUMBER(10,2)    NOT NULL
                    CONSTRAINT CHK_OD_TUTAR CHECK (TUTAR > 0),
    ODEME_T         TIMESTAMP       DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================================
-- 29. KAMPANYALAR
-- =====================================================================
CREATE TABLE KAMPANYALAR (
    KAMPANYA_ID     NUMBER          CONSTRAINT PK_KAMPANYALAR PRIMARY KEY,
    KAMPANYA_ADI    VARCHAR2(100)   NOT NULL,
    ACIKLAMA        VARCHAR2(255),
    BASLANGIC_T     DATE            NOT NULL,
    BITIS_T         DATE            NOT NULL,
    INDIRIM_ORANI   NUMBER(5,2)
                    CONSTRAINT CHK_KAMP_ORAN CHECK (INDIRIM_ORANI BETWEEN 0 AND 100),
    URUN_ID         NUMBER
                    CONSTRAINT FK_KAMP_URUN REFERENCES URUNLER(URUN_ID) ON DELETE SET NULL,
    CONSTRAINT CHK_KAMP_TARIH CHECK (BITIS_T > BASLANGIC_T)
);

-- =====================================================================
-- 30. STOK_LOG (TrIgger log tablosu)
-- =====================================================================
CREATE TABLE STOK_LOG (
    LOG_ID          NUMBER          CONSTRAINT PK_STOK_LOG PRIMARY KEY,
    URUN_ID         NUMBER,
    ISLEM_TIPI      VARCHAR2(50),
    ESKI_MIKTAR     NUMBER,
    YENI_MIKTAR     NUMBER,
    ISLEM_T         TIMESTAMP       DEFAULT CURRENT_TIMESTAMP,
    ACIKLAMA        VARCHAR2(500)
);

COMMIT;
