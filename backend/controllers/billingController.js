const {
  runQuery,
  getQuery,
  getOne,
  beginTransaction,
  commitTransaction,
  rollbackTransaction
} = require('../config/database');

// Enhanced treasury helper functions
const treasuryHelper = {
  // Record treasury transaction
  recordTransaction: async (transactionData) => {
    try {
      const result = await runQuery(`
        INSERT INTO treasury (
          transaction_type, category, amount, payment_method, reference_number,
          description, billing_id, patient_id, appointment_id, bank_name,
          transaction_date, status, created_by_id, notes
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      `, [
        transactionData.transaction_type,
        transactionData.category,
        transactionData.amount,
        transactionData.payment_method,
        transactionData.reference_number,
        transactionData.description,
        transactionData.billing_id,
        transactionData.patient_id,
        transactionData.appointment_id,
        transactionData.bank_name,
        transactionData.transaction_date,
        transactionData.status || 'completed',
        transactionData.created_by_id,
        transactionData.notes || ''
      ]);

      return result;
    } catch (error) {
      console.error('Error recording treasury transaction:', error);
      throw error;
    }
  },

  // Update cash drawer
  updateCashDrawer: async (date, amount, type, paymentMethod) => {
    try {
      if (paymentMethod === 'cash') {
        const today = date.split('T')[0];
        let cashDrawer = await getOne(
          'SELECT * FROM cash_drawer WHERE date = ? AND status = "open"',
          [today]
        );

        if (!cashDrawer) {
          // Create cash drawer for today if it doesn't exist
          const result = await runQuery(`
            INSERT INTO cash_drawer (date, opening_balance, opened_by_id)
            VALUES (?, 0, 1)
          `, [today]);
          cashDrawer = await getOne('SELECT * FROM cash_drawer WHERE id = ?', [result.lastID]);
        }

        if (type === 'income') {
          await runQuery(`
            UPDATE cash_drawer SET 
              total_cash_sales = total_cash_sales + ?
            WHERE id = ?
          `, [amount, cashDrawer.id]);
        } else if (type === 'expense') {
          await runQuery(`
            UPDATE cash_drawer SET 
              total_cash_refunds = total_cash_refunds + ?
            WHERE id = ?
          `, [amount, cashDrawer.id]);
        }
      }
    } catch (error) {
      console.error('Error updating cash drawer:', error);
      // Don't throw error as it shouldn't fail the main transaction
    }
  },

  // Get current balance
  getCurrentBalance: async () => {
    try {
      const result = await getOne(`
        SELECT 
          COALESCE(SUM(CASE WHEN transaction_type = 'income' THEN amount ELSE 0 END), 0) as total_income,
          COALESCE(SUM(CASE WHEN transaction_type = 'expense' THEN amount ELSE 0 END), 0) as total_expenses,
          COALESCE(SUM(CASE WHEN transaction_type = 'income' THEN amount ELSE -amount END), 0) as net_balance
        FROM treasury 
        WHERE status = 'completed'
      `);
      return result;
    } catch (error) {
      console.error('Error getting current balance:', error);
      return { total_income: 0, total_expenses: 0, net_balance: 0 };
    }
  }
};

// Helper function to generate bill number
const generateBillNumber = async () => {
  try {
    // Get current month and day
    const now = new Date();
    const month = String(now.getMonth() + 1).padStart(2, '0'); // 01-12
    const day = String(now.getDate()).padStart(2, '0'); // 01-31
    const monthDay = `${month}${day}`; // e.g., "1207" for December 7th

    // Get the last bill number for today to increment the sequence
    const lastBill = await getOne(`
      SELECT bill_number FROM billing 
      WHERE bill_number LIKE ? 
      ORDER BY id DESC LIMIT 1
    `, [`BILL-${monthDay}-%`]);

    let sequence = 1; // Start from 001

    if (lastBill) {
      // Extract the sequence number from the last bill
      const lastBillParts = lastBill.bill_number.split('-');
      if (lastBillParts.length === 3) {
        const lastSequence = parseInt(lastBillParts[2]);
        if (!isNaN(lastSequence)) {
          sequence = lastSequence + 1;
        }
      }
    }

    // Format sequence as 3-digit number
    const sequenceStr = String(sequence).padStart(3, '0');

    return `BILL-${monthDay}-${sequenceStr}`;
  } catch (error) {
    console.error('Error generating bill number:', error);
    // Fallback to timestamp-based number if there's an error
    const now = new Date();
    const month = String(now.getMonth() + 1).padStart(2, '0');
    const day = String(now.getDate()).padStart(2, '0');
    return `BILL-${month}${day}-${String(Math.floor(Math.random() * 900) + 100)}`;
  }
};

// Enhanced billing controller with complete treasury integration
const billingController = {
  // Generate bill for appointment with treasury check
  generateBillFromAppointment: async (req, res) => {
    let transactionStarted = false;

    try {
      const { appointment_id } = req.body;
      const user = req.user;

      console.log('💰 Generating bill for appointment:', appointment_id);

      if (!appointment_id) {
        return res.status(400).json({
          success: false,
          error: 'Appointment ID is required'
        });
      }

      // Get appointment details
      const appointment = await getOne(`
        SELECT a.*, p.id as patient_id, p.full_name, p.has_insurance, 
               p.insurance_details, ms.consultation_fee, ms.full_name as staff_name,
               CASE 
                 WHEN EXISTS (SELECT 1 FROM billing WHERE appointment_id = a.id AND payment_status = 'paid') THEN 'paid'
                 WHEN EXISTS (SELECT 1 FROM billing WHERE appointment_id = a.id) THEN 'billed'
                 ELSE 'unbilled'
               END as billing_status
        FROM appointments a
        JOIN patients p ON a.patient_id = p.id
        JOIN medical_staff ms ON a.medical_staff_id = ms.id
        WHERE a.id = ?
      `, [appointment_id]);

      if (!appointment) {
        return res.status(404).json({
          success: false,
          error: 'Appointment not found'
        });
      }

      // Check billing status
      if (appointment.billing_status === 'paid') {
        return res.status(400).json({
          success: false,
          error: 'This appointment already has a paid bill'
        });
      }

      if (appointment.billing_status === 'billed') {
        return res.status(400).json({
          success: false,
          error: 'This appointment already has a bill. Please use the existing bill for payment.'
        });
      }

      await beginTransaction();
      transactionStarted = true;

      // Generate bill number
      const billNumber = await generateBillNumber();

      // Calculate due date (7 days from now)
      const dueDate = new Date();
      dueDate.setDate(dueDate.getDate() + 7);

      const totalAmount = appointment.service_fee || appointment.consultation_fee || 0;
      const finalAmount = totalAmount;

      // Insert bill
      const billResult = await runQuery(`
        INSERT INTO billing (
          patient_id, appointment_id, bill_number, bill_date, due_date,
          total_amount, final_amount, payment_status, created_by_id
        ) VALUES (?, ?, ?, datetime('now'), ?, ?, ?, 'pending', ?)
      `, [
        appointment.patient_id,
        appointment_id,
        billNumber,
        dueDate.toISOString().split('T')[0],
        totalAmount,
        finalAmount,
        user.id
      ]);

      // Add billing item
      await runQuery(`
        INSERT INTO billing_items (
          billing_id, service_type, service_id, service_name, description,
          quantity, unit_price, total_price
        ) VALUES (?, 'appointment', ?, ?, ?, 1, ?, ?)
      `, [
        billResult.lastID,
        appointment_id,
        `${appointment.type} Appointment`,
        `Appointment with ${appointment.staff_name}`,
        totalAmount,
        totalAmount
      ]);

      // Update appointment status to billed
      await runQuery(`
        UPDATE appointments SET 
          status = 'completed',
          updated_at = datetime('now')
        WHERE id = ?
      `, [appointment_id]);

      await commitTransaction();
      transactionStarted = false;

      // Get complete bill details
      const bill = await getOne(`
        SELECT b.*, p.full_name as patient_name, p.patient_id as patient_record_id
        FROM billing b
        JOIN patients p ON b.patient_id = p.id
        WHERE b.id = ?
      `, [billResult.lastID]);

      console.log('✅ Bill generated successfully:', billNumber);

      res.json({
        success: true,
        message: 'Bill generated successfully',
        bill
      });

    } catch (error) {
      if (transactionStarted) {
        await rollbackTransaction();
      }
      console.error('❌ Error generating bill:', error);
      res.status(500).json({
        success: false,
        error: 'Server error generating bill',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  },

  // Create manual bill (not linked to appointment)
  createManualBill: async (req, res) => {
    let transactionStarted = false;

    try {
      const {
        patient_id,
        items,
        total_amount,
        discount_amount = 0,
        notes = '',
        due_days = 7
      } = req.body;

      const user = req.user;

      if (!patient_id || !items || !total_amount) {
        return res.status(400).json({
          success: false,
          error: 'Patient ID, items, and total amount are required'
        });
      }

      // Verify patient exists
      const patient = await getOne('SELECT id, full_name FROM patients WHERE id = ?', [patient_id]);
      if (!patient) {
        return res.status(404).json({
          success: false,
          error: 'Patient not found'
        });
      }

      await beginTransaction();
      transactionStarted = true;

      // Generate bill number using new format
      const billNumber = await generateBillNumber();

      // Calculate due date
      const dueDate = new Date();
      dueDate.setDate(dueDate.getDate() + due_days);

      const finalAmount = total_amount - discount_amount;

      // Insert bill
      const billResult = await runQuery(`
        INSERT INTO billing (
          patient_id, bill_number, bill_date, due_date,
          total_amount, discount_amount, final_amount, 
          payment_status, notes, created_by_id
        ) VALUES (?, ?, datetime('now'), ?, ?, ?, ?, 'pending', ?, ?)
      `, [
        patient_id,
        billNumber,
        dueDate.toISOString().split('T')[0],
        total_amount,
        discount_amount,
        finalAmount,
        notes,
        user.id
      ]);

      // Add billing items
      for (const item of items) {
        await runQuery(`
          INSERT INTO billing_items (
            billing_id, service_type, service_id, service_name, description,
            quantity, unit_price, total_price
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        `, [
          billResult.lastID,
          item.service_type || 'manual',
          item.service_id || null,
          item.service_name,
          item.description || '',
          item.quantity || 1,
          item.unit_price,
          item.total_price
        ]);
      }

      await commitTransaction();
      transactionStarted = false;

      // Get complete bill details
      const bill = await getOne(`
        SELECT b.*, p.full_name as patient_name, p.patient_id as patient_record_id
        FROM billing b
        JOIN patients p ON b.patient_id = p.id
        WHERE b.id = ?
      `, [billResult.lastID]);

      console.log('✅ Manual bill created successfully:', billNumber);

      res.status(201).json({
        success: true,
        message: 'Manual bill created successfully',
        bill
      });

    } catch (error) {
      if (transactionStarted) {
        await rollbackTransaction();
      }
      console.error('❌ Error creating manual bill:', error);
      res.status(500).json({
        success: false,
        error: 'Server error creating manual bill',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  },

  // Get all bills with filters
  getBills: async (req, res) => {
    try {
      const {
        page = 1,
        limit = 10,
        status,
        patient_id,
        payment_method,
        date_from,
        date_to
      } = req.query;

      const offset = (page - 1) * limit;

      let query = `
        SELECT b.*, p.full_name as patient_name, p.patient_id as patient_record_id,
               a.type as appointment_type, a.status as appointment_status,
               u.full_name as created_by_name
        FROM billing b
        JOIN patients p ON b.patient_id = p.id
        LEFT JOIN appointments a ON b.appointment_id = a.id
        LEFT JOIN users u ON b.created_by_id = u.id
        WHERE 1=1
      `;

      let countQuery = `
        SELECT COUNT(*) as total FROM billing b WHERE 1=1
      `;

      const params = [];
      const countParams = [];

      if (status) {
        query += ' AND b.payment_status = ?';
        countQuery += ' AND b.payment_status = ?';
        params.push(status);
        countParams.push(status);
      }

      if (patient_id) {
        query += ' AND b.patient_id = ?';
        countQuery += ' AND b.patient_id = ?';
        params.push(patient_id);
        countParams.push(patient_id);
      }

      if (payment_method) {
        query += ' AND b.payment_method = ?';
        countQuery += ' AND b.payment_method = ?';
        params.push(payment_method);
        countParams.push(payment_method);
      }

      if (date_from) {
        query += ' AND DATE(b.bill_date) >= ?';
        countQuery += ' AND DATE(b.bill_date) >= ?';
        params.push(date_from);
        countParams.push(date_from);
      }

      if (date_to) {
        query += ' AND DATE(b.bill_date) <= ?';
        countQuery += ' AND DATE(b.bill_date) <= ?';
        params.push(date_to);
        countParams.push(date_to);
      }

      query += ' ORDER BY b.bill_date DESC LIMIT ? OFFSET ?';
      params.push(parseInt(limit), offset);

      const [bills, countResult] = await Promise.all([
        getQuery(query, params),
        getQuery(countQuery, countParams)
      ]);

      res.json({
        success: true,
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
        success: false,
        error: 'Server error fetching bills'
      });
    }
  },

  // Get bill details with items
  getBillDetails: async (req, res) => {
    try {
      const { id } = req.params;

      const [bill, items, transactions] = await Promise.all([
        getOne(`
          SELECT b.*, p.full_name, p.patient_id, p.phone, p.address,
                 a.type as appointment_type, a.appointment_date,
                 ms.full_name as staff_name
          FROM billing b
          JOIN patients p ON b.patient_id = p.id
          LEFT JOIN appointments a ON b.appointment_id = a.id
          LEFT JOIN medical_staff ms ON a.medical_staff_id = ms.id
          WHERE b.id = ?
        `, [id]),
        getQuery('SELECT * FROM billing_items WHERE billing_id = ?', [id]),
        getQuery('SELECT * FROM payment_transactions WHERE billing_id = ? ORDER BY created_at DESC', [id])
      ]);

      if (!bill) {
        return res.status(404).json({
          success: false,
          error: 'Bill not found'
        });
      }

      res.json({
        success: true,
        bill: {
          ...bill,
          items,
          transactions
        }
      });

    } catch (error) {
      console.error('Get bill details error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error fetching bill details'
      });
    }
  },

  // Update bill details
  updateBill: async (req, res) => {
    let transactionStarted = false;

    try {
      const { id } = req.params;
      const {
        total_amount,
        discount_amount,
        notes
      } = req.body;

      const user = req.user;

      // Only accountant/admin can update bills
      if (user.role !== 'accountant' && user.role !== 'admin') {
        return res.status(403).json({
          success: false,
          error: 'Only accountants or admins can update bills'
        });
      }

      await beginTransaction();
      transactionStarted = true;

      // Get current bill
      const bill = await getOne('SELECT * FROM billing WHERE id = ?', [id]);
      if (!bill) {
        await rollbackTransaction();
        return res.status(404).json({
          success: false,
          error: 'Bill not found'
        });
      }

      const newTotalAmount = parseFloat(total_amount) || bill.total_amount;
      const newDiscountAmount = parseFloat(discount_amount) || bill.discount_amount;
      const newFinalAmount = newTotalAmount - newDiscountAmount;

      // Recalculate balance based on new amounts
      const newBalance = newFinalAmount - bill.paid_amount;

      let paymentStatus = bill.payment_status;
      if (newBalance <= 0 && bill.paid_amount > 0) {
        paymentStatus = 'paid';
      } else if (bill.paid_amount > 0 && bill.paid_amount < newFinalAmount) {
        paymentStatus = 'partial';
      } else if (bill.paid_amount === 0) {
        paymentStatus = 'pending';
      }

      // Update bill
      await runQuery(`
        UPDATE billing SET
          total_amount = ?,
          discount_amount = ?,
          final_amount = ?,
          balance_amount = ?,
          payment_status = ?,
          notes = ?,
          updated_at = datetime('now')
        WHERE id = ?
      `, [
        newTotalAmount,
        newDiscountAmount,
        newFinalAmount,
        newBalance,
        paymentStatus,
        notes,
        id
      ]);

      await commitTransaction();
      transactionStarted = false;

      const updatedBill = await getOne(`
        SELECT b.*, p.full_name, p.patient_id
        FROM billing b
        JOIN patients p ON b.patient_id = p.id
        WHERE b.id = ?
      `, [id]);

      console.log('✅ Bill updated successfully:', bill.bill_number);

      res.json({
        success: true,
        message: 'Bill updated successfully',
        bill: updatedBill
      });

    } catch (error) {
      if (transactionStarted) {
        await rollbackTransaction();
      }
      console.error('Update bill error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error updating bill'
      });
    }
  },

  // Process complete payment with full treasury integration
  processPayment: async (req, res) => {
    let transactionStarted = false;

    try {
      const { id } = req.params;
      const {
        amount,
        payment_method,
        bank_name,
        transaction_id,
        reference_number,
        transaction_date,
        notes
      } = req.body;

      const user = req.user;

      if (!amount || !payment_method) {
        return res.status(400).json({
          success: false,
          error: 'Amount and payment method are required'
        });
      }

      await beginTransaction();
      transactionStarted = true;

      // Get current bill with appointment details
      const bill = await getOne(`
        SELECT b.*, p.id as patient_id, p.full_name, p.patient_id as patient_record_id,
               a.id as appointment_id, a.type as appointment_type
        FROM billing b
        JOIN patients p ON b.patient_id = p.id
        LEFT JOIN appointments a ON b.appointment_id = a.id
        WHERE b.id = ?
      `, [id]);

      if (!bill) {
        await rollbackTransaction();
        return res.status(404).json({
          success: false,
          error: 'Bill not found'
        });
      }

      const paymentAmount = parseFloat(amount);
      const newPaidAmount = (bill.paid_amount || 0) + paymentAmount;

      let paymentStatus = 'partial';
      if (newPaidAmount >= bill.final_amount) {
        paymentStatus = 'paid';
      } else if (newPaidAmount > 0) {
        paymentStatus = 'partial';
      }

      // Update bill payment
      await runQuery(`
        UPDATE billing SET
          paid_amount = ?,
          payment_status = ?,
          payment_method = ?,
          payment_date = datetime('now'),
          bank_name = ?,
          transaction_id = ?,
          payment_reference = ?,
          updated_at = datetime('now')
        WHERE id = ?
      `, [
        newPaidAmount,
        paymentStatus,
        payment_method,
        bank_name,
        transaction_id,
        reference_number,
        id
      ]);

      // Record payment transaction
      const paymentTransaction = await runQuery(`
        INSERT INTO payment_transactions (
          billing_id, amount, payment_method, bank_name,
          transaction_id, reference_number, transaction_date,
          notes, created_by_id
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      `, [
        id,
        paymentAmount,
        payment_method,
        bank_name,
        transaction_id,
        reference_number,
        transaction_date,
        notes,
        user.id
      ]);

      // Record treasury transaction (income)
      await treasuryHelper.recordTransaction({
        transaction_type: 'income',
        category: 'appointment_payment',
        amount: paymentAmount,
        payment_method: payment_method,
        reference_number: reference_number || `PAY-${Date.now()}`,
        description: `Payment for bill ${bill.bill_number} - ${bill.appointment_type || 'Manual Bill'}`,
        billing_id: id,
        patient_id: bill.patient_id,
        appointment_id: bill.appointment_id,
        bank_name: bank_name,
        transaction_date: transaction_date || new Date().toISOString(),
        status: 'completed',
        created_by_id: user.id,
        notes: notes || `Payment processed for ${bill.full_name}`
      });

      // Update cash drawer if payment is cash
      await treasuryHelper.updateCashDrawer(
        transaction_date || new Date().toISOString(),
        paymentAmount,
        'income',
        payment_method
      );

      // If payment completes the bill, update appointment status
      if (paymentStatus === 'paid' && bill.appointment_id) {
        await runQuery(`
          UPDATE appointments SET 
            status = 'completed',
            updated_at = datetime('now')
          WHERE id = ?
        `, [bill.appointment_id]);
      }

      await commitTransaction();
      transactionStarted = false;

      // Get updated bill with calculated balance
      const updatedBill = await getOne(`
        SELECT b.*, p.full_name, p.patient_id
        FROM billing b
        JOIN patients p ON b.patient_id = p.id
        WHERE b.id = ?
      `, [id]);

      console.log('✅ Payment processed successfully for bill:', bill.bill_number);

      res.json({
        success: true,
        message: 'Payment processed successfully',
        bill: updatedBill
      });

    } catch (error) {
      if (transactionStarted) {
        await rollbackTransaction();
      }
      console.error('Process payment error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error processing payment'
      });
    }
  },

  // Process refund with treasury integration
  processRefund: async (req, res) => {
    let transactionStarted = false;

    try {
      const { id } = req.params;
      const {
        refund_amount,
        refund_method,
        reference_number,
        reason,
        notes
      } = req.body;

      const user = req.user;

      // Only accountant/admin can process refunds
      if (user.role !== 'accountant' && user.role !== 'admin') {
        return res.status(403).json({
          success: false,
          error: 'Only accountants or admins can process refunds'
        });
      }

      if (!refund_amount || !refund_method || !reason) {
        return res.status(400).json({
          success: false,
          error: 'Refund amount, method and reason are required'
        });
      }

      await beginTransaction();
      transactionStarted = true;

      // Get current bill
      const bill = await getOne(`
        SELECT b.*, p.id as patient_id, p.full_name
        FROM billing b
        JOIN patients p ON b.patient_id = p.id
        WHERE b.id = ?
      `, [id]);

      if (!bill) {
        await rollbackTransaction();
        return res.status(404).json({
          success: false,
          error: 'Bill not found'
        });
      }

      const refundAmount = parseFloat(refund_amount);

      if (refundAmount > bill.paid_amount) {
        await rollbackTransaction();
        return res.status(400).json({
          success: false,
          error: 'Refund amount cannot exceed paid amount'
        });
      }

      // Update bill for refund
      const newPaidAmount = bill.paid_amount - refundAmount;

      await runQuery(`
        UPDATE billing SET
          paid_amount = ?,
          payment_status = ?,
          refund_amount = ?,
          refund_reason = ?,
          refund_date = datetime('now'),
          refunded_by_id = ?,
          updated_at = datetime('now')
        WHERE id = ?
      `, [
        newPaidAmount,
        'refunded',
        refundAmount,
        reason,
        user.id,
        id
      ]);

      // Record refund transaction
      await runQuery(`
        INSERT INTO refund_transactions (
          billing_id, amount, refund_method, reference_number,
          reason, notes, processed_by_id
        ) VALUES (?, ?, ?, ?, ?, ?, ?)
      `, [
        id,
        refundAmount,
        refund_method,
        reference_number,
        reason,
        notes,
        user.id
      ]);

      // Record treasury transaction (expense - refund)
      await treasuryHelper.recordTransaction({
        transaction_type: 'expense',
        category: 'refund',
        amount: refundAmount,
        payment_method: refund_method,
        reference_number: reference_number || `REF-${Date.now()}`,
        description: `Refund for bill ${bill.bill_number} - ${reason}`,
        billing_id: id,
        patient_id: bill.patient_id,
        bank_name: refund_method === 'bank_transfer' ? bank_name : null,
        transaction_date: new Date().toISOString(),
        status: 'completed',
        created_by_id: user.id,
        notes: notes || `Refund processed for ${bill.full_name}`
      });

      // Update cash drawer if refund is cash
      await treasuryHelper.updateCashDrawer(
        new Date().toISOString(),
        refundAmount,
        'expense',
        refund_method
      );

      await commitTransaction();
      transactionStarted = false;

      const updatedBill = await getOne(`
        SELECT b.*, p.full_name, p.patient_id
        FROM billing b
        JOIN patients p ON b.patient_id = p.id
        WHERE b.id = ?
      `, [id]);

      console.log('✅ Refund processed successfully for bill:', bill.bill_number);

      res.json({
        success: true,
        message: 'Refund processed successfully',
        bill: updatedBill
      });

    } catch (error) {
      if (transactionStarted) {
        await rollbackTransaction();
      }
      console.error('Process refund error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error processing refund'
      });
    }
  },

  // Get treasury dashboard data
  getTreasuryDashboard: async (req, res) => {
    try {
      const { start_date, end_date } = req.query;

      let dateFilter = '';
      const params = [];

      if (start_date && end_date) {
        dateFilter = ' WHERE DATE(transaction_date) BETWEEN ? AND ?';
        params.push(start_date, end_date);
      }

      const [
        balanceSummary,
        dailyTransactions,
        paymentMethodSummary,
        categorySummary,
        cashDrawerStatus
      ] = await Promise.all([
        // Balance summary
        getOne(`
          SELECT 
            COALESCE(SUM(CASE WHEN transaction_type = 'income' THEN amount ELSE 0 END), 0) as total_income,
            COALESCE(SUM(CASE WHEN transaction_type = 'expense' THEN amount ELSE 0 END), 0) as total_expenses,
            COALESCE(SUM(CASE WHEN transaction_type = 'income' THEN amount ELSE -amount END), 0) as net_balance
          FROM treasury 
          ${dateFilter}
        `, params),

        // Daily transactions
        getQuery(`
          SELECT 
            DATE(transaction_date) as date,
            SUM(CASE WHEN transaction_type = 'income' THEN amount ELSE 0 END) as daily_income,
            SUM(CASE WHEN transaction_type = 'expense' THEN amount ELSE 0 END) as daily_expenses
          FROM treasury
          ${dateFilter || 'WHERE DATE(transaction_date) >= DATE("now", "-30 days")'}
          GROUP BY DATE(transaction_date)
          ORDER BY date DESC
          LIMIT 30
        `, params.length ? params : []),

        // Payment method summary
        getQuery(`
          SELECT 
            payment_method,
            COUNT(*) as transaction_count,
            SUM(amount) as total_amount
          FROM treasury
          ${dateFilter}
          GROUP BY payment_method
          ORDER BY total_amount DESC
        `, params),

        // Category summary
        getQuery(`
          SELECT 
            category,
            transaction_type,
            COUNT(*) as transaction_count,
            SUM(amount) as total_amount
          FROM treasury
          ${dateFilter}
          GROUP BY category, transaction_type
          ORDER BY total_amount DESC
        `, params),

        // Cash drawer status
        getOne(`
          SELECT * FROM cash_drawer 
          WHERE date = DATE('now') 
          AND status = 'open'
        `)
      ]);

      res.json({
        success: true,
        dashboard: {
          balance_summary: balanceSummary,
          daily_transactions: dailyTransactions,
          payment_method_summary: paymentMethodSummary,
          category_summary: categorySummary,
          cash_drawer: cashDrawerStatus
        }
      });

    } catch (error) {
      console.error('Get treasury dashboard error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error fetching treasury dashboard'
      });
    }
  },

  // Record expense (non-refund)
  recordExpense: async (req, res) => {
    let transactionStarted = false;

    try {
      const {
        category,
        amount,
        payment_method,
        description,
        bank_name,
        reference_number,
        transaction_date,
        notes
      } = req.body;

      const user = req.user;

      if (!category || !amount || !payment_method || !description) {
        return res.status(400).json({
          success: false,
          error: 'Category, amount, payment method and description are required'
        });
      }

      // Only accountant/admin can record expenses
      if (user.role !== 'accountant' && user.role !== 'admin') {
        return res.status(403).json({
          success: false,
          error: 'Only accountants or admins can record expenses'
        });
      }

      await beginTransaction();
      transactionStarted = true;

      // Record treasury transaction (expense)
      const result = await treasuryHelper.recordTransaction({
        transaction_type: 'expense',
        category: category,
        amount: parseFloat(amount),
        payment_method: payment_method,
        reference_number: reference_number || `EXP-${Date.now()}`,
        description: description,
        bank_name: bank_name,
        transaction_date: transaction_date || new Date().toISOString(),
        status: 'completed',
        created_by_id: user.id,
        notes: notes
      });

      // Update cash drawer if expense is cash
      await treasuryHelper.updateCashDrawer(
        transaction_date || new Date().toISOString(),
        parseFloat(amount),
        'expense',
        payment_method
      );

      await commitTransaction();
      transactionStarted = false;

      // Get the recorded transaction
      const expense = await getOne(`
        SELECT t.*, u.full_name as created_by_name
        FROM treasury t
        JOIN users u ON t.created_by_id = u.id
        WHERE t.id = ?
      `, [result.lastID]);

      console.log('✅ Expense recorded successfully:', description);

      res.status(201).json({
        success: true,
        message: 'Expense recorded successfully',
        expense
      });

    } catch (error) {
      if (transactionStarted) {
        await rollbackTransaction();
      }
      console.error('Record expense error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error recording expense'
      });
    }
  },

  // Open cash drawer for the day
  openCashDrawer: async (req, res) => {
    try {
      const { opening_balance, notes } = req.body;
      const user = req.user;

      const today = new Date().toISOString().split('T')[0];

      // Check if drawer is already open for today
      const existingDrawer = await getOne(
        'SELECT * FROM cash_drawer WHERE date = ? AND status = "open"',
        [today]
      );

      if (existingDrawer) {
        return res.status(400).json({
          success: false,
          error: 'Cash drawer is already open for today'
        });
      }

      const result = await runQuery(`
        INSERT INTO cash_drawer (date, opening_balance, opened_by_id, notes)
        VALUES (?, ?, ?, ?)
      `, [today, opening_balance || 0, user.id, notes || '']);

      const cashDrawer = await getOne('SELECT * FROM cash_drawer WHERE id = ?', [result.lastID]);

      res.json({
        success: true,
        message: 'Cash drawer opened successfully',
        cash_drawer: cashDrawer
      });

    } catch (error) {
      console.error('Open cash drawer error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error opening cash drawer'
      });
    }
  },

  // Close cash drawer for the day
  closeCashDrawer: async (req, res) => {
    let transactionStarted = false;

    try {
      const { actual_cash, notes } = req.body;
      const user = req.user;

      if (!actual_cash) {
        return res.status(400).json({
          success: false,
          error: 'Actual cash amount is required'
        });
      }

      const today = new Date().toISOString().split('T')[0];

      await beginTransaction();
      transactionStarted = true;

      // Get current cash drawer
      const cashDrawer = await getOne(
        'SELECT * FROM cash_drawer WHERE date = ? AND status = "open"',
        [today]
      );

      if (!cashDrawer) {
        await rollbackTransaction();
        return res.status(404).json({
          success: false,
          error: 'No open cash drawer found for today'
        });
      }

      // Calculate expected cash
      const expectedCash = cashDrawer.opening_balance +
        (cashDrawer.total_cash_sales || 0) -
        (cashDrawer.total_cash_refunds || 0);

      const discrepancy = actual_cash - expectedCash;

      // Update cash drawer
      await runQuery(`
        UPDATE cash_drawer SET
          closing_balance = ?,
          actual_cash = ?,
          discrepancy = ?,
          status = 'closed',
          closed_by_id = ?,
          closed_at = datetime('now'),
          notes = ?
        WHERE id = ?
      `, [actual_cash, actual_cash, discrepancy, user.id, notes, cashDrawer.id]);

      await commitTransaction();
      transactionStarted = false;

      const updatedDrawer = await getOne('SELECT * FROM cash_drawer WHERE id = ?', [cashDrawer.id]);

      res.json({
        success: true,
        message: 'Cash drawer closed successfully',
        cash_drawer: updatedDrawer
      });

    } catch (error) {
      if (transactionStarted) {
        await rollbackTransaction();
      }
      console.error('Close cash drawer error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error closing cash drawer'
      });
    }
  },

  // Get appointments without bills for billing
  getAppointmentsForBilling: async (req, res) => {
    try {
      const {
        page = 1,
        limit = 20,
        date_from,
        date_to
      } = req.query;

      const offset = (page - 1) * limit;

      let query = `
        SELECT a.*, p.full_name as patient_name, p.patient_id,
               ms.full_name as medical_staff_name, ms.consultation_fee,
               ms.specialization
        FROM appointments a
        JOIN patients p ON a.patient_id = p.id
        JOIN medical_staff ms ON a.medical_staff_id = ms.id
        WHERE a.status = 'completed'
        AND NOT EXISTS (
          SELECT 1 FROM billing b WHERE b.appointment_id = a.id
        )
      `;

      const params = [];

      if (date_from) {
        query += ' AND DATE(a.appointment_date) >= ?';
        params.push(date_from);
      }

      if (date_to) {
        query += ' AND DATE(a.appointment_date) <= ?';
        params.push(date_to);
      }

      query += ' ORDER BY a.appointment_date DESC LIMIT ? OFFSET ?';
      params.push(parseInt(limit), offset);

      const appointments = await getQuery(query, params);

      res.json({
        success: true,
        appointments
      });

    } catch (error) {
      console.error('Get appointments for billing error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error fetching appointments for billing'
      });
    }
  },

  // Get insurance claims
  getInsuranceClaims: async (req, res) => {
    try {
      const {
        page = 1,
        limit = 10,
        status,
        date_from,
        date_to
      } = req.query;

      const offset = (page - 1) * limit;

      let query = `
        SELECT ic.*, b.bill_number, p.full_name as patient_name,
               p.patient_id as patient_record_id, b.total_amount
        FROM insurance_claims ic
        JOIN billing b ON ic.billing_id = b.id
        JOIN patients p ON b.patient_id = p.id
        WHERE 1=1
      `;

      let countQuery = `
        SELECT COUNT(*) as total FROM insurance_claims ic WHERE 1=1
      `;

      const params = [];
      const countParams = [];

      if (status) {
        query += ' AND ic.status = ?';
        countQuery += ' AND ic.status = ?';
        params.push(status);
        countParams.push(status);
      }

      if (date_from) {
        query += ' AND DATE(ic.created_at) >= ?';
        countQuery += ' AND DATE(ic.created_at) >= ?';
        params.push(date_from);
        countParams.push(date_from);
      }

      if (date_to) {
        query += ' AND DATE(ic.created_at) <= ?';
        countQuery += ' AND DATE(ic.created_at) <= ?';
        params.push(date_to);
        countParams.push(date_to);
      }

      query += ' ORDER BY ic.created_at DESC LIMIT ? OFFSET ?';
      params.push(parseInt(limit), offset);

      const [claims, countResult] = await Promise.all([
        getQuery(query, params),
        getQuery(countQuery, countParams)
      ]);

      res.json({
        success: true,
        claims,
        pagination: {
          page: parseInt(page),
          limit: parseInt(limit),
          total: countResult[0].total,
          pages: Math.ceil(countResult[0].total / limit)
        }
      });

    } catch (error) {
      console.error('Get insurance claims error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error fetching insurance claims'
      });
    }
  },

  // Update insurance claim status
  updateInsuranceClaim: async (req, res) => {
    try {
      const { id } = req.params;
      const { status, approved_amount, notes } = req.body;

      const validStatuses = ['pending', 'submitted', 'approved', 'rejected', 'paid', 'claimed'];
      if (!validStatuses.includes(status)) {
        return res.status(400).json({
          success: false,
          error: `Invalid status. Must be one of: ${validStatuses.join(', ')}`
        });
      }

      const result = await runQuery(`
        UPDATE insurance_claims SET
          status = ?,
          approved_amount = COALESCE(?, approved_amount),
          notes = ?,
          updated_at = datetime('now')
        WHERE id = ?
      `, [status, approved_amount, notes, id]);

      if (result.changes === 0) {
        return res.status(404).json({
          success: false,
          error: 'Insurance claim not found'
        });
      }

      // If claim status is updated to claimed, update billing insurance status
      if (status === 'claimed') {
        await runQuery(`
          UPDATE billing SET
            insurance_claim_status = 'claimed',
            updated_at = datetime('now')
          WHERE id = (SELECT billing_id FROM insurance_claims WHERE id = ?)
        `, [id]);
      }

      const claim = await getOne(`
        SELECT ic.*, b.bill_number, p.full_name as patient_name
        FROM insurance_claims ic
        JOIN billing b ON ic.billing_id = b.id
        JOIN patients p ON b.patient_id = p.id
        WHERE ic.id = ?
      `, [id]);

      res.json({
        success: true,
        message: 'Insurance claim updated successfully',
        claim
      });

    } catch (error) {
      console.error('Update insurance claim error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error updating insurance claim'
      });
    }
  },

  // Get billing statistics
  getBillingStats: async (req, res) => {
    try {
      const [
        pendingResult,
        paidResult,
        overdueResult,
        refundedResult,
        totalRevenueResult,
        todayRevenueResult
      ] = await Promise.all([
        getQuery(`
          SELECT COUNT(*) as count, COALESCE(SUM(final_amount), 0) as amount 
          FROM billing WHERE payment_status = 'pending'
        `),
        getQuery(`
          SELECT COUNT(*) as count, COALESCE(SUM(final_amount), 0) as amount 
          FROM billing WHERE payment_status = 'paid'
        `),
        getQuery(`
          SELECT COUNT(*) as count, COALESCE(SUM(final_amount), 0) as amount 
          FROM billing WHERE payment_status = 'overdue'
        `),
        getQuery(`
          SELECT COUNT(*) as count, COALESCE(SUM(refund_amount), 0) as amount 
          FROM billing WHERE payment_status = 'refunded'
        `),
        getQuery(`
          SELECT COALESCE(SUM(paid_amount), 0) as amount 
          FROM billing WHERE payment_status IN ('paid', 'partial')
        `),
        getQuery(`
          SELECT COALESCE(SUM(paid_amount), 0) as amount 
          FROM billing 
          WHERE payment_status IN ('paid', 'partial') 
          AND DATE(payment_date) = DATE('now')
        `)
      ]);

      res.json({
        success: true,
        stats: {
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
          refunded: {
            count: refundedResult[0].count,
            amount: refundedResult[0].amount
          },
          total_revenue: totalRevenueResult[0].amount,
          today_revenue: todayRevenueResult[0].amount
        }
      });
    } catch (error) {
      console.error('Get billing stats error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error fetching billing stats'
      });
    }
  }
};

module.exports = billingController;