DECLARE
    v_satin_alma_id1 NUMBER;
    v_satin_alma_id2 NUMBER;
    v_tedarikci_id1 NUMBER;
    v_tedarikci_id2 NUMBER;
    v_kullanici_id NUMBER;
    v_urun_id1 NUMBER;
    v_urun_id2 NUMBER;
BEGIN
    -- Get valid IDs
    SELECT MIN(TEDARIKCI_ID) INTO v_tedarikci_id1 FROM TEDARIKCILER;
    SELECT MAX(TEDARIKCI_ID) INTO v_tedarikci_id2 FROM TEDARIKCILER;
    SELECT MIN(KULLANICI_ID) INTO v_kullanici_id FROM KULLANICILAR;
    SELECT MIN(URUN_ID) INTO v_urun_id1 FROM URUNLER;
    SELECT MAX(URUN_ID) INTO v_urun_id2 FROM URUNLER;

    -- Insert 1st Purchase
    INSERT INTO SATIN_ALMALAR (TEDARIKCI_ID, KULLANICI_ID, TOPLAM_TUTAR, DURUM)
    VALUES (v_tedarikci_id1, v_kullanici_id, 1500.50, 'TAMAMLANDI')
    RETURNING SATIN_ALMA_ID INTO v_satin_alma_id1;

    -- Insert details for 1st Purchase
    INSERT INTO SATIN_ALMA_DETAY (SATIN_ALMA_ID, URUN_ID, MIKTAR, BIRIM_FIYAT)
    VALUES (v_satin_alma_id1, v_urun_id1, 50, 25.50);

    INSERT INTO SATIN_ALMA_DETAY (SATIN_ALMA_ID, URUN_ID, MIKTAR, BIRIM_FIYAT)
    VALUES (v_satin_alma_id1, v_urun_id2, 20, 11.25);

    -- Insert 2nd Purchase
    INSERT INTO SATIN_ALMALAR (TEDARIKCI_ID, KULLANICI_ID, TOPLAM_TUTAR, DURUM)
    VALUES (v_tedarikci_id2, v_kullanici_id, 800.00, 'BEKLEMEDE')
    RETURNING SATIN_ALMA_ID INTO v_satin_alma_id2;

    -- Insert details for 2nd Purchase
    INSERT INTO SATIN_ALMA_DETAY (SATIN_ALMA_ID, URUN_ID, MIKTAR, BIRIM_FIYAT)
    VALUES (v_satin_alma_id2, v_urun_id1, 30, 26.66);

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Successfully inserted sample data into SATIN_ALMALAR and SATIN_ALMA_DETAY.');
END;
/
EXIT;
