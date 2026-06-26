const express = require('express');
const cors = require('cors');
require('dotenv').config();

const { executeQuery, oracledb } = require('./db');

const app = express();
const PORT = process.env.PORT || 3000;

app.use(cors());
app.use(express.json());

// -------------------------------------------------------------
// 1. ÜRÜNLER (GET, POST, PUT, DELETE)
// -------------------------------------------------------------

// Tüm aktif ilaç envanterini çeker (Kategori, Marka, Stok Miktarı ve Raf bilgileriyle)
app.get('/api/products', async (req, res) => {
    try {
        const sql = `
            SELECT u.URUN_ID AS "id",
                   u.URUN_ADI AS "name",
                   u.BARKOD AS "barcode",
                   u.KATEGORI_ID AS "categoryId",
                   k.KATEGORI_ADI AS "categoryName",
                   u.MARKA_ID AS "brandId",
                   m.MARKA_ADI AS "brandName",
                   u.BIRIM_FIYAT AS "price",
                   COALESCE(s.MIKTAR, 0) AS "qty",
                   COALESCE(r.RAF_KODU, 'Depo') AS "shelf",
                   'Kutu' AS "unit"
            FROM URUNLER u
            LEFT JOIN URUN_KATEGORILER k ON u.KATEGORI_ID = k.KATEGORI_ID
            LEFT JOIN URUN_MARKALAR m ON u.MARKA_ID = m.MARKA_ID
            LEFT JOIN STOK s ON u.URUN_ID = s.URUN_ID
            LEFT JOIN RAF_KONUMLARI r ON s.RAF_ID = r.RAF_ID
            WHERE u.AKTIF_MI = 1
            ORDER BY u.URUN_ID DESC
        `;
        const result = await executeQuery(sql);
        res.json(result.rows);
    } catch (err) {
        console.error("Products error:", err);
        res.status(500).json({ error: "İlaçlar getirilirken hata oluştu." });
    }
});

// Yeni İlaç Tanımlama ve Başlangıç Stoğu Ekleme
app.post('/api/products', async (req, res) => {
    const { name, barcode, categoryId, brandId, price, qty, shelf, desc } = req.body;
    let connection;
    try {
        connection = await oracledb.getConnection({
            user: process.env.DB_USER,
            password: process.env.DB_PASSWORD,
            connectString: process.env.DB_CONNECTION_STRING
        });

        // 1. Ürünü URUNLER tablosuna ekle
        const insertProductSql = `
            INSERT INTO URUNLER (URUN_ADI, KATEGORI_ID, MARKA_ID, BARKOD, BIRIM_FIYAT, RECETELI_MI, AKTIF_MI, ACIKLAMA)
            VALUES (:name, :categoryId, :brandId, :barcode, :price, 0, 1, :aciklama)
            RETURNING URUN_ID INTO :out_urun_id
        `;
        const productResult = await connection.execute(insertProductSql, {
            name,
            categoryId: parseInt(categoryId) || null,
            brandId: parseInt(brandId) || null,
            barcode,
            price: parseFloat(price) || 0,
            aciklama: desc || null,
            out_urun_id: { type: oracledb.NUMBER, dir: oracledb.BIND_OUT }
        });
        
        const urunId = productResult.outBinds.out_urun_id[0];

        // 2. Depo var mı kontrol et (varsayılan Depo 1'dir)
        let depoId = 1;
        const depoCheck = await connection.execute(`SELECT DEPO_ID FROM DEPOLAR WHERE DEPO_ID = 1`);
        if (depoCheck.rows.length === 0) {
            const firstDepo = await connection.execute(`SELECT MIN(DEPO_ID) AS "id" FROM DEPOLAR`);
            if (firstDepo.rows[0] && firstDepo.rows[0].id) {
                depoId = firstDepo.rows[0].id;
            } else {
                await connection.execute(`INSERT INTO DEPOLAR (DEPO_ID, DEPO_ADI, KONUM) VALUES (1, 'Ana Depo', 'Eczane Merkez')`);
                depoId = 1;
            }
        }

        // 3. Raf kodu var mı? Yoksa oluştur.
        let rafId = null;
        if (shelf) {
            const shelfResult = await connection.execute(
                `SELECT RAF_ID FROM RAF_KONUMLARI WHERE UPPER(RAF_KODU) = UPPER(:shelf)`,
                { shelf }
            );
            if (shelfResult.rows.length > 0) {
                rafId = shelfResult.rows[0].RAF_ID;
            } else {
                const insertShelfSql = `
                    INSERT INTO RAF_KONUMLARI (DEPO_ID, RAF_KODU, ACIKLAMA)
                    VALUES (:depoId, :shelf, :shelfDesc)
                    RETURNING RAF_ID INTO :out_raf_id
                `;
                const newShelf = await connection.execute(insertShelfSql, {
                    depoId,
                    shelf,
                    shelfDesc: shelf + ' Rafı',
                    out_raf_id: { type: oracledb.NUMBER, dir: oracledb.BIND_OUT }
                });
                rafId = newShelf.outBinds.out_raf_id[0];
            }
        }

        // 4. Stok tablosuna kaydı gir
        const insertStockSql = `
            INSERT INTO STOK (URUN_ID, DEPO_ID, RAF_ID, MIKTAR, MIN_STOK)
            VALUES (:urunId, :depoId, :rafId, :qty, 10)
        `;
        await connection.execute(insertStockSql, {
            urunId,
            depoId,
            rafId,
            qty: parseInt(qty) || 0
        });

        await connection.commit();
        res.status(201).json({ success: true, message: "İlaç ve stok başarıyla eklendi.", id: urunId });

    } catch (err) {
        console.error("Product insert error:", err);
        if (connection) {
            try { await connection.rollback(); } catch (rbErr) { console.error("Rollback error:", rbErr); }
        }
        res.status(500).json({ error: "Yeni ilaç eklenirken hata oluştu: " + err.message });
    } finally {
        if (connection) {
            try { await connection.close(); } catch (closeErr) { console.error("Close error:", closeErr); }
        }
    }
});

// İlaç Güncelleme (Fiyat, Stok ve Raf)
app.put('/api/products/:id', async (req, res) => {
    const id = parseInt(req.params.id);
    const { price, qty, shelf } = req.body;
    let connection;
    try {
        connection = await oracledb.getConnection({
            user: process.env.DB_USER,
            password: process.env.DB_PASSWORD,
            connectString: process.env.DB_CONNECTION_STRING
        });

        // 1. Ürün fiyatını güncelle
        await connection.execute(
            `UPDATE URUNLER SET BIRIM_FIYAT = :price WHERE URUN_ID = :id`,
            { price: parseFloat(price) || 0, id }
        );

        // 2. Raf kodu bul veya ekle
        let rafId = null;
        if (shelf) {
            const shelfResult = await connection.execute(
                `SELECT RAF_ID FROM RAF_KONUMLARI WHERE UPPER(RAF_KODU) = UPPER(:shelf)`,
                { shelf }
            );
            if (shelfResult.rows.length > 0) {
                rafId = shelfResult.rows[0].RAF_ID;
            } else {
                const insertShelfSql = `
                    INSERT INTO RAF_KONUMLARI (DEPO_ID, RAF_KODU, ACIKLAMA)
                    VALUES (1, :shelf, :shelfDesc)
                    RETURNING RAF_ID INTO :out_raf_id
                `;
                const newShelf = await connection.execute(insertShelfSql, {
                    shelf,
                    shelfDesc: shelf + ' Rafı',
                    out_raf_id: { type: oracledb.NUMBER, dir: oracledb.BIND_OUT }
                });
                rafId = newShelf.outBinds.out_raf_id[0];
            }
        }

        // 3. Stok miktarını ve rafı güncelle
        const stockResult = await connection.execute(
            `SELECT STOK_ID FROM STOK WHERE URUN_ID = :id AND DEPO_ID = 1`,
            { id }
        );
        if (stockResult.rows.length > 0) {
            await connection.execute(
                `UPDATE STOK SET MIKTAR = :qty, RAF_ID = :rafId WHERE URUN_ID = :id AND DEPO_ID = 1`,
                { qty: parseInt(qty) || 0, rafId, id }
            );
        } else {
            await connection.execute(
                `INSERT INTO STOK (URUN_ID, DEPO_ID, RAF_ID, MIKTAR) VALUES (:id, 1, :rafId, :qty)`,
                { id, rafId, qty: parseInt(qty) || 0 }
            );
        }

        await connection.commit();
        res.json({ success: true, message: "İlaç başarıyla güncellendi." });
    } catch (err) {
        console.error("Product update error:", err);
        if (connection) {
            try { await connection.rollback(); } catch (rbErr) { console.error("Rollback error:", rbErr); }
        }
        res.status(500).json({ error: "İlaç güncellenirken hata oluştu: " + err.message });
    } finally {
        if (connection) {
            try { await connection.close(); } catch (closeErr) { console.error("Close error:", closeErr); }
        }
    }
});

// İlaç Silme (hard delete - DB'den kaldırır)
app.delete('/api/products/:id', async (req, res) => {
    const id = parseInt(req.params.id);
    let connection;
    try {
        connection = await oracledb.getConnection({
            user: process.env.DB_USER,
            password: process.env.DB_PASSWORD,
            connectString: process.env.DB_CONNECTION_STRING
        });

        // 1. Recete detaylarindaki baglantilari kaldir
        await connection.execute(`DELETE FROM RECETE_DETAY WHERE URUN_ID = :id`, { id });

        // 2. Stok kayitlarini kaldir
        await connection.execute(`DELETE FROM STOK WHERE URUN_ID = :id`, { id });

        // 3. Satis detaylarini kaldir
        await connection.execute(`DELETE FROM SATIS_DETAY WHERE URUN_ID = :id`, { id });

        // 4. Stok hareketlerini kaldir
        await connection.execute(`DELETE FROM STOK_HAREKETLERI WHERE URUN_ID = :id`, { id });

        // 5. Urunu sil
        const result = await connection.execute(`DELETE FROM URUNLER WHERE URUN_ID = :id`, { id });

        await connection.commit();

        if (result.rowsAffected === 0) {
            return res.status(404).json({ success: false, error: "Ürün bulunamadı." });
        }
        res.json({ success: true, message: "İlaç veritabanından kalıcı olarak silindi." });
    } catch (err) {
        if (connection) { try { await connection.rollback(); } catch(e) {} }
        console.error("Product delete error:", err);
        res.status(500).json({ error: "İlaç silinirken hata oluştu: " + err.message });
    } finally {
        if (connection) { try { await connection.close(); } catch(e) {} }
    }
});

// -------------------------------------------------------------
// 2. HASTALAR (MÜŞTERİLER)
// -------------------------------------------------------------
app.get('/api/customers', async (req, res) => {
    try {
        const sql = `
            SELECT MUSTERI_ID AS "id",
                   AD AS "firstName",
                   SOYAD AS "lastName",
                   (AD || ' ' || SOYAD) AS "fullName",
                   TC_NO AS "tc",
                   TO_CHAR(DOGUM_TARIHI, 'YYYY-MM-DD') AS "dob",
                   CINSIYET AS "gender",
                   TO_CHAR(KAYIT_TARIHI, 'YYYY-MM-DD') AS "regDate"
            FROM MUSTERILER
            ORDER BY MUSTERI_ID ASC
        `;
        const result = await executeQuery(sql);
        res.json(result.rows);
    } catch (err) {
        console.error("Customers error:", err);
        res.status(500).json({ error: "Hastalar getirilirken hata oluştu." });
    }
});

// Yeni Hasta Ekleme
app.post('/api/customers', async (req, res) => {
    const { firstName, lastName, tc, dob, gender } = req.body;
    try {
        const sql = `
            INSERT INTO MUSTERILER (AD, SOYAD, TC_NO, DOGUM_TARIHI, CINSIYET)
            VALUES (:firstName, :lastName, :tc, TO_DATE(:dob, 'YYYY-MM-DD'), :gender)
        `;
        await executeQuery(sql, {
            firstName,
            lastName,
            tc,
            dob,
            gender
        });
        res.status(201).json({ success: true, message: "Hasta başarıyla kaydedildi." });
    } catch (err) {
        console.error("Customer add error:", err);
        res.status(500).json({ error: "Yeni hasta eklenirken hata oluştu: " + err.message });
    }
});

// -------------------------------------------------------------
// 3. REÇETELER (GET)
// -------------------------------------------------------------
app.get('/api/prescriptions', async (req, res) => {
    try {
        const sql = `
            SELECT r.RECETE_ID AS "id",
                   m.TC_NO AS "customerTc",
                   (m.AD || ' ' || m.SOYAD) AS "customerName",
                   COALESCE('Dr. ' || d.AD || ' ' || d.SOYAD || ' (' || d.UZMANLIK || ')', 'Bilinmeyen Hekim') AS "doctorName",
                   COALESCE(t.TANIM || ' (' || t.ICD_KODU || ')', 'Tanımsız Teşhis') AS "diagnosis",
                   r.PROTOKOL_NO AS "protocol",
                   r.DURUM AS "status",
                   TO_CHAR(r.DUZENLEME_T, 'YYYY-MM-DD') AS "date",
                   rd.URUN_ID AS "productId",
                   u.URUN_ADI AS "productName"
            FROM RECETELER r
            JOIN MUSTERILER m ON r.MUSTERI_ID = m.MUSTERI_ID
            LEFT JOIN DOKTORLAR d ON r.DOKTOR_ID = d.DOKTOR_ID
            LEFT JOIN TESHISLER t ON r.TESHIS_ID = t.TESHIS_ID
            LEFT JOIN RECETE_DETAY rd ON r.RECETE_ID = rd.RECETE_ID
            LEFT JOIN URUNLER u ON rd.URUN_ID = u.URUN_ID
            ORDER BY r.RECETE_ID DESC
        `;
        const result = await executeQuery(sql);

        const prescMap = {};
        result.rows.forEach(row => {
            const id = row.id;
            if (!prescMap[id]) {
                prescMap[id] = {
                    id: row.id,
                    customerTc: row.customerTc,
                    customerName: row.customerName,
                    doctorName: row.doctorName,
                    diagnosis: row.diagnosis,
                    protocol: row.protocol,
                    status: row.status === 'KARSILANDI' ? 'KARŞILANDI' : row.status,
                    date: row.date,
                    items: []
                };
            }
            if (row.productId) {
                prescMap[id].items.push({
                    productId: row.productId,
                    name: row.productName,
                    qty: 1
                });
            }
        });

        res.json(Object.values(prescMap));
    } catch (err) {
        console.error("Prescriptions error:", err);
        res.status(500).json({ error: "Reçeteler getirilirken hata oluştu." });
    }
});

app.post('/api/prescriptions', async (req, res) => {
    const { tc, doctorId, diagnosisId, protocol, items } = req.body;
    let connection;
    try {
        connection = await oracledb.getConnection({
            user: process.env.DB_USER,
            password: process.env.DB_PASSWORD,
            connectString: process.env.DB_CONNECTION_STRING
        });
        
        // Find customer ID by TC
        const custResult = await connection.execute(
            `SELECT MUSTERI_ID FROM MUSTERILER WHERE TC_NO = :tc`,
            [tc],
            { outFormat: oracledb.OUT_FORMAT_OBJECT }
        );
        
        if (custResult.rows.length === 0) {
            return res.status(404).json({ success: false, error: "Hasta bulunamadı" });
        }
        
        const musteriId = custResult.rows[0].MUSTERI_ID;

        // Insert Recipe
        const prescResult = await connection.execute(
            `INSERT INTO RECETELER (MUSTERI_ID, DOKTOR_ID, TESHIS_ID, DUZENLEME_T, PROTOKOL_NO, DURUM) 
             VALUES (:1, :2, :3, CURRENT_TIMESTAMP, :4, 'BEKLEMEDE')
             RETURNING RECETE_ID INTO :5`,
            [musteriId, doctorId, diagnosisId, protocol, { type: oracledb.NUMBER, dir: oracledb.BIND_OUT }],
            { autoCommit: false }
        );

        const receteId = prescResult.outBinds[0][0];

        // Insert Recipe Items
        if (items && items.length > 0) {
            for (let item of items) {
                await connection.execute(
                    `INSERT INTO RECETE_DETAY (RECETE_ID, URUN_ID, DOZAJ_TALIMAT) VALUES (:1, :2, :3)`,
                    [receteId, item.productId, item.instructions || 'Günde 1 kez']
                );
            }
        }

        await connection.commit();
        res.json({ success: true, id: receteId });

    } catch (err) {
        if (connection) await connection.rollback();
        console.error("Prescription Save error:", err);
        res.status(500).json({ success: false, error: err.message });
    } finally {
        if (connection) await connection.close();
    }
});

app.get('/api/doctors', async (req, res) => {
    try {
        const result = await executeQuery(`SELECT DOKTOR_ID AS "id", AD || ' ' || SOYAD || ' (' || UZMANLIK || ')' AS "name" FROM DOKTORLAR`);
        res.json(result.rows);
    } catch (err) {
        res.status(500).json({ error: "Doktorlar getirilirken hata" });
    }
});

app.get('/api/diagnoses', async (req, res) => {
    try {
        const result = await executeQuery(`SELECT TESHIS_ID AS "id", TANIM || ' (' || ICD_KODU || ')' AS "name" FROM TESHISLER`);
        res.json(result.rows);
    } catch (err) {
        res.status(500).json({ error: "Teşhisler getirilirken hata" });
    }
});

// -------------------------------------------------------------
// 4. SATIŞLAR (GET & POST)
// -------------------------------------------------------------

// Satış geçmişini getirir
app.get('/api/sales', async (req, res) => {
    try {
        const sql = `
            SELECT s.SATIS_ID AS "id",
                   s.MUSTERI_ID AS "customerId",
                   TO_CHAR(s.SATIS_TARIHI, 'YYYY-MM-DD') AS "date",
                   s.TOPLAM_TUTAR AS "total",
                   s.INDIRIM_TUTARI AS "discount",
                   s.NET_TUTAR AS "net",
                   COALESCE(oy.YONTEM_ADI, 'Nakit') AS "method",
                   r.PROTOKOL_NO AS "protocol"
            FROM SATISLAR s
            LEFT JOIN ODEMELER o ON s.SATIS_ID = o.SATIS_ID
            LEFT JOIN ODEME_YONTEMLERI oy ON o.YONTEM_ID = oy.YONTEM_ID
            LEFT JOIN RECETELER r ON s.RECETE_ID = r.RECETE_ID
            ORDER BY s.SATIS_ID DESC
        `;
        const result = await executeQuery(sql);
        res.json(result.rows);
    } catch (err) {
        console.error("Sales error:", err);
        res.status(500).json({ error: "Satışlar listelenirken hata oluştu." });
    }
});

// Satış yapma ve Oracle DB'ye kaydetme
app.post('/api/sales', async (req, res) => {
    const { cart, subtotal, discount, total, paymentMethod, protocol } = req.body;
    let connection;

    try {
        connection = await oracledb.getConnection({
            user: process.env.DB_USER,
            password: process.env.DB_PASSWORD,
            connectString: process.env.DB_CONNECTION_STRING
        });

        // 1. Protokol no varsa Reçete ID'sini sorgulayalım
        let receteId = null;
        if (protocol) {
            const receteResult = await connection.execute(
                `SELECT RECETE_ID FROM RECETELER WHERE UPPER(PROTOKOL_NO) = UPPER(:protocol)`,
                { protocol }
            );
            if (receteResult.rows.length > 0) {
                receteId = receteResult.rows[0].RECETE_ID;
            }
        }

        // 2. Ödeme Yöntemi ID'sini bulalım (Nakit: 1, Kredi KartI: 2, Mobil: 3)
        let yontemId = 1;
        const methodQuery = await connection.execute(
            `SELECT YONTEM_ID FROM ODEME_YONTEMLERI WHERE UPPER(YONTEM_ADI) LIKE UPPER(:method)`,
            { method: `%${paymentMethod}%` }
        );
        if (methodQuery.rows.length > 0) {
            yontemId = methodQuery.rows[0].YONTEM_ID;
        }

        // 3. SATISLAR tablosuna ekle
        // MUSTERI_ID = 1 (Simüle hasta), KULLANICI_ID = 1 (Simüle eczacı)
        const insertSaleSql = `
            INSERT INTO SATISLAR (MUSTERI_ID, KULLANICI_ID, RECETE_ID, TOPLAM_TUTAR, INDIRIM_TUTARI, NET_TUTAR)
            VALUES (1, 1, :receteId, :totalPrice, :discountVal, :netPrice)
            RETURNING SATIS_ID INTO :out_satis_id
        `;
        const saleResult = await connection.execute(insertSaleSql, {
            receteId,
            totalPrice: parseFloat(subtotal) || 0,
            discountVal: parseFloat(discount) || 0,
            netPrice: parseFloat(total) || 0,
            out_satis_id: { type: oracledb.NUMBER, dir: oracledb.BIND_OUT }
        });
        const satisId = saleResult.outBinds.out_satis_id[0];

        // 4. Sepetteki her ürün için SATIS_DETAY tablosuna ekleme yap
        // Veritabanındaki 'TRG_SATIS_STOK_DUSY' trigger'ı otomatik olarak stokları düşecek,
        // stok hareketlerini loglayacak ve STOK_LOG'a yazacaktır!
        const insertDetaySql = `
            INSERT INTO SATIS_DETAY (SATIS_ID, URUN_ID, MIKTAR, BIRIM_FIYAT, INDIRIM)
            VALUES (:satisId, :urunId, :miktar, :birimFiyat, 0)
        `;

        for (const item of cart) {
            await connection.execute(insertDetaySql, {
                satisId,
                urunId: parseInt(item.id),
                miktar: parseInt(item.qty),
                birimFiyat: parseFloat(item.price)
            });
        }

        // 5. ODEMELER tablosuna ödeme kaydı ekle
        const insertOdemeSql = `
            INSERT INTO ODEMELER (SATIS_ID, YONTEM_ID, TUTAR)
            VALUES (:satisId, :yontemId, :tutar)
        `;
        await connection.execute(insertOdemeSql, {
            satisId,
            yontemId,
            tutar: parseFloat(total)
        });

        await connection.commit();
        res.status(201).json({ success: true, message: "Satış başarıyla tamamlandı.", id: satisId });

    } catch (err) {
        console.error("Sale transaction error:", err);
        if (connection) {
            try { await connection.rollback(); } catch (rbErr) { console.error("Rollback error:", rbErr); }
        }
        res.status(500).json({ error: "Satış gerçekleştirilirken hata oluştu: " + err.message });
    } finally {
        if (connection) {
            try { await connection.close(); } catch (closeErr) { console.error("Close error:", closeErr); }
        }
    }
});

// -------------------------------------------------------------
// 5. ALERTLER / STOK LOGLARI (GET)
// -------------------------------------------------------------
app.get('/api/alerts', async (req, res) => {
    try {
        // Son 10 stok log kaydını bildirim uyarısı olarak çeker
        const sql = `
            SELECT LOG_ID AS "id",
                   URUN_ID AS "productId",
                   ISLEM_TIPI AS "type",
                   ACIKLAMA AS "message",
                   TO_CHAR(ISLEM_T, 'YYYY-MM-DD HH24:MI') AS "date"
            FROM STOK_LOG
            ORDER BY LOG_ID DESC
        `;
        const result = await executeQuery(sql);

        const alerts = result.rows.map(row => {
            let alertType = 'info';
            if (row.type.includes('SATIS_CIKIS')) alertType = 'warning';
            if (row.type.includes('KRITIK')) alertType = 'danger';
            
            return {
                type: alertType,
                message: row.message,
                date: row.date
            };
        });

        res.json(alerts);
    } catch (err) {
        console.error("Alerts error:", err);
        res.status(500).json({ error: "Bildirimler alınırken hata oluştu." });
    }
});

// -------------------------------------------------------------
// 6. ECZANE İÇİ NOTLAR (TO-DO LIST)
// -------------------------------------------------------------

app.get('/api/notes', async (req, res) => {
    try {
        const sql = `
            SELECT N.NOT_ID AS "id",
                   N.NOT_METNI AS "text",
                   N.TAMAMLANDI_MI AS "completed",
                   TO_CHAR(N.OLUSTURMA_T, 'YYYY-MM-DD HH24:MI') AS "date",
                   K.KULLANICI_ADI AS "username",
                   K.AD || ' ' || K.SOYAD AS "userFullName"
            FROM ECZANE_NOTLAR N
            LEFT JOIN KULLANICILAR K ON N.KULLANICI_ID = K.KULLANICI_ID
            ORDER BY N.OLUSTURMA_T DESC
        `;
        const result = await executeQuery(sql);
        
        const notes = result.rows.map(r => ({
            ...r,
            completed: r.completed === 1
        }));
        
        res.json(notes);
    } catch (err) {
        console.error("GET notes error:", err);
        res.status(500).json({ error: "Notlar alınırken hata oluştu." });
    }
});

app.post('/api/notes', async (req, res) => {
    const { text, userId } = req.body;
    let connection;
    try {
        connection = await oracledb.getConnection({
            user: process.env.DB_USER,
            password: process.env.DB_PASSWORD,
            connectString: process.env.DB_CONNECTION_STRING
        });

        const sql = `
            INSERT INTO ECZANE_NOTLAR (NOT_ID, KULLANICI_ID, NOT_METNI, TAMAMLANDI_MI)
            VALUES (SEQ_ECZANE_NOTLAR.NEXTVAL, :userId, :text, 0)
            RETURNING NOT_ID INTO :out_not_id
        `;
        const result = await connection.execute(sql, {
            userId: parseInt(userId) || null,
            text,
            out_not_id: { type: oracledb.NUMBER, dir: oracledb.BIND_OUT }
        });
        
        await connection.commit();
        const newId = result.outBinds.out_not_id[0];
        
        res.status(201).json({ success: true, id: newId });
    } catch (err) {
        if(connection) try { await connection.rollback(); } catch(e){}
        console.error("POST notes error:", err);
        res.status(500).json({ error: "Not eklenirken hata: " + err.message });
    } finally {
        if(connection) try { await connection.close(); } catch(e){}
    }
});

app.put('/api/notes/:id', async (req, res) => {
    const id = parseInt(req.params.id);
    const { completed } = req.body;
    try {
        await executeQuery(
            `UPDATE ECZANE_NOTLAR SET TAMAMLANDI_MI = :completed WHERE NOT_ID = :id`,
            { completed: completed ? 1 : 0, id }
        );
        res.json({ success: true });
    } catch (err) {
        console.error("PUT notes error:", err);
        res.status(500).json({ error: "Not güncellenirken hata: " + err.message });
    }
});

app.delete('/api/notes/:id', async (req, res) => {
    const id = parseInt(req.params.id);
    try {
        await executeQuery(`DELETE FROM ECZANE_NOTLAR WHERE NOT_ID = :id`, { id });
        res.json({ success: true });
    } catch (err) {
        console.error("DELETE notes error:", err);
        res.status(500).json({ error: "Not silinirken hata: " + err.message });
    }
});

app.listen(PORT, () => {
    console.log(`Backend server http://localhost:${PORT} üzerinde çalışıyor.`);
});
