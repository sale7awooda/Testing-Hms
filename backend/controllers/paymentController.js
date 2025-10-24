const { runQuery, getQuery, getOne, getDb } = require('../config/database');

const paymentController = {
  processPayment: async (req, res) => {
    try {
      const { bill_id, amount, payment_method, payment_date, reference_number, notes } = req.body;
      
      if (!bill_id || !amount || !payment_method || !payment_date) {
        return res.status(400).json({ error: 'Bill ID, amount, payment method, and date are required' });
      }

      // Check if bill exists and get its details
      const bill = await getOne(
        `SELECT b.*, p.full_name, p.patient_id 
         FROM bills b 
         JOIN patients p ON b.patient_id = p.id 
         WHERE b.id = ?`,
        [bill_id]
      );

      if (!bill) {
        return res.status(404).json({ error: 'Bill not found' });
      }

      if (bill.status === 'paid') {
        return res.status(400).json({ error: 'Bill is already paid' });
      }

      const db = await getDb();
      
      return new Promise((resolve, reject) => {
        db.run('BEGIN TRANSACTION', (beginErr) => {
          if (beginErr) return reject(beginErr);

          // Insert payment
          db.run(
            `INSERT INTO payments (bill_id, amount, payment_method, payment_date, reference_number, notes, status) 
             VALUES (?, ?, ?, ?, ?, ?, "completed")`,
            [bill_id, amount, payment_method, payment_date, reference_number, notes],
            function(insertErr) {
              if (insertErr) {
                db.run('ROLLBACK', () => reject(insertErr));
                return;
              }

              const paymentId = this.lastID;

              // Update bill status if full amount is paid
              db.run(
                `UPDATE bills 
                 SET status = "paid", paid_date = ?, updated_at = datetime("now")
                 WHERE id = ? AND (SELECT COALESCE(SUM(amount), 0) FROM payments WHERE bill_id = ?) >= total_amount`,
                [payment_date, bill_id, bill_id],
                function(updateErr) {
                  if (updateErr) {
                    db.run('ROLLBACK', () => reject(updateErr));
                    return;
                  }

                  db.run('COMMIT', (commitErr) => {
                    if (commitErr) {
                      db.run('ROLLBACK', () => reject(commitErr));
                      return;
                    }

                    // Fetch complete payment with bill details
                    getOne(
                      `SELECT p.*, b.total_amount, b.bill_date, b.patient_id,
                              pt.full_name as patient_name, pt.patient_id as patient_number
                       FROM payments p 
                       JOIN bills b ON p.bill_id = b.id 
                       JOIN patients pt ON b.patient_id = pt.id 
                       WHERE p.id = ?`,
                      [paymentId]
                    ).then(payment => {
                      res.status(201).json({
                        message: 'Payment processed successfully',
                        payment
                      });
                      resolve();
                    }).catch(reject);
                  });
                }
              );
            }
          );
        });
      });

    } catch (error) {
      console.error('Process payment error:', error);
      res.status(500).json({ 
        error: 'Server error processing payment',
        details: error.message 
      });
    }
  },

  getPayments: async (req, res) => {
    try {
      const { page = 1, limit = 10, patient_id, payment_method, start_date, end_date } = req.query;
      const offset = (page - 1) * limit;

      let query = `
        SELECT p.*, b.total_amount, b.bill_date, b.patient_id,
               pt.full_name as patient_name, pt.patient_id as patient_number
        FROM payments p 
        JOIN bills b ON p.bill_id = b.id 
        JOIN patients pt ON b.patient_id = pt.id 
        WHERE 1=1
      `;
      let countQuery = `
        SELECT COUNT(*) as total 
        FROM payments p 
        JOIN bills b ON p.bill_id = b.id 
        WHERE 1=1
      `;
      const params = [];

      if (patient_id) {
        query += ' AND b.patient_id = ?';
        countQuery += ' AND b.patient_id = ?';
        params.push(patient_id);
      }

      if (payment_method) {
        query += ' AND p.payment_method = ?';
        countQuery += ' AND p.payment_method = ?';
        params.push(payment_method);
      }

      if (start_date) {
        query += ' AND p.payment_date >= ?';
        countQuery += ' AND p.payment_date >= ?';
        params.push(start_date);
      }

      if (end_date) {
        query += ' AND p.payment_date <= ?';
        countQuery += ' AND p.payment_date <= ?';
        params.push(end_date);
      }

      query += ' ORDER BY p.payment_date DESC LIMIT ? OFFSET ?';
      params.push(parseInt(limit), offset);

      const [payments, countResult] = await Promise.all([
        getQuery(query, params),
        getQuery(countQuery, params)
      ]);

      res.json({
        payments,
        pagination: {
          page: parseInt(page),
          limit: parseInt(limit),
          total: countResult[0].total,
          pages: Math.ceil(countResult[0].total / limit)
        }
      });

    } catch (error) {
      console.error('Get payments error:', error);
      res.status(500).json({ 
        error: 'Server error fetching payments',
        details: error.message 
      });
    }
  },

  getPaymentStats: async (req, res) => {
    try {
      const today = new Date().toISOString().split('T')[0];
      const currentMonth = new Date().toISOString().slice(0, 7);
      
      const [todayResult, monthResult, methodsResult, dailyResult] = await Promise.all([
        getQuery('SELECT COUNT(*) as count, COALESCE(SUM(amount), 0) as amount FROM payments WHERE payment_date = ?', [today]),
        getQuery('SELECT COUNT(*) as count, COALESCE(SUM(amount), 0) as amount FROM payments WHERE strftime("%Y-%m", payment_date) = ?', [currentMonth]),
        getQuery('SELECT payment_method, COUNT(*) as count, COALESCE(SUM(amount), 0) as amount FROM payments GROUP BY payment_method'),
        getQuery(`SELECT payment_date, COALESCE(SUM(amount), 0) as amount 
                  FROM payments 
                  WHERE payment_date >= date('now', '-30 days') 
                  GROUP BY payment_date 
                  ORDER BY payment_date`)
      ]);

      res.json({
        today: {
          count: todayResult[0].count,
          amount: todayResult[0].amount
        },
        this_month: {
          count: monthResult[0].count,
          amount: monthResult[0].amount
        },
        by_method: methodsResult,
        daily_revenue: dailyResult
      });
    } catch (error) {
      console.error('Get payment stats error:', error);
      res.status(500).json({ 
        error: 'Server error fetching payment stats',
        details: error.message 
      });
    }
  },

  generateReceipt: async (req, res) => {
    try {
      const { id } = req.params;

      const payment = await getOne(
        `SELECT p.*, b.total_amount, b.bill_date, b.items_description,
                pt.full_name as patient_name, pt.patient_id as patient_number, 
                pt.phone, pt.address,
                (SELECT SUM(amount) FROM payments WHERE bill_id = b.id) as total_paid
         FROM payments p 
         JOIN bills b ON p.bill_id = b.id 
         JOIN patients pt ON b.patient_id = pt.id 
         WHERE p.id = ?`,
        [id]
      );

      if (!payment) {
        return res.status(404).json({ error: 'Payment not found' });
      }

      // Get bill items for detailed receipt
      const items = await getQuery(
        'SELECT * FROM bill_items WHERE bill_id = ?',
        [payment.bill_id]
      );

      res.json({
        receipt: {
          ...payment,
          items,
          balance: payment.total_amount - payment.total_paid
        }
      });

    } catch (error) {
      console.error('Generate receipt error:', error);
      res.status(500).json({ 
        error: 'Server error generating receipt',
        details: error.message 
      });
    }
  }
};

module.exports = paymentController;