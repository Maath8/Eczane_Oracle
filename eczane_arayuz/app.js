/* =====================================================================
   ECZANE YONETIM SISTEMI - JAVASCRIPT IS MANTIGI & DB SIMULASYONU
   ===================================================================== */

document.addEventListener('DOMContentLoaded', () => {
    // -------------------------------------------------------------
    // 1. ORACLE VERİTABANI BAĞLANTISI (Express API Entegrasyonu)
    // -------------------------------------------------------------
    const API_URL = 'http://localhost:3000/api';

    const initialUsers = [
        { id: 1, name: 'Ashraf Mady', role: 'Admin', roleLabel: 'Sistem Yöneticisi' },
        { id: 2, name: 'Muhammed Mady', role: 'Eczacı', roleLabel: 'Mesul Müdür' },
        { id: 3, name: 'Muaz Nakkas', role: 'Kalfa', roleLabel: 'Eczane Kalfası' }
    ];


    let db = {
        products: [],
        customers: [],
        prescriptions: [],
        alerts: [],
        sales: [],
        doctors: [],
        diagnoses: [],
        notes: [],
        currentUser: (() => {
            const saved = JSON.parse(localStorage.getItem('ec_current_user'));
            if (saved) {
                // Kaydedilmis kullanicinin guncel bilgisini initialUsers'tan al
                const fresh = initialUsers.find(u => u.id === saved.id);
                return fresh || initialUsers[0];
            }
            return initialUsers[0];
        })()
    };


    function saveDB() {
        // Aktif kullanıcı bilgisini localStorage'da tutmaya devam ediyoruz
        localStorage.setItem('ec_current_user', JSON.stringify(db.currentUser));
    }

    async function fetchData() {
        try {
            const [productsRes, customersRes, prescriptionsRes, salesRes, alertsRes, doctorsRes, diagnosesRes, notesRes] = await Promise.all([
                fetch(`${API_URL}/products`),
                fetch(`${API_URL}/customers`),
                fetch(`${API_URL}/prescriptions`),
                fetch(`${API_URL}/sales`),
                fetch(`${API_URL}/alerts`),
                fetch(`${API_URL}/doctors`),
                fetch(`${API_URL}/diagnoses`),
                fetch(`${API_URL}/notes`)
            ]);

            db.products = await productsRes.json();
            db.customers = await customersRes.json();
            db.prescriptions = await prescriptionsRes.json();
            db.sales = await salesRes.json();
            db.alerts = await alertsRes.json();
            db.doctors = await doctorsRes.json();
            db.diagnoses = await diagnosesRes.json();
            db.notes = await notesRes.json();
        } catch (error) {
            console.error("Oracle API bağlantı hatası:", error);
        }
    }

    // -------------------------------------------------------------
    // 2. ARAYÜZ VE MENÜ NAVİGASYON YÖNETİMİ
    // -------------------------------------------------------------
    const navItems = document.querySelectorAll('.nav-item');
    const tabViews = document.querySelectorAll('.tab-view');
    const pageTitle = document.getElementById('page-title');
    const pageSubtitle = document.getElementById('page-subtitle');

    const tabSubtitles = {
        'dashboard': 'Şifa Eczanesi günlük operasyonel durumu ve analizler.',
        'sales': 'Barkod okutarak veya listeden hızlıca ilaç satışı yapın (POS Terminali).',
        'prescriptions': 'E-reçeteleri sorgulayın, detaylarını görün ve tek tıkla hastaya teslim edin.',
        'stock': 'İlaç envanterini, fiyatlarını, raf konumlarını takip edin ve yeni ürün tanımlayın.',
        'patients': 'Sistemde kayıtlı olan hastaların reçete geçmişlerini ve adres bilgilerini inceleyin.'
    };

    navItems.forEach(item => {
        item.addEventListener('click', () => {
            const tabId = item.getAttribute('data-tab');

            navItems.forEach(nav => nav.classList.remove('active'));
            tabViews.forEach(view => view.classList.remove('active'));

            item.classList.add('active');
            document.getElementById(`tab-${tabId}`).classList.add('active');

            pageTitle.innerText = item.querySelector('span').innerText;
            pageSubtitle.innerText = tabSubtitles[tabId];

            // Tab basildiginda verileri yenile
            renderTabContent(tabId);
        });
    });

    // -------------------------------------------------------------
    // 3. KULLANICI / ROL YÖNETİMİ
    // -------------------------------------------------------------
    const roleSelect = document.getElementById('role-select');
    const currentUserNameEl = document.getElementById('current-user-name');
    const currentUserRoleEl = document.getElementById('current-user-role');

    // dropdown default set et
    roleSelect.value = db.currentUser.id;
    updateUserWidget();

    roleSelect.addEventListener('change', (e) => {
        const userId = parseInt(e.target.value);
        db.currentUser = initialUsers.find(u => u.id === userId);
        saveDB();
        updateUserWidget();
        addAlert('info', `${db.currentUser.name} (${db.currentUser.roleLabel}) hesabına geçiş yapıldı.`);
        renderTabContent('dashboard');

        // Eger kalfa ise bazi yetkileri kilitleyebiliriz
        checkPermissions();
    });

    function updateUserWidget() {
        currentUserNameEl.innerText = db.currentUser.name;
        currentUserRoleEl.innerText = db.currentUser.roleLabel;
    }

    function checkPermissions() {
        const addProductBtn = document.getElementById('add-product-btn-modal');
        if (db.currentUser.role === 'Kalfa') {
            if (addProductBtn) addProductBtn.style.display = 'none';
        } else {
            if (addProductBtn) addProductBtn.style.display = 'inline-flex';
        }
    }
    checkPermissions();

    // -------------------------------------------------------------
    // 4. BİLDİRİM VE UYARI YÖNETİMİ
    // -------------------------------------------------------------
    // Uyarı zili arayüzden kaldırıldığı için DOM manipülasyonları silindi.
    // addAlert fonksiyonu, diğer modüllerin çökmemesi için sessiz bırakıldı.
    function addAlert(type, message) {
        // UI kaldırıldığı için işlem yapılmıyor.
        console.log(`[Sistem Uyarısı] ${type}: ${message}`);
    }

    function renderNotifications() {
        // UI kaldırıldığı için işlem yapılmıyor.
    }

    // -------------------------------------------------------------
    // 5. KPI GÖSTERGELERİ VE SATIŞ ANALİZ GRAFİĞİ (CHART.JS)
    // -------------------------------------------------------------
    let salesChartInstance = null;

    function renderDashboardKPIs() {
        // Ciro hesaplama
        const todaySales = db.sales.reduce((acc, sale) => acc + sale.net, 0);
        document.getElementById('kpi-sales-total').innerText = `₺${todaySales.toFixed(2)}`;

        // Bekleyen Reçete Sayısı
        const pendingPresc = db.prescriptions.filter(p => p.status === 'BEKLEMEDE').length;
        document.getElementById('kpi-pending-prescriptions').innerText = pendingPresc;

        // Kritik stoktakiler (Stoğu 10'dan az olanlar)
        const lowStock = db.products.filter(p => p.qty <= 10).length;
        document.getElementById('kpi-low-stock').innerText = lowStock;

        // SKT Yaklaşanlar (Simüle edilmiş sayı)
        document.getElementById('kpi-expiring-soon').innerText = '1';
    }

    function renderDashboardNotes() {
        const notesListEl = document.getElementById('dashboard-notes');
        if (!notesListEl) return;
        notesListEl.innerHTML = '';

        if (!db.notes || db.notes.length === 0) {
            notesListEl.innerHTML = `<p class="text-muted" style="font-size: 0.85rem; text-align: center; padding: 1rem 0;">Sistemde herhangi bir not bulunmamaktadır.</p>`;
            return;
        }

        db.notes.forEach(note => {
            const el = document.createElement('div');
            el.className = 'note-item';
            el.style.display = 'flex';
            el.style.alignItems = 'flex-start';
            el.style.gap = '0.5rem';
            el.style.padding = '0.75rem';
            el.style.background = 'rgba(255, 255, 255, 0.03)';
            el.style.borderRadius = '8px';
            el.style.border = '1px solid rgba(255,255,255,0.05)';

            const isChecked = note.completed ? 'checked' : '';
            const textStyle = note.completed ? 'text-decoration: line-through; opacity: 0.5;' : '';

            el.innerHTML = `
                <input type="checkbox" class="note-checkbox" data-id="${note.id}" ${isChecked} style="margin-top: 4px; cursor: pointer;">
                <div style="flex: 1; ${textStyle}">
                    <p style="margin: 0; font-size: 0.95rem; color: var(--text-primary);">${note.text}</p>
                    <div style="font-size: 0.75rem; color: var(--text-muted); margin-top: 4px;">
                        Ekleyen: ${note.userFullName} | ${note.date}
                    </div>
                </div>
                <button class="btn btn-sm btn-danger delete-note-btn" data-id="${note.id}" style="padding: 0.2rem 0.5rem; background: transparent; color: var(--danger); border: none; cursor: pointer;">
                    <i data-lucide="trash-2" style="width: 16px; height: 16px;"></i>
                </button>
            `;
            notesListEl.appendChild(el);
        });
        lucide.createIcons();

        // Add event listeners for checkboxes
        document.querySelectorAll('.note-checkbox').forEach(cb => {
            cb.addEventListener('change', async (e) => {
                const id = e.target.getAttribute('data-id');
                const completed = e.target.checked;
                await fetch(`${API_URL}/notes/${id}`, {
                    method: 'PUT',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({ completed })
                });
                await fetchData();
                renderDashboardNotes();
            });
        });

        // Add event listeners for delete buttons
        document.querySelectorAll('.delete-note-btn').forEach(btn => {
            btn.addEventListener('click', async (e) => {
                const id = e.currentTarget.getAttribute('data-id');
                if (confirm('Bu notu kalıcı olarak silmek istediğinize emin misiniz?')) {
                    await fetch(`${API_URL}/notes/${id}`, { method: 'DELETE' });
                    await fetchData();
                    renderDashboardNotes();
                }
            });
        });
    }

    // Add note button event listener (if not added yet, add it to top level, but for simplicity here)
    const addNoteBtn = document.getElementById('add-note-btn');
    if (addNoteBtn && !addNoteBtn.hasListener) {
        addNoteBtn.hasListener = true;
        addNoteBtn.addEventListener('click', async () => {
            const input = document.getElementById('new-note-input');
            const text = input.value.trim();
            if (!text) return;

            await fetch(`${API_URL}/notes`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ text, userId: db.currentUser.id })
            });
            input.value = '';
            await fetchData();
            renderDashboardNotes();
        });
    }


    function initSalesChart() {
        const ctx = document.getElementById('salesChart');
        if (!ctx) return;

        // Eski grafiği sil
        if (salesChartInstance) {
            salesChartInstance.destroy();
        }

        // Son 7 günün cirosunu simüle et
        const days = ['Perşembe', 'Cuma', 'Cumartesi', 'Pazar', 'Pazartesi', 'Salı', 'Bugün'];
        const dataValues = [1420.00, 2100.50, 950.00, 400.00, 1850.30, 2300.00, 0];

        // Bugünü hesapla
        const todaySales = db.sales.reduce((acc, sale) => acc + sale.net, 0);
        dataValues[6] = todaySales;

        salesChartInstance = new Chart(ctx, {
            type: 'line',
            data: {
                labels: days,
                datasets: [{
                    label: 'Günlük Ciro (₺)',
                    data: dataValues,
                    borderColor: '#10b981',
                    backgroundColor: 'rgba(16, 185, 129, 0.1)',
                    borderWidth: 3,
                    fill: true,
                    tension: 0.4,
                    pointBackgroundColor: '#10b981',
                    pointHoverRadius: 7
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                plugins: {
                    legend: {
                        display: false
                    }
                },
                scales: {
                    y: {
                        grid: {
                            color: 'rgba(255, 255, 255, 0.05)'
                        },
                        ticks: {
                            color: '#94a3b8',
                            font: { family: 'Outfit' }
                        }
                    },
                    x: {
                        grid: {
                            display: false
                        },
                        ticks: {
                            color: '#94a3b8',
                            font: { family: 'Outfit' }
                        }
                    }
                }
            }
        });
    }

    // -------------------------------------------------------------
    // 6. SATIŞ SEPETİ VE POS İŞLEMLERİ (TAB: SALES)
    // -------------------------------------------------------------
    let cart = [];
    const salesSearchInput = document.getElementById('sales-search-input');
    const salesProductsTbody = document.getElementById('sales-products-tbody');
    const cartItemsContainer = document.getElementById('cart-items-container');
    const cartEmptyMsg = document.getElementById('cart-empty-msg');

    const cartSubtotalEl = document.getElementById('cart-subtotal');
    const cartDiscountInput = document.getElementById('cart-discount');
    const cartTotalEl = document.getElementById('cart-total');
    const cartPaymentMethodSelect = document.getElementById('cart-payment-method');
    const checkoutBtn = document.getElementById('checkout-btn');
    const cartPrescriptionInput = document.getElementById('cart-prescription-id');

    salesSearchInput.addEventListener('input', () => {
        renderSalesProducts(salesSearchInput.value);
    });

    cartDiscountInput.addEventListener('input', updateCartTotals);

    function renderSalesProducts(query = '') {
        salesProductsTbody.innerHTML = '';
        const filtered = db.products.filter(p =>
            p.name.toLowerCase().includes(query.toLowerCase()) ||
            p.barcode.includes(query) ||
            p.categoryName.toLowerCase().includes(query.toLowerCase())
        );

        if (filtered.length === 0) {
            salesProductsTbody.innerHTML = `<tr><td colspan="6" style="text-align: center; color: var(--text-muted);">Eşleşen ilaç bulunamadı.</td></tr>`;
            return;
        }

        filtered.forEach(p => {
            const tr = document.createElement('tr');
            tr.innerHTML = `
                <td><strong>${p.name}</strong><br><small style="color: var(--text-muted);">${p.brandName}</small></td>
                <td><code style="background: rgba(0,0,0,0.2); padding: 0.15rem 0.4rem; border-radius:4px;">${p.barcode}</code></td>
                <td><span class="badge" style="background: rgba(255,255,255,0.05); color: var(--text-secondary);">${p.categoryName}</span></td>
                <td>
                    <span class="badge ${p.qty <= 10 ? 'danger' : 'success'}">${p.qty} ${p.unit}</span>
                </td>
                <td><strong>₺${p.price.toFixed(2)}</strong></td>
                <td>
                    <button class="btn btn-primary btn-sm add-to-cart-btn" data-id="${p.id}" ${p.qty <= 0 ? 'disabled' : ''}>
                        <i data-lucide="plus"></i> Ekle
                    </button>
                </td>
            `;
            salesProductsTbody.appendChild(tr);
        });

        // Ekle butonlari icin click event
        document.querySelectorAll('.add-to-cart-btn').forEach(btn => {
            btn.addEventListener('click', () => {
                const pId = parseInt(btn.getAttribute('data-id'));
                addToCart(pId);
            });
        });
        lucide.createIcons();
    }

    function addToCart(productId) {
        const prod = db.products.find(p => p.id === productId);
        if (!prod) return;

        // Sepette var mı?
        const existing = cart.find(item => item.id === productId);
        if (existing) {
            if (existing.qty < prod.qty) {
                existing.qty++;
            } else {
                alert('Mevcut depo stoğundan fazlasını sepete ekleyemezsiniz!');
            }
        } else {
            cart.push({
                id: prod.id,
                name: prod.name,
                price: prod.price,
                qty: 1,
                maxQty: prod.qty,
                barcode: prod.barcode
            });
        }
        renderCart();
    }

    function renderCart() {
        // Sepetteki bos mesajini gizle/goster
        if (cart.length === 0) {
            cartEmptyMsg.style.display = 'block';
            // diger seyleri temizle
            const items = cartItemsContainer.querySelectorAll('.cart-item');
            items.forEach(el => el.remove());
        } else {
            cartEmptyMsg.style.display = 'none';
            // temizle
            const items = cartItemsContainer.querySelectorAll('.cart-item');
            items.forEach(el => el.remove());

            cart.forEach(item => {
                const card = document.createElement('div');
                card.className = 'cart-item';
                card.innerHTML = `
                    <div class="cart-item-info">
                        <h4>${item.name}</h4>
                        <p>₺${item.price.toFixed(2)} x ${item.qty} = ₺${(item.price * item.qty).toFixed(2)}</p>
                    </div>
                    <div class="cart-qty-control">
                        <button class="qty-btn btn-minus" data-id="${item.id}">-</button>
                        <span style="font-weight:600; min-width: 20px; text-align:center;">${item.qty}</span>
                        <button class="qty-btn btn-plus" data-id="${item.id}">+</button>
                        <button class="qty-btn btn-danger" style="background: rgba(239, 68, 68, 0.1); border-color: rgba(239, 68, 68, 0.2); color: var(--danger); margin-left: 0.5rem;" data-id="${item.id}">
                            <i data-lucide="trash-2" style="width: 14px; height: 14px;"></i>
                        </button>
                    </div>
                `;
                cartItemsContainer.appendChild(card);
            });
        }

        // Buton Eventleri
        document.querySelectorAll('.btn-minus').forEach(btn => {
            btn.addEventListener('click', () => {
                const id = parseInt(btn.getAttribute('data-id'));
                const cItem = cart.find(item => item.id === id);
                if (cItem.qty > 1) {
                    cItem.qty--;
                } else {
                    cart = cart.filter(item => item.id !== id);
                }
                renderCart();
            });
        });

        document.querySelectorAll('.btn-plus').forEach(btn => {
            btn.addEventListener('click', () => {
                const id = parseInt(btn.getAttribute('data-id'));
                const cItem = cart.find(item => item.id === id);
                if (cItem.qty < cItem.maxQty) {
                    cItem.qty++;
                } else {
                    alert('Mevcut stok sınırına ulaşıldı!');
                }
                renderCart();
            });
        });

        document.querySelectorAll('.cart-qty-control .btn-danger').forEach(btn => {
            btn.addEventListener('click', () => {
                const id = parseInt(btn.getAttribute('data-id'));
                cart = cart.filter(item => item.id !== id);
                renderCart();
            });
        });

        updateCartTotals();
        lucide.createIcons();
    }

    function updateCartTotals() {
        const subtotal = cart.reduce((sum, item) => sum + (item.price * item.qty), 0);
        let discountPercent = parseFloat(cartDiscountInput.value) || 0;
        if (discountPercent < 0) discountPercent = 0;
        if (discountPercent > 100) discountPercent = 100;

        const discountAmount = subtotal * (discountPercent / 100);
        const total = subtotal - discountAmount;

        cartSubtotalEl.innerText = `₺${subtotal.toFixed(2)}`;
        cartTotalEl.innerText = `₺${total.toFixed(2)}`;
    }

    checkoutBtn.addEventListener('click', () => {
        if (cart.length === 0) {
            alert('Sepetiniz boş. Satış onaylanamaz!');
            return;
        }

        const subtotal = cart.reduce((sum, item) => sum + (item.price * item.qty), 0);
        const discountPercent = parseFloat(cartDiscountInput.value) || 0;
        const discountVal = subtotal * (discountPercent / 100);
        const total = subtotal - discountVal;
        const methodText = cartPaymentMethodSelect.options[cartPaymentMethodSelect.selectedIndex].text;
        const protocolText = cartPrescriptionInput.value.trim();

        // Backend API'ye satışı kaydet
        fetch(`${API_URL}/sales`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
                cart,
                subtotal,
                discount: discountVal,
                total,
                paymentMethod: methodText,
                protocol: protocolText || null
            })
        })
            .then(res => res.json())
            .then(async response => {
                if (response.success) {
                    const saleId = response.id;
                    addAlert('success', `Yeni satış tamamlandı ve Oracle DB'ye kaydedildi: ID #${saleId} - Toplam Net: ₺${total.toFixed(2)} (${methodText})`);

                    if (protocolText) {
                        addAlert('success', `${protocolText} protokol numaralı e-reçete başarıyla teslim edildi.`);
                    }

                    // Fis penceresi goster
                    showReceipt(saleId, cart, subtotal, discountVal, total, methodText, protocolText);

                    // Sepeti sifirla
                    cart = [];
                    cartDiscountInput.value = 0;
                    cartPrescriptionInput.value = '';
                    renderCart();

                    // Verileri Oracle'dan yeniden çek ve listele
                    await fetchData();
                    renderSalesProducts(); // tabloyu yenile
                } else {
                    alert('Satış kaydedilemedi: ' + response.error);
                }
            })
            .catch(err => {
                console.error(err);
                alert('Satış sırasında sunucu bağlantı hatası oluştu!');
            });
    });

    function showReceipt(saleId, items, subtotal, discount, total, method, protocol) {
        const body = document.getElementById('patient-history-modal-body');
        const modal = document.getElementById('patient-history-modal');

        let itemsHtml = '';
        items.forEach(item => {
            itemsHtml += `
                <tr>
                    <td style="padding: 0.5rem 0;">${item.name}</td>
                    <td style="padding: 0.5rem 0; text-align: center;">${item.qty}</td>
                    <td style="padding: 0.5rem 0; text-align: right;">₺${(item.price * item.qty).toFixed(2)}</td>
                </tr>
            `;
        });

        body.innerHTML = `
            <div style="background: white; color: black; padding: 2rem; border-radius: 8px; font-family: monospace; box-shadow: 0 4px 10px rgba(0,0,0,0.15);">
                <div style="text-align: center; border-bottom: 1px dashed black; padding-bottom: 1rem; margin-bottom: 1rem;">
                    <h2 style="margin: 0; font-size: 1.5rem; font-weight: bold;">T.C. SAĞLIK BAKANLIĞI</h2>
                    <h3 style="margin: 5px 0 0 0; font-size: 1.15rem; font-weight: bold;">ŞİFA ECZANESİ</h3>
                    <p style="margin: 5px 0; font-size: 0.85rem;">Kadıköy, İstanbul - Tel: 0216 111 22 33</p>
                </div>
                <p><strong>FİŞ NO:</strong> 000${saleId}</p>
                <p><strong>TARİH:</strong> ${new Date().toLocaleDateString('tr-TR')} ${new Date().toLocaleTimeString('tr-TR')}</p>
                <p><strong>KASİYER:</strong> ${db.currentUser.name}</p>
                ${protocol ? `<p><strong>REÇETE PROT:</strong> ${protocol}</p>` : ''}
                <table style="width: 100%; border-collapse: collapse; margin-top: 1rem; border-bottom: 1px dashed black; padding-bottom: 1rem;">
                    <thead>
                        <tr style="border-bottom: 1px solid black;">
                            <th style="text-align: left; padding: 0.25rem 0;">Ürün Adı</th>
                            <th style="text-align: center; padding: 0.25rem 0; width: 60px;">Adet</th>
                            <th style="text-align: right; padding: 0.25rem 0; width: 100px;">Tutar</th>
                        </tr>
                    </thead>
                    <tbody>
                        ${itemsHtml}
                    </tbody>
                </table>
                <div style="margin-top: 1rem; text-align: right;">
                    <p style="margin: 4px 0;">ARA TOPLAM: ₺${subtotal.toFixed(2)}</p>
                    ${discount > 0 ? `<p style="margin: 4px 0; color: #ef4444;">İNDİRİM: -₺${discount.toFixed(2)}</p>` : ''}
                    <h3 style="margin: 8px 0 0 0; font-size: 1.25rem; font-weight: bold; border-top: 1px solid black; padding-top: 5px;">TOPLAM: ₺${total.toFixed(2)}</h3>
                    <p style="margin: 5px 0 0 0; font-size: 0.85rem;">Ödeme: ${method}</p>
                </div>
                <div style="text-align: center; margin-top: 2rem; border-top: 1px dashed black; padding-top: 1rem; font-size: 0.85rem;">
                    <p>BİZİ TERCİH ETTİĞİNİZ İÇİN TEŞEKKÜR EDERİZ</p>
                    <p style="margin-top: 5px; font-weight: bold;">GEÇMİŞ OLSUN</p>
                </div>
            </div>
        `;

        modal.querySelector('h2').innerText = 'Satış Fişi / Reçete Çıktısı';
        modal.classList.add('active');
    }

    // -------------------------------------------------------------
    // 7. REÇETE KARŞILAMA İŞLEMLERİ (TAB: PRESCRIPTIONS)
    // -------------------------------------------------------------
    const prescSearchInput = document.getElementById('prescription-search-input');
    const searchPrescBtn = document.getElementById('search-prescription-btn');
    const prescResultContainer = document.getElementById('prescription-result-container');
    const prescriptionsTbody = document.getElementById('prescriptions-list-tbody');

    searchPrescBtn.addEventListener('click', () => {
        const query = prescSearchInput.value.trim().toUpperCase();
        if (!query) return;

        const found = db.prescriptions.find(p => p.customerTc === query || p.protocol.toUpperCase() === query);

        prescResultContainer.style.display = 'block';
        if (!found) {
            prescResultContainer.innerHTML = `
                <div class="prescription-summary-card" style="border-left-color: var(--danger); background: rgba(239, 68, 68, 0.02); padding: 1.5rem; text-align: center;">
                    <i data-lucide="x-circle" style="color: var(--danger); font-size: 2rem; margin-bottom: 0.5rem;"></i>
                    <h3>Reçete Bulunamadı</h3>
                    <p class="text-muted" style="margin-top: 0.25rem;">Girdiğiniz TC Kimlik No veya Protokol No ile eşleşen aktif e-reçete kaydı bulunamadı.</p>
                </div>
            `;
            lucide.createIcons();
            return;
        }

        // Bulunan receteyi göster
        let medicinesListHtml = '';
        found.items.forEach(med => {
            const matchedProduct = db.products.find(p => p.id === med.productId);
            const instock = matchedProduct ? matchedProduct.qty : 0;
            medicinesListHtml += `
                <li style="margin-bottom: 0.5rem; display: flex; justify-content: space-between; align-items: center;">
                    <span>• <strong>${med.name}</strong> - ${med.qty} Adet</span>
                    <span class="badge ${instock >= med.qty ? 'success' : 'danger'}">Stok Durumu: ${instock} adet mevcut</span>
                </li>
            `;
        });

        prescResultContainer.innerHTML = `
            <div class="prescription-summary-card">
                <div style="display: flex; justify-content: space-between; align-items: flex-start; margin-bottom: 1rem;">
                    <div>
                        <span class="badge ${found.status === 'BEKLEMEDE' ? 'warning' : 'success'}" style="margin-bottom: 0.5rem;">${found.status}</span>
                        <h3 style="font-size: 1.2rem;">${found.customerName} - ${found.customerTc}</h3>
                        <p class="text-muted">${found.date} | ${found.protocol}</p>
                    </div>
                    ${found.status === 'BEKLEMEDE' ? `
                        <button class="btn btn-primary" id="fill-prescription-btn" data-id="${found.id}">
                            <i data-lucide="shopping-cart"></i> Reçeteyi Sepete Aktar
                        </button>
                    ` : '<span class="text-success" style="font-weight: 600;"><i data-lucide="check" style="display: inline; vertical-align: middle;"></i> Bu reçete teslim edilmiş.</span>'}
                </div>
                <div class="form-grid" style="margin-top: 1rem; border-top: 1px solid var(--border-color); padding-top: 1rem;">
                    <div>
                        <p style="font-size: 0.85rem; color: var(--text-secondary);">Yazan Doktor:</p>
                        <p style="font-weight: 600;">${found.doctorName}</p>
                    </div>
                    <div>
                        <p style="font-size: 0.85rem; color: var(--text-secondary);">Klinik Teşhis:</p>
                        <p style="font-weight: 600;">${found.diagnosis}</p>
                    </div>
                </div>
                <div style="margin-top: 1rem;">
                    <p style="font-size: 0.85rem; color: var(--text-secondary); margin-bottom: 0.5rem;">Yazılan İlaçlar:</p>
                    <ul style="list-style: none; padding-left: 0;">
                        ${medicinesListHtml}
                    </ul>
                </div>
            </div>
        `;

        lucide.createIcons();

        // Sepete aktar handler
        const fillBtn = document.getElementById('fill-prescription-btn');
        if (fillBtn) {
            fillBtn.addEventListener('click', () => {
                cart = []; // sepeti temizle
                found.items.forEach(med => {
                    addToCart(med.productId);
                    // Adeti reçetedekine göre eşitle
                    const cartItem = cart.find(item => item.id === med.productId);
                    if (cartItem) {
                        cartItem.qty = Math.min(med.qty, cartItem.maxQty);
                    }
                });

                // Reçete Protokolünü yaz
                cartPrescriptionInput.value = found.protocol;

                // Sepete geçiş yap
                document.querySelector('[data-tab="sales"]').click();
            });
        }
    });

    function renderPrescriptionsList() {
        prescriptionsTbody.innerHTML = '';
        db.prescriptions.forEach(p => {
            const tr = document.createElement('tr');
            tr.innerHTML = `
                <td><strong>${p.protocol}</strong></td>
                <td>${p.customerName}<br><small style="color: var(--text-muted); font-family: monospace;">${p.customerTc}</small></td>
                <td>${p.doctorName}</td>
                <td>${p.diagnosis}</td>
                <td>${p.date}</td>
                <td><span class="badge ${p.status === 'BEKLEMEDE' ? 'warning' : 'success'}">${p.status}</span></td>
                <td>
                    <button class="btn btn-secondary btn-sm select-presc-row" data-protocol="${p.protocol}">
                        <i data-lucide="eye"></i> İncele
                    </button>
                </td>
            `;
            prescriptionsTbody.appendChild(tr);
        });

        document.querySelectorAll('.select-presc-row').forEach(btn => {
            btn.addEventListener('click', () => {
                const prot = btn.getAttribute('data-protocol');
                prescSearchInput.value = prot;
                searchPrescBtn.click();
                // Sayfayi yukari kaydir
                prescSearchInput.scrollIntoView({ behavior: 'smooth' });
            });
        });
        lucide.createIcons();
    }

    // -------------------------------------------------------------
    // 8. İLAÇ & STOK YÖNETİMİ (TAB: STOCK)
    // -------------------------------------------------------------
    const stockProductsTbody = document.getElementById('stock-products-tbody');
    const stockSearchInput = document.getElementById('stock-search-input');

    // Modallar ve formlar
    const addProductModal = document.getElementById('add-product-modal');
    const openAddProductModalBtn = document.getElementById('add-product-btn-modal');
    const closeAddProductModalBtn = document.getElementById('close-add-product-modal');
    const cancelAddProductBtn = document.getElementById('cancel-add-product');
    const addProductForm = document.getElementById('add-product-form');

    const editStockModal = document.getElementById('edit-stock-modal');
    const closeEditStockModalBtn = document.getElementById('close-edit-stock-modal');
    const cancelEditStockBtn = document.getElementById('cancel-edit-stock');
    const editStockForm = document.getElementById('edit-stock-form');

    // Stok arama
    stockSearchInput.addEventListener('input', () => {
        renderStockList(stockSearchInput.value);
    });

    // Yeni ürün ekleme modal ac/kapat
    if (openAddProductModalBtn) {
        openAddProductModalBtn.addEventListener('click', () => {
            addProductModal.classList.add('active');
        });
    }

    function closeAddProductModal() {
        addProductModal.classList.remove('active');
        addProductForm.reset();
    }

    closeAddProductModalBtn.addEventListener('click', closeAddProductModal);
    cancelAddProductBtn.addEventListener('click', closeAddProductModal);

    // Yeni ürün ekleme
    addProductForm.addEventListener('submit', (e) => {
        e.preventDefault();
        const name = document.getElementById('prod-name').value.trim();
        const barcode = document.getElementById('prod-barcode').value.trim();
        const price = parseFloat(document.getElementById('prod-price').value);
        const categorySelect = document.getElementById('prod-category');
        const brandSelect = document.getElementById('prod-brand');
        const shelf = document.getElementById('prod-shelf').value.trim() || 'Depo';
        const qty = parseInt(document.getElementById('prod-qty').value) || 0;
        const desc = document.getElementById('prod-desc').value.trim();

        // Barkod çakışma kontrolü
        if (db.products.some(p => p.barcode === barcode)) {
            alert('Bu barkoda sahip bir ürün zaten mevcut!');
            return;
        }

        fetch(`${API_URL}/products`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
                name,
                barcode,
                categoryId: categorySelect.value,
                brandId: brandSelect.value,
                price,
                qty,
                shelf,
                desc
            })
        })
            .then(res => res.json())
            .then(async response => {
                if (response.success) {
                    addAlert('success', `Yeni ürün envantere ve Oracle DB'ye kaydedildi: ${name} (Stok: ${qty} Kutu)`);
                    closeAddProductModal();
                    await fetchData();
                    renderStockList();
                } else {
                    alert('Ürün eklenemedi: ' + response.error);
                }
            })
            .catch(err => {
                console.error(err);
                alert('Ürün eklenirken sunucu bağlantı hatası oluştu!');
            });
    });

    // Stok/Fiyat düzenleme modal kapat
    function closeEditStockModal() {
        editStockModal.classList.remove('active');
        editStockForm.reset();
    }
    closeEditStockModalBtn.addEventListener('click', closeEditStockModal);
    cancelEditStockBtn.addEventListener('click', closeEditStockModal);

    // Stok/Fiyat güncelleme submit
    editStockForm.addEventListener('submit', (e) => {
        e.preventDefault();
        const id = parseInt(document.getElementById('edit-prod-id').value);
        const price = parseFloat(document.getElementById('edit-prod-price').value);
        const qty = parseInt(document.getElementById('edit-prod-qty').value);
        const shelf = document.getElementById('edit-prod-shelf').value.trim();

        const product = db.products.find(p => p.id === id);
        if (product) {
            const oldQty = product.qty;
            const oldPrice = product.price;

            fetch(`${API_URL}/products/${id}`, {
                method: 'PUT',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ price, qty, shelf })
            })
                .then(res => res.json())
                .then(async response => {
                    if (response.success) {
                        addAlert('info', `${product.name} güncellendi (Oracle DB): Fiyat: ₺${oldPrice.toFixed(2)}->₺${price.toFixed(2)}, Stok: ${oldQty}->${qty}`);
                        closeEditStockModal();
                        await fetchData();
                        renderStockList();
                    } else {
                        alert('Güncelleme yapılamadı: ' + response.error);
                    }
                })
                .catch(err => {
                    console.error(err);
                    alert('Güncelleme sırasında sunucu bağlantı hatası oluştu!');
                });
        }
    });

    function renderStockList(query = '') {
        stockProductsTbody.innerHTML = '';
        const filtered = db.products.filter(p =>
            p.name.toLowerCase().includes(query.toLowerCase()) ||
            p.barcode.includes(query) ||
            p.categoryName.toLowerCase().includes(query.toLowerCase()) ||
            p.brandName.toLowerCase().includes(query.toLowerCase())
        );

        if (filtered.length === 0) {
            stockProductsTbody.innerHTML = `<tr><td colspan="9" style="text-align: center; color: var(--text-muted);">Eşleşen ilaç/stok kaydı bulunamadı.</td></tr>`;
            return;
        }

        filtered.forEach(p => {
            const tr = document.createElement('tr');
            tr.innerHTML = `
                <td><strong>#${p.id}</strong></td>
                <td><strong>${p.name}</strong></td>
                <td><code style="background: rgba(0,0,0,0.2); padding: 0.15rem 0.4rem; border-radius:4px;">${p.barcode}</code></td>
                <td><span class="badge" style="background: rgba(255,255,255,0.05); color: var(--text-secondary);">${p.categoryName}</span></td>
                <td>${p.brandName}</td>
                <td><span style="font-family: monospace; font-weight:600; color: var(--info);">${p.shelf}</span></td>
                <td>
                    <span class="badge ${p.qty <= 10 ? 'danger' : 'success'}">${p.qty} ${p.unit}</span>
                </td>
                <td><strong>₺${p.price.toFixed(2)}</strong></td>
                <td>
                    <div style="display:flex; gap:0.5rem;">
                        <button class="btn btn-secondary btn-sm edit-stock-btn" data-id="${p.id}">
                            <i data-lucide="edit"></i> Düzenle
                        </button>
                        <button class="btn btn-danger btn-sm delete-product-btn" data-id="${p.id}">
                            <i data-lucide="trash"></i> Sil
                        </button>
                    </div>
                </td>
            `;
            stockProductsTbody.appendChild(tr);
        });

        // Düzenleme buton click
        document.querySelectorAll('.edit-stock-btn').forEach(btn => {
            btn.addEventListener('click', () => {
                const id = parseInt(btn.getAttribute('data-id'));
                const p = db.products.find(item => item.id === id);
                if (p) {
                    document.getElementById('edit-prod-id').value = p.id;
                    document.getElementById('edit-prod-name').value = p.name;
                    document.getElementById('edit-prod-price').value = p.price;
                    document.getElementById('edit-prod-qty').value = p.qty;
                    document.getElementById('edit-prod-shelf').value = p.shelf;
                    editStockModal.classList.add('active');
                }
            });
        });

        // Silme buton click
        document.querySelectorAll('.delete-product-btn').forEach(btn => {
            btn.addEventListener('click', () => {
                const id = parseInt(btn.getAttribute('data-id'));
                const p = db.products.find(item => item.id === id);
                if (p) {
                    if (confirm(`${p.name} ilacını envanterden tamamen silmek istediğinize emin misiniz?`)) {
                        fetch(`${API_URL}/products/${id}`, {
                            method: 'DELETE'
                        })
                            .then(res => res.json())
                            .then(async response => {
                                if (response.success) {
                                    addAlert('danger', `${p.name} ürünü Oracle DB envanterinden silindi.`);
                                    await fetchData();
                                    renderStockList();
                                } else {
                                    alert('Silme işlemi başarısız: ' + response.error);
                                }
                            })
                            .catch(err => {
                                console.error(err);
                                alert('Silme işlemi sırasında sunucu bağlantı hatası oluştu!');
                            });
                    }
                }
            });
        });
        lucide.createIcons();
    }

    // -------------------------------------------------------------
    // 9. HASTA / MÜŞTERİ TAKİBİ (TAB: PATIENTS)
    // -------------------------------------------------------------
    const patientsTbody = document.getElementById('patients-list-tbody');
    const newPatientForm = document.getElementById('new-patient-form');
    const patientHistoryModal = document.getElementById('patient-history-modal');
    const closePatientHistoryModalBtn = document.getElementById('close-patient-history-modal');
    const closeHistoryBtn = document.getElementById('close-history-btn');

    newPatientForm.addEventListener('submit', (e) => {
        e.preventDefault();
        const firstName = document.getElementById('p-firstname').value.trim();
        const lastName = document.getElementById('p-lastname').value.trim();
        const tc = document.getElementById('p-tc').value.trim();
        const dob = document.getElementById('p-dob').value;
        const gender = document.getElementById('p-gender').value;
        const address = document.getElementById('p-address').value.trim();

        if (tc.length !== 11 || isNaN(tc)) {
            alert('TC Kimlik No 11 haneli sayısal bir değer olmalıdır!');
            return;
        }

        if (db.customers.some(c => c.tc === tc)) {
            alert('Bu TC Kimlik No ile kayıtlı bir hasta zaten mevcut!');
            return;
        }

        fetch(`${API_URL}/customers`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ firstName, lastName, tc, dob, gender })
        })
            .then(res => res.json())
            .then(async response => {
                if (response.success) {
                    addAlert('success', `Sisteme yeni hasta ve Oracle DB kaydı eklendi: ${firstName} ${lastName}`);
                    newPatientForm.reset();
                    await fetchData();
                    renderPatientsList();
                } else {
                    alert('Hasta kaydedilemedi: ' + response.error);
                }
            })
            .catch(err => {
                console.error(err);
                alert('Hasta kaydedilirken sunucu bağlantı hatası oluştu!');
            });
    });

    function closeHistoryModal() {
        patientHistoryModal.classList.remove('active');
    }
    closePatientHistoryModalBtn.addEventListener('click', closeHistoryModal);
    closeHistoryBtn.addEventListener('click', closeHistoryModal);

    function renderPatientsList() {
        patientsTbody.innerHTML = '';
        db.customers.forEach(c => {
            const tr = document.createElement('tr');
            tr.innerHTML = `
                <td><strong>#${c.id}</strong></td>
                <td><strong>${c.fullName}</strong></td>
                <td><code style="font-family: monospace;">${c.tc}</code></td>
                <td>${c.regDate}</td>
                <td>${c.dob || 'Girilmemiş'}</td>
                <td>${c.gender}</td>
                <td>
                    <button class="btn btn-secondary btn-sm view-patient-history-btn" data-tc="${c.tc}">
                        <i data-lucide="history"></i> Reçete Geçmişi
                    </button>
                </td>
            `;
            patientsTbody.appendChild(tr);
        });

        document.querySelectorAll('.view-patient-history-btn').forEach(btn => {
            btn.addEventListener('click', () => {
                const tc = btn.getAttribute('data-tc');
                showPatientHistory(tc);
            });
        });
        lucide.createIcons();
    }

    function showPatientHistory(tc) {
        const patient = db.customers.find(c => c.tc === tc);
        if (!patient) return;

        const patientPrescriptions = db.prescriptions.filter(p => p.customerTc === tc);
        const modalBody = document.getElementById('patient-history-modal-body');
        const modal = document.getElementById('patient-history-modal');

        let historyHtml = '';
        if (patientPrescriptions.length === 0) {
            historyHtml = `<p class="text-muted" style="padding: 1rem 0;">Hastanın sistemde kayıtlı geçmiş reçetesi bulunmamaktadır.</p>`;
        } else {
            patientPrescriptions.forEach(p => {
                let itemsHtml = '';
                p.items.forEach(item => {
                    itemsHtml += `<li>- ${item.name} (${item.qty} kutu)</li>`;
                });

                historyHtml += `
                    <div style="background: rgba(255,255,255,0.02); border: 1px solid var(--border-color); border-radius: var(--radius-md); padding: 1rem; margin-bottom: 1rem;">
                        <div style="display:flex; justify-content:space-between; align-items:center; margin-bottom: 0.5rem;">
                            <strong>${p.protocol}</strong>
                            <span class="badge ${p.status === 'BEKLEMEDE' ? 'warning' : 'success'}">${p.status}</span>
                        </div>
                        <p style="font-size: 0.85rem; color: var(--text-secondary);">Tarih: ${p.date}</p>
                        <p style="font-size: 0.85rem; color: var(--text-secondary);">Teşhis: ${p.diagnosis}</p>
                        <p style="font-size: 0.85rem; color: var(--text-secondary);">Doktor: ${p.doctorName}</p>
                        <ul style="list-style: none; padding-left: 0; margin-top: 0.5rem; font-size: 0.9rem;">
                            ${itemsHtml}
                        </ul>
                    </div>
                `;
            });
        }

        modalBody.innerHTML = `
            <div style="margin-bottom: 1.5rem;">
                <h3 style="font-size: 1.2rem; color: var(--primary);">${patient.fullName}</h3>
                <p class="text-muted">TC Kimlik: ${patient.tc} | Doğum Tarihi: ${patient.dob} | Cinsiyet: ${patient.gender}</p>
            </div>
            <h4 style="margin-bottom: 1rem; border-bottom: 1px solid var(--border-color); padding-bottom: 0.5rem; display: flex; justify-content: space-between; align-items: center;">
                E-Reçeteleri ve Karşılanma Durumu:
                <button class="btn btn-primary btn-sm" id="open-add-presc-btn" data-tc="${tc}"><i data-lucide="plus"></i> Yeni Reçete Ekle</button>
            </h4>
            <div style="max-height: 350px; overflow-y:auto;">
                ${historyHtml}
            </div>
        `;

        modal.querySelector('h2').innerText = 'Hasta Reçete & İlaç Geçmişi';
        modal.classList.add('active');
        lucide.createIcons();

        document.getElementById('open-add-presc-btn').addEventListener('click', () => {
            openAddPrescriptionModal(tc);
        });
    }

    // -------------------------------------------------------------
    // 9.1 YENI RECETE EKLEME
    // -------------------------------------------------------------
    const addPrescModal = document.getElementById('add-prescription-modal');
    const closeAddPrescModalBtn = document.getElementById('close-add-prescription-modal');
    const cancelAddPrescBtn = document.getElementById('cancel-add-prescription');
    const addPrescForm = document.getElementById('add-prescription-form');
    const addPrescItemBtn = document.getElementById('add-presc-item-btn');
    const newPrescItemsList = document.getElementById('new-presc-items-list');
    const newPrescEmptyMsg = document.getElementById('new-presc-empty-msg');

    let currentNewPrescItems = [];

    function openAddPrescriptionModal(tc) {
        document.getElementById('new-presc-tc').value = tc;

        // Doldur: Doktorlar
        const doctorSelect = document.getElementById('new-presc-doctor');
        doctorSelect.innerHTML = db.doctors.map(d => `<option value="${d.id}">${d.name}</option>`).join('');

        // Doldur: Teshisler
        const diagnosisSelect = document.getElementById('new-presc-diagnosis');
        diagnosisSelect.innerHTML = db.diagnoses.map(d => `<option value="${d.id}">${d.name}</option>`).join('');

        // Doldur: Urunler (sadece ilaclar vs)
        const productSelect = document.getElementById('new-presc-product');
        productSelect.innerHTML = db.products.map(p => `<option value="${p.id}">${p.name} (Stok: ${p.qty})</option>`).join('');

        // Protokol no rastgele uret
        document.getElementById('new-presc-protocol').value = 'REC-' + new Date().getFullYear() + '-' + Math.floor(Math.random() * 9000 + 1000);

        currentNewPrescItems = [];
        renderNewPrescItems();
        addPrescModal.classList.add('active');
    }

    function closeAddPrescriptionModal() {
        addPrescModal.classList.remove('active');
        addPrescForm.reset();
        currentNewPrescItems = [];
    }

    closeAddPrescModalBtn.addEventListener('click', closeAddPrescriptionModal);
    cancelAddPrescBtn.addEventListener('click', closeAddPrescriptionModal);

    addPrescItemBtn.addEventListener('click', () => {
        const prodSelect = document.getElementById('new-presc-product');
        const prodId = parseInt(prodSelect.value);
        const prodName = prodSelect.options[prodSelect.selectedIndex].text.split(' (')[0];

        if (!currentNewPrescItems.some(i => i.productId === prodId)) {
            currentNewPrescItems.push({ productId: prodId, name: prodName });
            renderNewPrescItems();
        } else {
            alert('Bu ilaç zaten listeye eklenmiş!');
        }
    });

    function renderNewPrescItems() {
        if (currentNewPrescItems.length === 0) {
            newPrescEmptyMsg.style.display = 'block';
            const items = newPrescItemsList.querySelectorAll('.presc-added-item');
            items.forEach(el => el.remove());
        } else {
            newPrescEmptyMsg.style.display = 'none';
            const items = newPrescItemsList.querySelectorAll('.presc-added-item');
            items.forEach(el => el.remove());

            currentNewPrescItems.forEach(item => {
                const li = document.createElement('li');
                li.className = 'presc-added-item';
                li.style = 'display:flex; justify-content:space-between; padding:0.5rem; background:rgba(0,0,0,0.1); margin-bottom:0.25rem; border-radius:4px;';
                li.innerHTML = `
                    <span>${item.name}</span>
                    <button type="button" class="btn btn-sm btn-danger remove-presc-item-btn" data-id="${item.productId}" style="padding:0.1rem 0.4rem;">Sil</button>
                `;
                newPrescItemsList.appendChild(li);
            });

            document.querySelectorAll('.remove-presc-item-btn').forEach(btn => {
                btn.addEventListener('click', (e) => {
                    const id = parseInt(e.target.getAttribute('data-id'));
                    currentNewPrescItems = currentNewPrescItems.filter(i => i.productId !== id);
                    renderNewPrescItems();
                });
            });
        }
    }

    addPrescForm.addEventListener('submit', (e) => {
        e.preventDefault();
        if (currentNewPrescItems.length === 0) {
            alert('Reçeteye en az bir ilaç eklemelisiniz!');
            return;
        }

        const tc = document.getElementById('new-presc-tc').value;
        const doctorId = document.getElementById('new-presc-doctor').value;
        const diagnosisId = document.getElementById('new-presc-diagnosis').value;
        const protocol = document.getElementById('new-presc-protocol').value || null;

        fetch(`${API_URL}/prescriptions`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
                tc,
                doctorId,
                diagnosisId,
                protocol,
                items: currentNewPrescItems
            })
        })
            .then(res => res.json())
            .then(async response => {
                if (response.success) {
                    addAlert('success', `Yeni reçete kaydedildi. Protokol: ${protocol}`);
                    closeAddPrescriptionModal();
                    await fetchData();
                    renderPatientsList();
                    showPatientHistory(tc); // History modalini yenile
                } else {
                    alert('Reçete eklenemedi: ' + response.error);
                }
            })
            .catch(err => {
                console.error(err);
                alert('Bağlantı hatası oluştu!');
            });
    });

    // -------------------------------------------------------------
    // 10. İLK AÇILIŞ TAB YÜKLEMELERİ
    // -------------------------------------------------------------
    async function renderTabContent(tabId) {
        await fetchData(); // Sekme değiştiğinde en güncel Oracle verilerini çek

        if (tabId === 'dashboard') {
            renderDashboardKPIs();
            renderDashboardNotes();
            renderNotifications();
            initSalesChart();
        } else if (tabId === 'sales') {
            renderSalesProducts();
            renderCart();
        } else if (tabId === 'prescriptions') {
            renderPrescriptionsList();
            prescResultContainer.style.display = 'none';
            prescSearchInput.value = '';
        } else if (tabId === 'stock') {
            renderStockList();
        } else if (tabId === 'patients') {
            renderPatientsList();
        }
    }

    // İlk yüklemede verileri çek ve dashboard'u çiz
    fetchData().then(() => {
        renderTabContent('dashboard');
    });
});
