DECLARE
    v_max NUMBER;
    v_curr NUMBER;
    v_diff NUMBER;
    v_dummy NUMBER;
    PROCEDURE fix_seq(p_seq VARCHAR2, p_max NUMBER) IS
        v_c NUMBER;
        v_d NUMBER;
        v_df NUMBER;
    BEGIN
        EXECUTE IMMEDIATE 'SELECT ' || p_seq || '.NEXTVAL FROM DUAL' INTO v_c;
        v_df := p_max - v_c;
        IF v_df > 0 THEN
            EXECUTE IMMEDIATE 'ALTER SEQUENCE ' || p_seq || ' INCREMENT BY ' || v_df;
            EXECUTE IMMEDIATE 'SELECT ' || p_seq || '.NEXTVAL FROM DUAL' INTO v_d;
            EXECUTE IMMEDIATE 'ALTER SEQUENCE ' || p_seq || ' INCREMENT BY 1';
        END IF;
    END;
BEGIN
    SELECT NVL(MAX(MUSTERI_ID), 0) INTO v_max FROM MUSTERILER;
    fix_seq('SEQ_MUSTERILER', v_max);

    SELECT NVL(MAX(URUN_ID), 0) INTO v_max FROM URUNLER;
    fix_seq('SEQ_URUNLER', v_max);

    SELECT NVL(MAX(RECETE_ID), 0) INTO v_max FROM RECETELER;
    fix_seq('SEQ_RECETELER', v_max);

    SELECT NVL(MAX(SATIS_ID), 0) INTO v_max FROM SATISLAR;
    fix_seq('SEQ_SATISLAR', v_max);

    SELECT NVL(MAX(DOKTOR_ID), 0) INTO v_max FROM DOKTORLAR;
    fix_seq('SEQ_DOKTORLAR', v_max);

    SELECT NVL(MAX(TESHIS_ID), 0) INTO v_max FROM TESHISLER;
    fix_seq('SEQ_TESHISLER', v_max);

    SELECT NVL(MAX(KATEGORI_ID), 0) INTO v_max FROM URUN_KATEGORILER;
    fix_seq('SEQ_URUN_KATEGORILER', v_max);

    SELECT NVL(MAX(MARKA_ID), 0) INTO v_max FROM URUN_MARKALAR;
    fix_seq('SEQ_URUN_MARKALAR', v_max);

    SELECT NVL(MAX(STOK_ID), 0) INTO v_max FROM STOK;
    fix_seq('SEQ_STOK', v_max);

    SELECT NVL(MAX(DEPO_ID), 0) INTO v_max FROM DEPOLAR;
    fix_seq('SEQ_DEPOLAR', v_max);

    SELECT NVL(MAX(RAF_ID), 0) INTO v_max FROM RAF_KONUMLARI;
    fix_seq('SEQ_RAF_KONUMLARI', v_max);

    SELECT NVL(MAX(KULLANICI_ID), 0) INTO v_max FROM KULLANICILAR;
    fix_seq('SEQ_KULLANICILAR', v_max);

    SELECT NVL(MAX(ODEME_ID), 0) INTO v_max FROM ODEMELER;
    fix_seq('SEQ_ODEMELER', v_max);

    SELECT NVL(MAX(DETAY_ID), 0) INTO v_max FROM SATIS_DETAY;
    fix_seq('SEQ_SATIS_DETAY', v_max);

    SELECT NVL(MAX(RECETE_DETAY_ID), 0) INTO v_max FROM RECETE_DETAY;
    fix_seq('SEQ_RECETE_DETAY', v_max);

    DBMS_OUTPUT.PUT_LINE('Tum sequenceler basariyla duzeltildi!');
END;
/
EXIT;
