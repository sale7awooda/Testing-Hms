// const { runQuery, getQuery, getOne } = require('../config/database');

// const billingController = {
//   createBilling: async (req, res) => {
//     try {
//       const { patientId, items, paymentMethod = 'cash', paymentReference = '' } = req.body;

//       // Calculate total amount
//       const totalAmount = items.reduce((sum, item) => sum + (item.quantity * item.unitPrice), 0);

//       // Start transaction
//       const billingResult = await runQuery(
//         `INSERT INTO billing (patient_id, total_amount, payment_method, payment_reference) 
//          VALUES (?, ?, ?, ?)`,
//         [patientId, totalAmount, paymentMethod, paymentReference]
//       );

//       // Insert billing items
//       for (const item of items) {
//         await runQuery(
//           `INSERT INTO billing_items (billing_id, description, quantity, unit_price, total_price) 
//            VALUES (?, ?, ?, ?, ?)`,
//           [billingResult.id, item.description, item.quantity, item.unitPrice, item.quantity * item.unitPrice]
//         );
//       }

//       // Get created billing with details
//       const billings = await getQuery(`
//         SELECT b.*, p.full_name as patient_name, p.patient_id, p.phone, p.insurance_details,
//                (SELECT GROUP_CONCAT(description || ' (' || quantity || ' x ' || unit_price || ')') 
//                 FROM billing_items WHERE billing_id = b.id) as items_description
//         FROM billing b
//         LEFT JOIN patients p ON b.patient_id = p.id
//         WHERE b.id = ?
//       `, [billingResult.id]);

//       const billingItems = await getQuery(`
//         SELECT * FROM billing_items WHERE billing_id = ?
//       `, [billingResult.id]);

//       res.status(201).json({
//         message: 'Billing created successfully',
//         billing: { ...billings[0], items: billingItems }
//       });
//     } catch (error) {
//       console.error('Create billing error:', error);
//       res.status(500).json({ error: 'Server error creating billing' });
//     }
//   },

//   getBillings: async (req, res) => {
//     try {
//       const { patientId, isPaid, startDate, endDate, page = 1, limit = 50 } = req.query;
//       const offset = (page - 1) * limit;

//       let query = `
//         SELECT b.*, p.full_name as patient_name, p.patient_id
//         FROM billing b
//         LEFT JOIN patients p ON b.patient_id = p.id
//         WHERE 1=1
//       `;
//       let countQuery = `SELECT COUNT(*) as total FROM billing b WHERE 1=1`;
//       const params = [];

//       if (patientId) {
//         query += ` AND b.patient_id = ?`;
//         countQuery += ` AND b.patient_id = ?`;
//         params.push(patientId);
//       }

//       if (isPaid !== undefined) {
//         query += ` AND b.is_paid = ?`;
//         countQuery += ` AND b.is_paid = ?`;
//         params.push(isPaid === 'true' ? 1 : 0);
//       }

//       if (startDate) {
//         query += ` AND DATE(b.billing_date) >= ?`;
//         countQuery += ` AND DATE(b.billing_date) >= ?`;
//         params.push(startDate);
//       }

//       if (endDate) {
//         query += ` AND DATE(b.billing_date) <= ?`;
//         countQuery += ` AND DATE(b.billing_date) <= ?`;
//         params.push(endDate);
//       }

//       query += ` ORDER BY b.billing_date DESC LIMIT ? OFFSET ?`;
//       params.push(parseInt(limit), offset);

//       const billings = await getQuery(query, params);
//       const countResult = await getQuery(countQuery, params.slice(0, params.length - 2));

//       // Get items for each billing
//       for (let billing of billings) {
//         const items = await getQuery('SELECT * FROM billing_items WHERE billing_id = ?', [billing.id]);
//         billing.items = items;
//       }

//       res.json({
//         billings,
//         pagination: {
//           page: parseInt(page),
//           limit: parseInt(limit),
//           total: countResult[0].total,
//           pages: Math.ceil(countResult[0].total / limit)
//         }
//       });
//     } catch (error) {
//       console.error('Get billings error:', error);
//       res.status(500).json({ error: 'Server error fetching billings' });
//     }
//   },

//   getBilling: async (req, res) => {
//     try {
//       const { id } = req.params;

//       const billings = await getQuery(`
//         SELECT b.*, p.full_name as patient_name, p.patient_id, p.phone, p.address, p.insurance_details
//         FROM billing b
//         LEFT JOIN patients p ON b.patient_id = p.id
//         WHERE b.id = ?
//       `, [id]);

//       if (billings.length === 0) {
//         return res.status(404).json({ error: 'Billing not found' });
//       }

//       const billingItems = await getQuery('SELECT * FROM billing_items WHERE billing_id = ?', [id]);

//       res.json({ ...billings[0], items: billingItems });
//     } catch (error) {
//       console.error('Get billing error:', error);
//       res.status(500).json({ error: 'Server error fetching billing' });
//     }
//   },

//   updateBillingPayment: async (req, res) => {
//     try {
//       const { id } = req.params;
//       const { paidAmount, paymentMethod, paymentReference } = req.body;

//       const billing = await getOne('SELECT * FROM billing WHERE id = ?', [id]);
//       if (!billing) {
//         return res.status(404).json({ error: 'Billing not found' });
//       }

//       const newPaidAmount = parseFloat(paidAmount) || 0;
//       const totalPaid = parseFloat(billing.paid_amount) + newPaidAmount;
//       const isPaid = totalPaid >= parseFloat(billing.total_amount);

//       const result = await runQuery(
//         `UPDATE billing SET paid_amount = ?, payment_method = ?, payment_reference = ?,
//          payment_date = datetime("now"), is_paid = ? WHERE id = ?`,
//         [totalPaid, paymentMethod, paymentReference, isPaid ? 1 : 0, id]
//       );

//       if (result.changes === 0) {
//         return res.status(404).json({ error: 'Billing not found' });
//       }

//       const updatedBilling = await getOne('SELECT * FROM billing WHERE id = ?', [id]);
//       res.json({
//         message: 'Payment updated successfully',
//         billing: updatedBilling
//       });
//     } catch (error) {
//       console.error('Update billing payment error:', error);
//       res.status(500).json({ error: 'Server error updating payment' });
//     }
//   },

//   deleteBilling: async (req, res) => {
//     try {
//       const { id } = req.params;

//       // Delete billing items first (cascade)
//       await runQuery('DELETE FROM billing_items WHERE billing_id = ?', [id]);
      
//       const result = await runQuery('DELETE FROM billing WHERE id = ?', [id]);

//       if (result.changes === 0) {
//         return res.status(404).json({ error: 'Billing not found' });
//       }

//       res.json({ message: 'Billing deleted successfully' });
//     } catch (error) {
//       console.error('Delete billing error:', error);
//       res.status(500).json({ error: 'Server error deleting billing' });
//     }
//   },

//   getFinancialSummary: async (req, res) => {
//     try {
//       const { startDate, endDate } = req.query;

//       let dateFilter = '';
//       const params = [];

//       if (startDate && endDate) {
//         dateFilter = 'WHERE DATE(billing_date) BETWEEN ? AND ?';
//         params.push(startDate, endDate);
//       }

//       const summary = await getQuery(`
//         SELECT 
//           COUNT(*) as total_bills,
//           SUM(total_amount) as total_revenue,
//           SUM(paid_amount) as total_collected,
//           SUM(CASE WHEN is_paid = 1 THEN total_amount ELSE 0 END) as paid_amount,
//           SUM(CASE WHEN is_paid = 0 THEN total_amount ELSE 0 END) as pending_amount
//         FROM billing 
//         ${dateFilter}
//       `, params);

//       const paymentMethods = await getQuery(`
//         SELECT 
//           payment_method,
//           COUNT(*) as bill_count,
//           SUM(total_amount) as total_amount
//         FROM billing 
//         ${dateFilter}
//         GROUP BY payment_method
//       `, params);

//       res.json({
//         summary: summary[0],
//         paymentMethods
//       });
//     } catch (error) {
//       console.error('Get financial summary error:', error);
//       res.status(500).json({ error: 'Server error fetching financial summary' });
//     }
//   }
// };

// module.exports = billingController;
//? new file
const { runQuery, getQuery, getOne, getDb } = require('../config/database');

const billingController = {
  createBill: async (req, res) => {
    try {
      const { patient_id, bill_date, due_date, items, total_amount, notes } = req.body;
      
      if (!patient_id || !bill_date || !due_date || !items || !total_amount) {
        return res.status(400).json({ error: 'Patient ID, dates, items, and total amount are required' });
      }

      // Check if patient exists
      const patient = await getOne('SELECT * FROM patients WHERE id = ?', [patient_id]);
      if (!patient) {
        return res.status(404).json({ error: 'Patient not found' });
      }

      const db = await getDb();
      
      return new Promise((resolve, reject) => {
        db.run('BEGIN TRANSACTION', (beginErr) => {
          if (beginErr) return reject(beginErr);

          // Insert bill
          db.run(
            `INSERT INTO bills (patient_id, bill_date, due_date, total_amount, notes, status) 
             VALUES (?, ?, ?, ?, ?, "pending")`,
            [patient_id, bill_date, due_date, total_amount, notes],
            function(insertErr) {
              if (insertErr) {
                db.run('ROLLBACK', () => reject(insertErr));
                return;
              }

              const billId = this.lastID;

              // Insert bill items
              const itemQueries = items.map(item => {
                return new Promise((itemResolve, itemReject) => {
                  db.run(
                    `INSERT INTO bill_items (bill_id, description, quantity, unit_price, amount) 
                     VALUES (?, ?, ?, ?, ?)`,
                    [billId, item.description, item.quantity, item.unit_price, item.amount],
                    itemReject
                  );
                });
              });

              Promise.all(itemQueries)
                .then(() => {
                  db.run('COMMIT', (commitErr) => {
                    if (commitErr) {
                      db.run('ROLLBACK', () => reject(commitErr));
                      return;
                    }

                    // Fetch complete bill with items
                    getOne(
                      `SELECT b.*, p.full_name, p.patient_id,
                              (SELECT GROUP_CONCAT(description || ' (' || quantity || ' x ' || unit_price || ')') 
                               FROM bill_items WHERE bill_id = b.id) as item_details
                       FROM bills b 
                       JOIN patients p ON b.patient_id = p.id 
                       WHERE b.id = ?`,
                      [billId]
                    ).then(bill => {
                      res.status(201).json({
                        message: 'Bill created successfully',
                        bill
                      });
                      resolve();
                    }).catch(reject);
                  });
                })
                .catch(error => {
                  db.run('ROLLBACK', () => reject(error));
                });
            }
          );
        });
      });

    } catch (error) {
      console.error('Create bill error:', error);
      res.status(500).json({ 
        error: 'Server error creating bill',
        details: error.message 
      });
    }
  },

  getBills: async (req, res) => {
    try {
      const { page = 1, limit = 10, status, patient_id } = req.query;
      const offset = (page - 1) * limit;

      let query = `
        SELECT b.*, p.full_name, p.patient_id,
               (SELECT SUM(amount) FROM bill_items WHERE bill_id = b.id) as calculated_total
        FROM bills b 
        JOIN patients p ON b.patient_id = p.id 
        WHERE 1=1
      `;
      let countQuery = `
        SELECT COUNT(*) as total 
        FROM bills b 
        WHERE 1=1
      `;
      const params = [];

      if (status) {
        query += ' AND b.status = ?';
        countQuery += ' AND b.status = ?';
        params.push(status);
      }

      if (patient_id) {
        query += ' AND b.patient_id = ?';
        countQuery += ' AND b.patient_id = ?';
        params.push(patient_id);
      }

      query += ' ORDER BY b.bill_date DESC LIMIT ? OFFSET ?';
      params.push(parseInt(limit), offset);

      const [bills, countResult] = await Promise.all([
        getQuery(query, params),
        getQuery(countQuery, params)
      ]);

      res.json({
        bills,
        pagination: {
          page: parseInt(page),
          limit: parseInt(limit),
          total: countResult[0].total,
          pages: Math.ceil(countResult[0].total / limit)
        }
      });

    } catch (error) {
      console.error('Get bills error:', error);
      res.status(500).json({ 
        error: 'Server error fetching bills',
        details: error.message 
      });
    }
  },

  getBillDetails: async (req, res) => {
    try {
      const { id } = req.params;

      const [bill, items] = await Promise.all([
        getOne(
          `SELECT b.*, p.full_name, p.patient_id, p.phone, p.address
           FROM bills b 
           JOIN patients p ON b.patient_id = p.id 
           WHERE b.id = ?`,
          [id]
        ),
        getQuery(
          'SELECT * FROM bill_items WHERE bill_id = ? ORDER BY id',
          [id]
        )
      ]);

      if (!bill) {
        return res.status(404).json({ error: 'Bill not found' });
      }

      res.json({
        bill: {
          ...bill,
          items
        }
      });

    } catch (error) {
      console.error('Get bill details error:', error);
      res.status(500).json({ 
        error: 'Server error fetching bill details',
        details: error.message 
      });
    }
  },

  updateBillStatus: async (req, res) => {
    try {
      const { id } = req.params;
      const { status } = req.body;

      const validStatuses = ['pending', 'paid', 'overdue', 'cancelled'];
      if (!validStatuses.includes(status)) {
        return res.status(400).json({ 
          error: `Invalid status. Must be one of: ${validStatuses.join(', ')}` 
        });
      }

      const result = await runQuery(
        'UPDATE bills SET status = ?, updated_at = datetime("now") WHERE id = ?',
        [status, id]
      );

      if (result.changes === 0) {
        return res.status(404).json({ error: 'Bill not found' });
      }

      const bill = await getOne(
        `SELECT b.*, p.full_name, p.patient_id
         FROM bills b 
         JOIN patients p ON b.patient_id = p.id 
         WHERE b.id = ?`,
        [id]
      );

      res.json({
        message: 'Bill status updated successfully',
        bill
      });

    } catch (error) {
      console.error('Update bill status error:', error);
      res.status(500).json({ 
        error: 'Server error updating bill status',
        details: error.message 
      });
    }
  },

  getBillingStats: async (req, res) => {
    try {
      const [pendingResult, paidResult, overdueResult, totalRevenueResult] = await Promise.all([
        getQuery('SELECT COUNT(*) as count, COALESCE(SUM(total_amount), 0) as amount FROM bills WHERE status = "pending"'),
        getQuery('SELECT COUNT(*) as count, COALESCE(SUM(total_amount), 0) as amount FROM bills WHERE status = "paid"'),
        getQuery('SELECT COUNT(*) as count, COALESCE(SUM(total_amount), 0) as amount FROM bills WHERE status = "overdue"'),
        getQuery('SELECT COALESCE(SUM(total_amount), 0) as amount FROM bills WHERE status = "paid"')
      ]);

      res.json({
        pending: {
          count: pendingResult[0].count,
          amount: pendingResult[0].amount
        },
        paid: {
          count: paidResult[0].count,
          amount: paidResult[0].amount
        },
        overdue: {
          count: overdueResult[0].count,
          amount: overdueResult[0].amount
        },
        total_revenue: totalRevenueResult[0].amount
      });
    } catch (error) {
      console.error('Get billing stats error:', error);
      res.status(500).json({ 
        error: 'Server error fetching billing stats',
        details: error.message 
      });
    }
  }
};

module.exports = billingController;