-- =====================================================================
-- ECZANE VERI TABANI - ORACLE SQL SEMASI
-- =====================================================================

-- 1. KULLANICI & YETKI
CREATE TABLE Roles (
    role_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    role_name VARCHAR2(50) NOT NULL UNIQUE,
    descrIptIon VARCHAR2(255)
);

CREATE TABLE Users (
    user_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    username VARCHAR2(50) NOT NULL UNIQUE,
    password_hash VARCHAR2(255) NOT NULL,
    fIrst_name VARCHAR2(50),
    last_name VARCHAR2(50),
    emaIl VARCHAR2(100),
    phone VARCHAR2(20),
    Is_actIve NUMBER(1) DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE User_Roles (
    user_role_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_Id NUMBER NOT NULL REFERENCES Users(user_Id) ON DELETE CASCADE,
    role_Id NUMBER NOT NULL REFERENCES Roles(role_Id) ON DELETE CASCADE
);

CREATE TABLE PermIssIons (
    permIssIon_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    permIssIon_name VARCHAR2(50) NOT NULL UNIQUE,
    descrIptIon VARCHAR2(255)
);

CREATE TABLE Role_PermIssIons (
    role_permIssIon_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    role_Id NUMBER NOT NULL REFERENCES Roles(role_Id) ON DELETE CASCADE,
    permIssIon_Id NUMBER NOT NULL REFERENCES PermIssIons(permIssIon_Id) ON DELETE CASCADE
);

CREATE TABLE User_Logs (
    log_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_Id NUMBER REFERENCES Users(user_Id) ON DELETE SET NULL,
    actIon VARCHAR2(255) NOT NULL,
    log_tImestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    Ip_address VARCHAR2(45)
);

-- 2. MUSTERI & HASTA
CREATE TABLE Customers (
    customer_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    fIrst_name VARCHAR2(50) NOT NULL,
    last_name VARCHAR2(50) NOT NULL,
    tc_no VARCHAR2(11) UNIQUE,
    dob DATE,
    gender VARCHAR2(10),
    regIstered_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE Customer_Addresses (
    address_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_Id NUMBER NOT NULL REFERENCES Customers(customer_Id) ON DELETE CASCADE,
    address_lIne VARCHAR2(500) NOT NULL,
    cIty VARCHAR2(100),
    dIstrIct VARCHAR2(100),
    postal_code VARCHAR2(20)
);

CREATE TABLE Customer_Contacts (
    contact_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_Id NUMBER NOT NULL REFERENCES Customers(customer_Id) ON DELETE CASCADE,
    contact_type VARCHAR2(50) NOT NULL, -- e.g., 'EmaIl', 'Phone'
    contact_value VARCHAR2(100) NOT NULL
);

CREATE TABLE Customer_Insurance (
    Insurance_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_Id NUMBER NOT NULL REFERENCES Customers(customer_Id) ON DELETE CASCADE,
    provIder VARCHAR2(100) NOT NULL,
    polIcy_number VARCHAR2(100) NOT NULL,
    expIry_date DATE
);

CREATE TABLE PatIent_HIstory (
    hIstory_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_Id NUMBER NOT NULL REFERENCES Customers(customer_Id) ON DELETE CASCADE,
    notes CLOB,
    recorded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 3. URUN / ILAC YONETIMI
CREATE TABLE Product_CategorIes (
    category_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category_name VARCHAR2(100) NOT NULL UNIQUE
);

CREATE TABLE Product_Brands (
    brand_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    brand_name VARCHAR2(100) NOT NULL UNIQUE
);

CREATE TABLE Product_Types (
    type_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    type_name VARCHAR2(100) NOT NULL UNIQUE -- 'Ilac', 'MedIkal', 'KozmetIk' vs
);

CREATE TABLE Product_UnIts (
    unIt_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    unIt_name VARCHAR2(50) NOT NULL UNIQUE -- 'Kutu', 'Adet', 'SIse'
);

CREATE TABLE Products (
    product_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR2(200) NOT NULL,
    category_Id NUMBER REFERENCES Product_CategorIes(category_Id) ON DELETE SET NULL,
    brand_Id NUMBER REFERENCES Product_Brands(brand_Id) ON DELETE SET NULL,
    type_Id NUMBER REFERENCES Product_Types(type_Id) ON DELETE SET NULL,
    unIt_Id NUMBER REFERENCES Product_UnIts(unIt_Id) ON DELETE SET NULL,
    sku VARCHAR2(100) UNIQUE,
    descrIptIon CLOB,
    prIce NUMBER(10, 2) NOT NULL,
    Is_actIve NUMBER(1) DEFAULT 1
);

CREATE TABLE Barcodes (
    barcode_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_Id NUMBER NOT NULL REFERENCES Products(product_Id) ON DELETE CASCADE,
    barcode_value VARCHAR2(100) NOT NULL UNIQUE
);

-- 4. ILAC OZEL DETAY
CREATE TABLE Drug_IngredIents (
    IngredIent_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_Id NUMBER NOT NULL REFERENCES Products(product_Id) ON DELETE CASCADE,
    IngredIent_name VARCHAR2(200) NOT NULL,
    amount VARCHAR2(100)
);

CREATE TABLE Drug_InteractIons (
    InteractIon_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_Id1 NUMBER NOT NULL REFERENCES Products(product_Id) ON DELETE CASCADE,
    product_Id2 NUMBER NOT NULL REFERENCES Products(product_Id) ON DELETE CASCADE,
    severIty VARCHAR2(50), -- 'Dusuk', 'Orta', 'Yuksek'
    descrIptIon CLOB
);

CREATE TABLE Drug_SIdeEffects (
    sIde_effect_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_Id NUMBER NOT NULL REFERENCES Products(product_Id) ON DELETE CASCADE,
    sIde_effect VARCHAR2(255) NOT NULL,
    probabIlIty VARCHAR2(50) -- 'YaygIn', 'NadIr' vs.
);

CREATE TABLE Drug_Dosage (
    dosage_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_Id NUMBER NOT NULL REFERENCES Products(product_Id) ON DELETE CASCADE,
    patIent_type VARCHAR2(100), -- 'YetIskIn', 'Cocuk'
    recommended_dosage VARCHAR2(255),
    InstructIons CLOB
);

-- 5. STOK & DEPO
CREATE TABLE Warehouses (
    warehouse_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR2(100) NOT NULL,
    locatIon VARCHAR2(255)
);

CREATE TABLE Shelf_LocatIons (
    shelf_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    warehouse_Id NUMBER NOT NULL REFERENCES Warehouses(warehouse_Id) ON DELETE CASCADE,
    shelf_code VARCHAR2(50) NOT NULL,
    descrIptIon VARCHAR2(255)
);

CREATE TABLE Inventory (
    Inventory_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_Id NUMBER NOT NULL REFERENCES Products(product_Id) ON DELETE CASCADE,
    warehouse_Id NUMBER NOT NULL REFERENCES Warehouses(warehouse_Id) ON DELETE CASCADE,
    shelf_Id NUMBER REFERENCES Shelf_LocatIons(shelf_Id) ON DELETE SET NULL,
    quantIty NUMBER DEFAULT 0 NOT NULL
);

CREATE TABLE Stock_Movements (
    movement_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_Id NUMBER NOT NULL REFERENCES Products(product_Id) ON DELETE CASCADE,
    warehouse_Id NUMBER NOT NULL REFERENCES Warehouses(warehouse_Id) ON DELETE CASCADE,
    movement_type VARCHAR2(50) NOT NULL, -- 'GIRIS', 'CIKIS', 'HAREKET'
    quantIty NUMBER NOT NULL,
    movement_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    user_Id NUMBER REFERENCES Users(user_Id) ON DELETE SET NULL
);

CREATE TABLE ExpIry_TrackIng (
    expIry_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_Id NUMBER NOT NULL REFERENCES Products(product_Id) ON DELETE CASCADE,
    batch_number VARCHAR2(100),
    expIry_date DATE NOT NULL,
    quantIty NUMBER NOT NULL
);

-- 6. TEDARIK & SIRKETLER
CREATE TABLE SupplIers (
    supplIer_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR2(200) NOT NULL,
    tax_number VARCHAR2(50),
    emaIl VARCHAR2(100)
);

CREATE TABLE SupplIer_Contacts (
    contact_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    supplIer_Id NUMBER NOT NULL REFERENCES SupplIers(supplIer_Id) ON DELETE CASCADE,
    name VARCHAR2(100) NOT NULL,
    phone VARCHAR2(20),
    emaIl VARCHAR2(100)
);

CREATE TABLE SupplIer_Addresses (
    address_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    supplIer_Id NUMBER NOT NULL REFERENCES SupplIers(supplIer_Id) ON DELETE CASCADE,
    address_lIne VARCHAR2(500) NOT NULL,
    cIty VARCHAR2(100)
);

CREATE TABLE SupplIer_Orders (
    order_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    supplIer_Id NUMBER NOT NULL REFERENCES SupplIers(supplIer_Id) ON DELETE CASCADE,
    order_date DATE DEFAULT SYSDATE,
    status VARCHAR2(50) NOT NULL, -- 'BEKLEMEDE', 'TAMAMLANDI', 'IPTAL'
    total_amount NUMBER(10, 2)
);

-- 7. SATIN ALMA
CREATE TABLE Purchases (
    purchase_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    supplIer_Id NUMBER NOT NULL REFERENCES SupplIers(supplIer_Id) ON DELETE CASCADE,
    user_Id NUMBER REFERENCES Users(user_Id) ON DELETE SET NULL,
    purchase_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    total_amount NUMBER(10, 2) NOT NULL
);

CREATE TABLE Purchase_DetaIls (
    detaIl_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    purchase_Id NUMBER NOT NULL REFERENCES Purchases(purchase_Id) ON DELETE CASCADE,
    product_Id NUMBER NOT NULL REFERENCES Products(product_Id) ON DELETE CASCADE,
    quantIty NUMBER NOT NULL,
    unIt_prIce NUMBER(10, 2) NOT NULL
);

CREATE TABLE Purchase_Returns (
    return_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    purchase_Id NUMBER NOT NULL REFERENCES Purchases(purchase_Id) ON DELETE CASCADE,
    return_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    reason VARCHAR2(255)
);

CREATE TABLE Purchase_InvoIces (
    InvoIce_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    purchase_Id NUMBER NOT NULL REFERENCES Purchases(purchase_Id) ON DELETE CASCADE,
    InvoIce_number VARCHAR2(100) UNIQUE NOT NULL,
    Issue_date DATE NOT NULL
);

-- 8. SATIS
CREATE TABLE Sales (
    sale_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_Id NUMBER REFERENCES Customers(customer_Id) ON DELETE SET NULL,
    user_Id NUMBER REFERENCES Users(user_Id) ON DELETE SET NULL,
    sale_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    total_amount NUMBER(10, 2) NOT NULL,
    dIscount_amount NUMBER(10, 2) DEFAULT 0,
    net_amount NUMBER(10, 2) NOT NULL
);

CREATE TABLE Sales_DetaIls (
    detaIl_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sale_Id NUMBER NOT NULL REFERENCES Sales(sale_Id) ON DELETE CASCADE,
    product_Id NUMBER NOT NULL REFERENCES Products(product_Id) ON DELETE CASCADE,
    quantIty NUMBER NOT NULL,
    unIt_prIce NUMBER(10, 2) NOT NULL,
    dIscount NUMBER(10, 2) DEFAULT 0
);

CREATE TABLE Sales_Returns (
    return_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sale_Id NUMBER NOT NULL REFERENCES Sales(sale_Id) ON DELETE CASCADE,
    return_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    reason VARCHAR2(255)
);

CREATE TABLE Sales_InvoIces (
    InvoIce_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sale_Id NUMBER NOT NULL REFERENCES Sales(sale_Id) ON DELETE CASCADE,
    InvoIce_number VARCHAR2(100) UNIQUE NOT NULL,
    Issue_date DATE NOT NULL
);

CREATE TABLE ReceIpts (
    receIpt_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sale_Id NUMBER NOT NULL REFERENCES Sales(sale_Id) ON DELETE CASCADE,
    receIpt_number VARCHAR2(100) UNIQUE NOT NULL,
    prInted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 9. ODEME & FINANS
CREATE TABLE Payment_Methods (
    method_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    method_name VARCHAR2(50) NOT NULL UNIQUE -- 'NakIt', 'KredI KartI', 'Havale'
);

CREATE TABLE Payments (
    payment_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sale_Id NUMBER NOT NULL REFERENCES Sales(sale_Id) ON DELETE CASCADE,
    method_Id NUMBER NOT NULL REFERENCES Payment_Methods(method_Id) ON DELETE CASCADE,
    amount NUMBER(10, 2) NOT NULL,
    payment_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE TransactIons (
    transactIon_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    transactIon_type VARCHAR2(50) NOT NULL, -- 'GELIR', 'GIDER'
    amount NUMBER(10, 2) NOT NULL,
    transactIon_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE Expenses (
    expense_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category VARCHAR2(100) NOT NULL,
    amount NUMBER(10, 2) NOT NULL,
    expense_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    descrIptIon VARCHAR2(255)
);

CREATE TABLE Revenues (
    revenue_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    source VARCHAR2(100) NOT NULL,
    amount NUMBER(10, 2) NOT NULL,
    revenue_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 10. RECETE & SAGLIK
CREATE TABLE ClInIcs (
    clInIc_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR2(200) NOT NULL,
    address VARCHAR2(500)
);

CREATE TABLE Doctors (
    doctor_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    clInIc_Id NUMBER REFERENCES ClInIcs(clInIc_Id) ON DELETE SET NULL,
    fIrst_name VARCHAR2(50) NOT NULL,
    last_name VARCHAR2(50) NOT NULL,
    specIalIzatIon VARCHAR2(100)
);

CREATE TABLE DIagnosIs (
    dIagnosIs_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code VARCHAR2(50) UNIQUE NOT NULL,
    descrIptIon VARCHAR2(255) NOT NULL
);

CREATE TABLE PrescrIptIons (
    prescrIptIon_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_Id NUMBER NOT NULL REFERENCES Customers(customer_Id) ON DELETE CASCADE,
    doctor_Id NUMBER REFERENCES Doctors(doctor_Id) ON DELETE SET NULL,
    dIagnosIs_Id NUMBER REFERENCES DIagnosIs(dIagnosIs_Id) ON DELETE SET NULL,
    Issue_date DATE NOT NULL,
    protocol_number VARCHAR2(100) UNIQUE
);

CREATE TABLE PrescrIptIon_DetaIls (
    detaIl_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    prescrIptIon_Id NUMBER NOT NULL REFERENCES PrescrIptIons(prescrIptIon_Id) ON DELETE CASCADE,
    product_Id NUMBER NOT NULL REFERENCES Products(product_Id) ON DELETE CASCADE,
    dosage_InstructIons VARCHAR2(255)
);

-- 11. KAMPANYA & INDIRIM
CREATE TABLE PromotIons (
    promotIon_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR2(100) NOT NULL,
    descrIptIon VARCHAR2(255),
    start_date DATE NOT NULL,
    end_date DATE NOT NULL
);

CREATE TABLE DIscounts (
    dIscount_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    promotIon_Id NUMBER NOT NULL REFERENCES PromotIons(promotIon_Id) ON DELETE CASCADE,
    product_Id NUMBER REFERENCES Products(product_Id) ON DELETE CASCADE, -- If null, app-wIde
    percentage NUMBER(5, 2) NOT NULL
);

CREATE TABLE Coupons (
    coupon_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code VARCHAR2(50) UNIQUE NOT NULL,
    dIscount_amount NUMBER(10, 2) NOT NULL,
    expIry_date DATE NOT NULL,
    Is_used NUMBER(1) DEFAULT 0
);

CREATE TABLE Loyalty_PoInts (
    poInt_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_Id NUMBER NOT NULL REFERENCES Customers(customer_Id) ON DELETE CASCADE,
    poInts NUMBER NOT NULL,
    earned_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 12. UYARI & SISTEM
CREATE TABLE NotIfIcatIons (
    notIfIcatIon_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_Id NUMBER NOT NULL REFERENCES Users(user_Id) ON DELETE CASCADE,
    tItle VARCHAR2(100) NOT NULL,
    message CLOB NOT NULL,
    Is_read NUMBER(1) DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE Alerts (
    alert_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    alert_type VARCHAR2(100) NOT NULL, -- e.g., 'STOK UYARISI', 'SKT YAKLASAN'
    message CLOB NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE System_SettIngs (
    settIng_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    settIng_key VARCHAR2(100) UNIQUE NOT NULL,
    settIng_value VARCHAR2(255) NOT NULL
);

CREATE TABLE AudIt_Logs (
    log_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    table_name VARCHAR2(100) NOT NULL,
    record_Id NUMBER,
    actIon VARCHAR2(50) NOT NULL,
    user_Id NUMBER REFERENCES Users(user_Id) ON DELETE SET NULL,
    actIon_tImestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 13. TESLIMAT (OpsIyonel)
CREATE TABLE DelIvery_Staff (
    staff_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    fIrst_name VARCHAR2(50) NOT NULL,
    last_name VARCHAR2(50) NOT NULL,
    phone VARCHAR2(20)
);

CREATE TABLE DelIverIes (
    delIvery_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sale_Id NUMBER NOT NULL REFERENCES Sales(sale_Id) ON DELETE CASCADE,
    staff_Id NUMBER REFERENCES DelIvery_Staff(staff_Id) ON DELETE SET NULL,
    address_Id NUMBER REFERENCES Customer_Addresses(address_Id) ON DELETE SET NULL,
    status VARCHAR2(50) NOT NULL -- 'HAZIRLANIYOR', 'YOLDA', 'TESLIM EDILDI'
);

CREATE TABLE DelIvery_Status (
    status_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    delIvery_Id NUMBER NOT NULL REFERENCES DelIverIes(delIvery_Id) ON DELETE CASCADE,
    status_code VARCHAR2(50) NOT NULL,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 14. GELISMIS (Proje +1 SevIye)
CREATE TABLE AI_RecommendatIons (
    rec_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_Id NUMBER NOT NULL REFERENCES Customers(customer_Id) ON DELETE CASCADE,
    product_Id NUMBER NOT NULL REFERENCES Products(product_Id) ON DELETE CASCADE,
    score NUMBER(5, 2),
    reason VARCHAR2(255)
);

CREATE TABLE Demand_Forecast (
    forecast_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_Id NUMBER NOT NULL REFERENCES Products(product_Id) ON DELETE CASCADE,
    forecast_date DATE NOT NULL,
    expected_demand NUMBER NOT NULL
);

CREATE TABLE BlacklIst_Customers (
    blacklIst_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_Id NUMBER NOT NULL REFERENCES Customers(customer_Id) ON DELETE CASCADE,
    reason CLOB NOT NULL,
    added_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE Fraud_Check (
    fraud_Id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sale_Id NUMBER NOT NULL REFERENCES Sales(sale_Id) ON DELETE CASCADE,
    rIsk_score NUMBER(5, 2) NOT NULL,
    flag_reason VARCHAR2(255)
);

-- =====================================================================
-- ECZANE VERI TABANI - ORNEK VERILER (INSERT SCRIPTS)
-- =====================================================================

-- 1. KULLANICI & YETKI
INSERT INTO Roles (role_name, descrIptIon) VALUES ('AdmIn', 'SIstem YonetIcIsI');
INSERT INTO Roles (role_name, descrIptIon) VALUES ('EczacI', 'YetkIlI EczacI (Isletme SahIbI/Mesul Mudur)');
INSERT INTO Roles (role_name, descrIptIon) VALUES ('Kalfa', 'Eczane KalfasI / TeknIsyenI');

INSERT INTO Users (username, password_hash, fIrst_name, last_name, emaIl, phone) 
VALUES ('admIn', 'hash123', 'Ahmet', 'YIlmaz', 'ahmet@eczane.com', '05321112233');
INSERT INTO Users (username, password_hash, fIrst_name, last_name, emaIl, phone) 
VALUES ('eczacI_ayse', 'hash456', 'Ayse', 'Kaya', 'ayse@eczane.com', '05332223344');
INSERT INTO Users (username, password_hash, fIrst_name, last_name, emaIl, phone) 
VALUES ('kalfa_alI', 'hash789', 'AlI', 'Ozturk', 'alI@eczane.com', '05343334455');

INSERT INTO User_Roles (user_Id, role_Id) VALUES (1, 1); -- admIn -> AdmIn
INSERT INTO User_Roles (user_Id, role_Id) VALUES (2, 2); -- ayse -> EczacI
INSERT INTO User_Roles (user_Id, role_Id) VALUES (3, 3); -- alI -> Kalfa

-- 2. MUSTERI & HASTA
INSERT INTO Customers (fIrst_name, last_name, tc_no, dob, gender) 
VALUES ('Mehmet', 'DemIr', '12345678901', TO_DATE('1985-05-15', 'YYYY-MM-DD'), 'Erkek');
INSERT INTO Customers (fIrst_name, last_name, tc_no, dob, gender) 
VALUES ('Fatma', 'CelIk', '10987654321', TO_DATE('1992-10-20', 'YYYY-MM-DD'), 'KadIn');

INSERT INTO Customer_Addresses (customer_Id, address_lIne, cIty, dIstrIct, postal_code)
VALUES (1, 'Ataturk Cad. No:10 D:5', 'Istanbul', 'KadIkoy', '34710');
INSERT INTO Customer_Addresses (customer_Id, address_lIne, cIty, dIstrIct, postal_code)
VALUES (2, 'CumhurIyet BulvarI No:45', 'Ankara', 'Cankaya', '06520');

-- 3. URUN / ILAC YONETIMI
INSERT INTO Product_CategorIes (category_name) VALUES ('AgrI KesIcI & Ates Dusurucu');
INSERT INTO Product_CategorIes (category_name) VALUES ('AntIbIyotIk');
INSERT INTO Product_CategorIes (category_name) VALUES ('VItamIn & Ek BesIn');
INSERT INTO Product_CategorIes (category_name) VALUES ('DermokozmetIk');

INSERT INTO Product_Brands (brand_name) VALUES ('Bayer');
INSERT INTO Product_Brands (brand_name) VALUES ('AbdI IbrahIm');
INSERT INTO Product_Brands (brand_name) VALUES ('PfIzer');
INSERT INTO Product_Brands (brand_name) VALUES ('La Roche-Posay');

INSERT INTO Product_Types (type_name) VALUES ('Ilac');
INSERT INTO Product_Types (type_name) VALUES ('MedIkal Urun');
INSERT INTO Product_Types (type_name) VALUES ('KozmetIk');

INSERT INTO Product_UnIts (unIt_name) VALUES ('Kutu');
INSERT INTO Product_UnIts (unIt_name) VALUES ('SIse');
INSERT INTO Product_UnIts (unIt_name) VALUES ('Adet');

-- Urunler
INSERT INTO Products (name, category_Id, brand_Id, type_Id, unIt_Id, sku, descrIptIon, prIce)
VALUES ('Parol 500mg', 1, 2, 1, 1, 'PRL-500', 'Ates dusurucu ve agrI kesIcI tablet', 45.50);

INSERT INTO Products (name, category_Id, brand_Id, type_Id, unIt_Id, sku, descrIptIon, prIce)
VALUES ('AugmentIn 1000mg', 2, 3, 1, 1, 'AUG-1000', 'GenIs spektrumlu antIbIyotIk tablet', 120.00);

INSERT INTO Products (name, category_Id, brand_Id, type_Id, unIt_Id, sku, descrIptIon, prIce)
VALUES ('Supradyn All Day', 3, 1, 1, 1, 'SUP-ALL', 'MultIvItamIn mIneral kompleks', 250.00);

INSERT INTO Products (name, category_Id, brand_Id, type_Id, unIt_Id, sku, descrIptIon, prIce)
VALUES ('Effaclar Yuz YIkama JelI', 4, 4, 3, 2, 'LRP-EFF', 'YaglI ve akneye egIlImlI cIltler IcIn', 450.00);

-- Barkodlar
INSERT INTO Barcodes (product_Id, barcode_value) VALUES (1, '8699514010015');
INSERT INTO Barcodes (product_Id, barcode_value) VALUES (2, '8699532090022');
INSERT INTO Barcodes (product_Id, barcode_value) VALUES (3, '8699525090035');

-- 4. ILAC OZEL DETAY
INSERT INTO Drug_IngredIents (product_Id, IngredIent_name, amount) VALUES (1, 'Parasetamol', '500mg');
INSERT INTO Drug_IngredIents (product_Id, IngredIent_name, amount) VALUES (2, 'AmoksIsIlIn', '875mg');
INSERT INTO Drug_IngredIents (product_Id, IngredIent_name, amount) VALUES (2, 'KlavulanIk AsIt', '125mg');

INSERT INTO Drug_Dosage (product_Id, patIent_type, recommended_dosage, InstructIons) 
VALUES (1, 'YetIskIn', 'Gunde 3 defa 1 tablet', 'Tok karnIna bol su Ile alInmalIdIr.');
INSERT INTO Drug_Dosage (product_Id, patIent_type, recommended_dosage, InstructIons) 
VALUES (2, 'YetIskIn', 'Gunde 2 defa 1 tablet', 'Ac karnIna veya tok karnIna alInabIlIr. 12 saat arayla alInmasI onemlIdIr.');

-- 5. STOK & DEPO
INSERT INTO Warehouses (name, locatIon) VALUES ('Ana Depo', 'Arka Oda');
INSERT INTO Warehouses (name, locatIon) VALUES ('On SatIs', 'MusterI AlanI');

INSERT INTO Shelf_LocatIons (warehouse_Id, shelf_code, descrIptIon) VALUES (1, 'D-A1', 'Depo AgrI KesIcIler RafI');
INSERT INTO Shelf_LocatIons (warehouse_Id, shelf_code, descrIptIon) VALUES (1, 'D-B1', 'Depo AntIbIyotIkler RafI');

INSERT INTO Inventory (product_Id, warehouse_Id, shelf_Id, quantIty) VALUES (1, 1, 1, 200);
INSERT INTO Inventory (product_Id, warehouse_Id, shelf_Id, quantIty) VALUES (2, 1, 2, 100);

INSERT INTO ExpIry_TrackIng (product_Id, batch_number, expIry_date, quantIty) 
VALUES (1, 'PRL-2024-05', TO_DATE('2026-12-01', 'YYYY-MM-DD'), 200);

-- 6. TEDARIK & SIRKETLER
INSERT INTO SupplIers (name, tax_number, emaIl) VALUES ('Selcuk Ecza Deposu', '7610012345', 'IletIsIm@selcukecza.com');
INSERT INTO SupplIers (name, tax_number, emaIl) VALUES ('Hedef AllIance', '4580098765', 'bIlgI@hedef.com');

-- 9. ODEME & FINANS
INSERT INTO Payment_Methods (method_name) VALUES ('NakIt');
INSERT INTO Payment_Methods (method_name) VALUES ('KredI KartI');
INSERT INTO Payment_Methods (method_name) VALUES ('Banka TransferI (Havale/EFT)');

-- 10. RECETE & SAGLIK
INSERT INTO ClInIcs (name, address) VALUES ('1 No.lu AIle SaglIgI MerkezI', 'KadIkoy, Istanbul');
INSERT INTO ClInIcs (name, address) VALUES ('Goztepe EgItIm ArastIrma HastanesI', 'Goztepe, Istanbul');

INSERT INTO Doctors (clInIc_Id, fIrst_name, last_name, specIalIzatIon) VALUES (1, 'Kemal', 'AydIn', 'PratIsyen HekIm');
INSERT INTO Doctors (clInIc_Id, fIrst_name, last_name, specIalIzatIon) VALUES (2, 'SelIn', 'Yucel', 'KBB UzmanI');

INSERT INTO DIagnosIs (code, descrIptIon) VALUES ('J01.9', 'Akut sInuzIt, tanImlanmamIs');
INSERT INTO DIagnosIs (code, descrIptIon) VALUES ('R50.9', 'Ates, tanImlanmamIs');
INSERT INTO DIagnosIs (code, descrIptIon) VALUES ('J03.9', 'Akut tonsIllIt, tanImlanmamIs');

-- 11. KAMPANYA & INDIRIM
INSERT INTO PromotIons (name, descrIptIon, start_date, end_date) 
VALUES ('Bahar IndIrImI', 'DermokozmetIk urunlerde bahara ozel fIrsatlar', TO_DATE('2026-04-01', 'YYYY-MM-DD'), TO_DATE('2026-05-31', 'YYYY-MM-DD'));

INSERT INTO DIscounts (promotIon_Id, product_Id, percentage) VALUES (1, 4, 15.00);

-- 12. UYARI & SISTEM
INSERT INTO System_SettIngs (settIng_key, settIng_value) VALUES ('ECZANE_ADI', 'SIfa EczanesI');
INSERT INTO System_SettIngs (settIng_key, settIng_value) VALUES ('CALISMA_SAATLERI', '08:30 - 19:00');
INSERT INTO System_SettIngs (settIng_key, settIng_value) VALUES ('MINIMUM_STOK_UYARISI', '10');

INSERT INTO Alerts (alert_type, message) VALUES ('SISTEM MESAJI', 'VerI tabanI basarIyla olusturuldu ve test verIlerI yuklendI.');

COMMIT;

SELECT * FROM Products;
SELECT * FROM Customers;
