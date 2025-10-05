const { runQuery, getQuery, getOne } = require('../config/database');

const billingController = {
  createBilling: async (req, res) => {
    try {
      const { patientId, items, paymentMethod = 'cash', paymentReference = '' } = req.body;

      // Calculate total amount
      const totalAmount = items.reduce((sum, item) => sum + (item.quantity * item.unitPrice), 0);

      // Start transaction
      const billingResult = await runQuery(
        `INSERT INTO billing (patient_id, total_amount, payment_method, payment_reference) 
         VALUES (?, ?, ?, ?)`,
        [patientId, totalAmount, paymentMethod, paymentReference]
      );

      // Insert billing items
      for (const item of items) {
        await runQuery(
          `INSERT INTO billing_items (billing_id, description, quantity, unit_price, total_price) 
           VALUES (?, ?, ?, ?, ?)`,
          [billingResult.id, item.description, item.quantity, item.unitPrice, item.quantity * item.unitPrice]
        );
      }

      // Get created billing with details
      const billings = await getQuery(`
        SELECT b.*, p.full_name as patient_name, p.patient_id, p.phone, p.insurance_details,
               (SELECT GROUP_CONCAT(description || ' (' || quantity || ' x ' || unit_price || ')') 
                FROM billing_items WHERE billing_id = b.id) as items_description
        FROM billing b
        LEFT JOIN patients p ON b.patient_id = p.id
        WHERE b.id = ?
      `, [billingResult.id]);

      const billingItems = await getQuery(`
        SELECT * FROM billing_items WHERE billing_id = ?
      `, [billingResult.id]);

      res.status(201).json({
        message: 'Billing created successfully',
        billing: { ...billings[0], items: billingItems }
      });
    } catch (error) {
      console.error('Create billing error:', error);
      res.status(500).json({ error: 'Server error creating billing' });
    }
  },

  getBillings: async (req, res) => {
    try {
      const { patientId, isPaid, startDate, endDate, page = 1, limit = 50 } = req.query;
      const offset = (page - 1) * limit;

      let query = `
        SELECT b.*, p.full_name as patient_name, p.patient_id
        FROM billing b
        LEFT JOIN patients p ON b.patient_id = p.id
        WHERE 1=1
      `;
      let countQuery = `SELECT COUNT(*) as total FROM billing b WHERE 1=1`;
      const params = [];

      if (patientId) {
        query += ` AND b.patient_id = ?`;
        countQuery += ` AND b.patient_id = ?`;
        params.push(patientId);
      }

      if (isPaid !== undefined) {
        query += ` AND b.is_paid = ?`;
        countQuery += ` AND b.is_paid = ?`;
        params.push(isPaid === 'true' ? 1 : 0);
      }

      if (startDate) {
        query += ` AND DATE(b.billing_date) >= ?`;
        countQuery += ` AND DATE(b.billing_date) >= ?`;
        params.push(startDate);
      }

      if (endDate) {
        query += ` AND DATE(b.billing_date) <= ?`;
        countQuery += ` AND DATE(b.billing_date) <= ?`;
        params.push(endDate);
      }

      query += ` ORDER BY b.billing_date DESC LIMIT ? OFFSET ?`;
      params.push(parseInt(limit), offset);

      const billings = await getQuery(query, params);
      const countResult = await getQuery(countQuery, params.slice(0, params.length - 2));

      // Get items for each billing
      for (let billing of billings) {
        const items = await getQuery('SELECT * FROM billing_items WHERE billing_id = ?', [billing.id]);
        billing.items = items;
      }

      res.json({
        billings,
        pagination: {
          page: parseInt(page),
          limit: parseInt(limit),
          total: countResult[0].total,
          pages: Math.ceil(countResult[0].total / limit)
        }
      });
    } catch (error) {
      console.error('Get billings error:', error);
      res.status(500).json({ error: 'Server error fetching billings' });
    }
  },

  getBilling: async (req, res) => {
    try {
      const { id } = req.params;

      const billings = await getQuery(`
        SELECT b.*, p.full_name as patient_name, p.patient_id, p.phone, p.address, p.insurance_details
        FROM billing b
        LEFT JOIN patients p ON b.patient_id = p.id
        WHERE b.id = ?
      `, [id]);

      if (billings.length === 0) {
        return res.status(404).json({ error: 'Billing not found' });
      }

      const billingItems = await getQuery('SELECT * FROM billing_items WHERE billing_id = ?', [id]);

      res.json({ ...billings[0], items: billingItems });
    } catch (error) {
      console.error('Get billing error:', error);
      res.status(500).json({ error: 'Server error fetching billing' });
    }
  },

  updateBillingPayment: async (req, res) => {
    try {
      const { id } = req.params;
      const { paidAmount, paymentMethod, paymentReference } = req.body;

      const billing = await getOne('SELECT * FROM billing WHERE id = ?', [id]);
      if (!billing) {
        return res.status(404).json({ error: 'Billing not found' });
      }

      const newPaidAmount = parseFloat(paidAmount) || 0;
      const totalPaid = parseFloat(billing.paid_amount) + newPaidAmount;
      const isPaid = totalPaid >= parseFloat(billing.total_amount);

      const result = await runQuery(
        `UPDATE billing SET paid_amount = ?, payment_method = ?, payment_reference = ?,
         payment_date = datetime("now"), is_paid = ? WHERE id = ?`,
        [totalPaid, paymentMethod, paymentReference, isPaid ? 1 : 0, id]
      );

      if (result.changes === 0) {
        return res.status(404).json({ error: 'Billing not found' });
      }

      const updatedBilling = await getOne('SELECT * FROM billing WHERE id = ?', [id]);
      res.json({
        message: 'Payment updated successfully',
        billing: updatedBilling
      });
    } catch (error) {
      console.error('Update billing payment error:', error);
      res.status(500).json({ error: 'Server error updating payment' });
    }
  },

  deleteBilling: async (req, res) => {
    try {
      const { id } = req.params;

      // Delete billing items first (cascade)
      await runQuery('DELETE FROM billing_items WHERE billing_id = ?', [id]);
      
      const result = await runQuery('DELETE FROM billing WHERE id = ?', [id]);

      if (result.changes === 0) {
        return res.status(404).json({ error: 'Billing not found' });
      }

      res.json({ message: 'Billing deleted successfully' });
    } catch (error) {
      console.error('Delete billing error:', error);
      res.status(500).json({ error: 'Server error deleting billing' });
    }
  },

  getFinancialSummary: async (req, res) => {
    try {
      const { startDate, endDate } = req.query;

      let dateFilter = '';
      const params = [];

      if (startDate && endDate) {
        dateFilter = 'WHERE DATE(billing_date) BETWEEN ? AND ?';
        params.push(startDate, endDate);
      }

      const summary = await getQuery(`
        SELECT 
          COUNT(*) as total_bills,
          SUM(total_amount) as total_revenue,
          SUM(paid_amount) as total_collected,
          SUM(CASE WHEN is_paid = 1 THEN total_amount ELSE 0 END) as paid_amount,
          SUM(CASE WHEN is_paid = 0 THEN total_amount ELSE 0 END) as pending_amount
        FROM billing 
        ${dateFilter}
      `, params);

      const paymentMethods = await getQuery(`
        SELECT 
          payment_method,
          COUNT(*) as bill_count,
          SUM(total_amount) as total_amount
        FROM billing 
        ${dateFilter}
        GROUP BY payment_method
      `, params);

      res.json({
        summary: summary[0],
        paymentMethods
      });
    } catch (error) {
      console.error('Get financial summary error:', error);
      res.status(500).json({ error: 'Server error fetching financial summary' });
    }
  }
};

module.exports = billingController;