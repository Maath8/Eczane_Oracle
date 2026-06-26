const oracledb = require('oracledb');
require('dotenv').config();

// Node-oracledb v6+ Thin mode varsayılan olarak etkindir ve Instant Client gerektirmez.
// Sorgu sonuçlarını array yerine nesne (object) formatında döndürür. (örn: { URUN_ID: 1 })
oracledb.outFormat = oracledb.OUT_FORMAT_OBJECT;
oracledb.autoCommit = true; // Insert/Update işlemlerinin otomatik commit edilmesi için

const dbConfig = {
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    connectString: process.env.DB_CONNECTION_STRING
};

/**
 * Oracle veritabanında SQL sorgusu çalıştırır.
 * @param {string} sql SQL sorgu metni
 * @param {object} binds Parametrik binding nesnesi
 * @param {object} options Ek opsiyonlar
 */
async function executeQuery(sql, binds = {}, options = {}) {
    let connection;
    try {
        connection = await oracledb.getConnection(dbConfig);
        const result = await connection.execute(sql, binds, options);
        return result;
    } catch (err) {
        console.error("Veritabanı Sorgu Hatası:", err);
        throw err;
    } finally {
        if (connection) {
            try {
                await connection.close();
            } catch (closeErr) {
                console.error("Bağlantı Kapatma Hatası:", closeErr);
            }
        }
    }
}

module.exports = {
    executeQuery,
    oracledb
};
