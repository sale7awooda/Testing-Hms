const {
  runQuery,
  getQuery,
  getOne,
  beginTransaction,
  commitTransaction,
  rollbackTransaction
} = require('../config/database');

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

// Helper function to record treasury transaction
const recordTreasuryTransaction = async (transactionData) => {
  try {
    await runQuery(`
      INSERT INTO treasury_transactions (
        billing_id, patient_id, amount, type, payment_method, bank_name,
        transaction_id, reference_number, transaction_date, notes
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    `, [
      transactionData.billing_id,
      transactionData.patient_id,
      transactionData.amount,
      transactionData.type, // 'income' or 'expense'
      transactionData.payment_method,
      transactionData.bank_name,
      transactionData.transaction_id,
      transactionData.reference_number,
      transactionData.transaction_date,
      transactionData.notes || ''
    ]);
  } catch (error) {
    console.error('Error recording treasury transaction:', error);
    throw error;
  }
};

const billingController = {
  // Generate bill for appointment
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
               p.insurance_details, ms.consultation_fee, ms.full_name as staff_name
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

      // Check if bill already exists for this appointment
      const existingBill = await getOne(
        'SELECT id FROM billing WHERE appointment_id = ?',
        [appointment_id]
      );

      if (existingBill) {
        return res.status(400).json({
          success: false,
          error: 'Bill already exists for this appointment'
        });
      }

      await beginTransaction();
      transactionStarted = true;

      // Generate bill number using new format
      const billNumber = await generateBillNumber();

      // Calculate due date (7 days from now)
      const dueDate = new Date();
      dueDate.setDate(dueDate.getDate() + 7);

      const totalAmount = appointment.service_fee || 0;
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

  // Process complete payment with treasury tracking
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

      // Get current bill
      const bill = await getOne(`
        SELECT b.*, p.id as patient_id, p.full_name, p.patient_id as patient_record_id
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

      const paymentAmount = parseFloat(amount);
      const newPaidAmount = (bill.paid_amount || 0) + paymentAmount;
      const balance = bill.final_amount - newPaidAmount;

      let paymentStatus = 'partial';
      if (balance <= 0) {
        paymentStatus = 'paid';

        // Update appointment status to completed only when fully paid
        if (bill.appointment_id) {
          await runQuery(`
            UPDATE appointments SET 
              status = 'completed',
              updated_at = datetime('now')
            WHERE id = ?
          `, [bill.appointment_id]);
        }
      }

      // Update bill payment
      await runQuery(`
        UPDATE billing SET
          paid_amount = ?,
          balance_amount = ?,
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
        balance,
        paymentStatus,
        payment_method,
        bank_name,
        transaction_id,
        reference_number,
        id
      ]);

      // Record payment transaction
      await runQuery(`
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
      await recordTreasuryTransaction({
        billing_id: id,
        patient_id: bill.patient_id,
        amount: paymentAmount,
        type: 'income',
        payment_method: payment_method,
        bank_name: bank_name,
        transaction_id: transaction_id,
        reference_number: reference_number,
        transaction_date: transaction_date,
        notes: notes || `Payment for bill ${bill.bill_number}`
      });

      await commitTransaction();
      transactionStarted = false;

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

  // Process refund with treasury tracking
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
        SELECT b.*, p.id as patient_id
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
      const newBalance = bill.final_amount - newPaidAmount;

      await runQuery(`
        UPDATE billing SET
          paid_amount = ?,
          balance_amount = ?,
          payment_status = ?,
          refund_amount = ?,
          refund_reason = ?,
          refund_date = datetime('now'),
          refunded_by_id = ?,
          updated_at = datetime('now')
        WHERE id = ?
      `, [
        newPaidAmount,
        newBalance,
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

      // Record treasury transaction (expense - deduction)
      await recordTreasuryTransaction({
        billing_id: id,
        patient_id: bill.patient_id,
        amount: refundAmount,
        type: 'expense',
        payment_method: refund_method,
        bank_name: null,
        transaction_id: null,
        reference_number: reference_number,
        transaction_date: new Date().toISOString(),
        notes: notes || `Refund for bill ${bill.bill_number}: ${reason}`
      });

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

  // Process payment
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

      // Get current bill
      const bill = await getOne('SELECT * FROM billing WHERE id = ?', [id]);
      if (!bill) {
        await rollbackTransaction();
        return res.status(404).json({
          success: false,
          error: 'Bill not found'
        });
      }

      const newPaidAmount = (bill.paid_amount || 0) + parseFloat(amount);
      const balance = bill.final_amount - newPaidAmount;

      let paymentStatus = 'partial';
      if (balance <= 0) {
        paymentStatus = 'paid';
      }

      // Update bill payment
      await runQuery(`
        UPDATE billing SET
          paid_amount = ?,
          balance_amount = ?,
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
        balance,
        paymentStatus,
        payment_method,
        bank_name,
        transaction_id,
        reference_number,
        id
      ]);

      // Record payment transaction
      await runQuery(`
        INSERT INTO payment_transactions (
          billing_id, amount, payment_method, bank_name,
          transaction_id, reference_number, transaction_date,
          notes, created_by_id
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      `, [
        id,
        amount,
        payment_method,
        bank_name,
        transaction_id,
        reference_number,
        transaction_date,
        notes,
        user.id
      ]);

      await commitTransaction();
      transactionStarted = false;

      const updatedBill = await getOne(`
        SELECT b.*, p.full_name, p.patient_id
        FROM billing b
        JOIN patients p ON b.patient_id = p.id
        WHERE b.id = ?
      `, [id]);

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

  // Process refund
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
      const bill = await getOne('SELECT * FROM billing WHERE id = ?', [id]);
      if (!bill) {
        await rollbackTransaction();
        return res.status(404).json({
          success: false,
          error: 'Bill not found'
        });
      }

      if (refund_amount > bill.paid_amount) {
        await rollbackTransaction();
        return res.status(400).json({
          success: false,
          error: 'Refund amount cannot exceed paid amount'
        });
      }

      // Update bill for refund
      const newPaidAmount = bill.paid_amount - refund_amount;
      const newBalance = bill.final_amount - newPaidAmount;

      await runQuery(`
        UPDATE billing SET
          paid_amount = ?,
          balance_amount = ?,
          payment_status = ?,
          refund_amount = ?,
          refund_reason = ?,
          refund_date = datetime('now'),
          refunded_by_id = ?,
          updated_at = datetime('now')
        WHERE id = ?
      `, [
        newPaidAmount,
        newBalance,
        'refunded',
        refund_amount,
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
        refund_amount,
        refund_method,
        reference_number,
        reason,
        notes,
        user.id
      ]);

      await commitTransaction();
      transactionStarted = false;

      const updatedBill = await getOne(`
        SELECT b.*, p.full_name, p.patient_id
        FROM billing b
        JOIN patients p ON b.patient_id = p.id
        WHERE b.id = ?
      `, [id]);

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