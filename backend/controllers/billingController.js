// controllers/billingController.js - COMPLETE FIXED VERSION
const {
  runQuery,
  getQuery,
  getOne,
  beginTransaction,
  commitTransaction,
  rollbackTransaction,
  withTransaction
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
        transactionData.billing_id || null,
        transactionData.patient_id || null,
        transactionData.appointment_id || null,
        transactionData.bank_name || null,
        transactionData.transaction_date || new Date().toISOString(),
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

// Generate bill number function
const generateBillNumber = async () => {
  try {
    // Get current month and day
    const now = new Date();
    const month = String(now.getMonth() + 1).padStart(2, '0');
    const day = String(now.getDate()).padStart(2, '0');
    const monthDay = `${month}${day}`;

    // Get the last bill number for today to increment the sequence
    const lastBill = await getOne(`
      SELECT bill_number FROM billing 
      WHERE bill_number LIKE ? 
      ORDER BY id DESC LIMIT 1
    `, [`BILL-${monthDay}-%`]);

    let sequence = 1;

    if (lastBill) {
      const lastBillParts = lastBill.bill_number.split('-');
      if (lastBillParts.length === 3) {
        const lastSequence = parseInt(lastBillParts[2]);
        if (!isNaN(lastSequence)) {
          sequence = lastSequence + 1;
        }
      }
    }

    const sequenceStr = String(sequence).padStart(3, '0');
    return `BILL-${monthDay}-${sequenceStr}`;
  } catch (error) {
    console.error('Error generating bill number:', error);
    const now = new Date();
    const timestamp = now.getTime().toString().slice(-6);
    return `BILL-${timestamp}`;
  }
};

// Enhanced billing controller with complete treasury integration
const billingController = {

  // Generate bill for appointment with proper status handling
  generateBillFromAppointment: async (req, res) => {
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

      const result = await withTransaction(async () => {
        // Get appointment details
        const appointment = await getOne(`
          SELECT a.*, p.id as patient_id, p.full_name, p.patient_id as patient_record_id,
                 ms.consultation_fee, ms.full_name as staff_name,
                 ms.specialization
          FROM appointments a
          JOIN patients p ON a.patient_id = p.id
          JOIN medical_staff ms ON a.medical_staff_id = ms.id
          WHERE a.id = ?
        `, [appointment_id]);

        if (!appointment) {
          throw new Error('Appointment not found');
        }

        // Check if appointment can be billed
        if (appointment.billing_status !== 'unbilled') {
          throw new Error(`Appointment billing status is already ${appointment.billing_status}`);
        }

        if (appointment.status !== 'pending') {
          throw new Error('Only pending appointments can be billed');
        }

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

        // Update appointment billing status to 'billed' - NOT the main status
        await runQuery(`
          UPDATE appointments SET 
            billing_status = 'billed',
            updated_at = datetime('now')
          WHERE id = ?
        `, [appointment_id]);

        return billResult.lastID;
      });

      // Get complete bill details
      const bill = await getOne(`
        SELECT b.*, p.full_name as patient_name, p.patient_id as patient_record_id
        FROM billing b
        JOIN patients p ON b.patient_id = p.id
        WHERE b.id = ?
      `, [result]);

      console.log('✅ Bill generated successfully:', bill.bill_number);

      res.json({
        success: true,
        message: 'Bill generated successfully',
        bill
      });

    } catch (error) {
      console.error('❌ Error generating bill:', error);
      res.status(500).json({
        success: false,
        error: error.message || 'Server error generating bill'
      });
    }
  },

  // Complete corrected processAppointmentPayment function
  processAppointmentPayment: async (req, res) => {
    try {
      const { appointment_id, payment_data } = req.body;
      const user = req.user;

      console.log('💳 Processing payment for appointment:', appointment_id);

      if (!appointment_id || !payment_data) {
        return res.status(400).json({
          success: false,
          error: 'Appointment ID and payment data are required'
        });
      }

      const result = await withTransaction(async () => {
        // Get appointment details
        const appointment = await getOne(`
          SELECT a.*, p.id as patient_id, p.full_name, p.patient_id as patient_record_id,
                 ms.consultation_fee, ms.full_name as staff_name
          FROM appointments a
          JOIN patients p ON a.patient_id = p.id
          JOIN medical_staff ms ON a.medical_staff_id = ms.id
          WHERE a.id = ?
        `, [appointment_id]);

        if (!appointment) {
          throw new Error('Appointment not found');
        }

        if (appointment.status !== 'pending') {
          throw new Error('Only pending appointments can be processed for payment');
        }

        let bill;

        // Check if bill already exists
        const existingBill = await getOne(`
          SELECT * FROM billing WHERE appointment_id = ?
        `, [appointment_id]);

        if (existingBill) {
          bill = existingBill;
        } else {
          // Generate bill if it doesn't exist
          const billNumber = await generateBillNumber();
          const dueDate = new Date();
          dueDate.setDate(dueDate.getDate() + 7);
          const totalAmount = appointment.service_fee || appointment.consultation_fee || 0;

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
            totalAmount,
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

          bill = await getOne('SELECT * FROM billing WHERE id = ?', [billResult.lastID]);
        }

        // Process payment
        const paymentAmount = parseFloat(payment_data.amount);
        const newPaidAmount = (bill.paid_amount || 0) + paymentAmount;

        let paymentStatus = 'partial';
        if (newPaidAmount >= bill.final_amount) {
          paymentStatus = 'paid';
        }

        // Handle undefined/null values properly
        const paymentMethod = payment_data.payment_method || 'cash';
        const bankName = payment_data.bank_name || null;
        const transactionId = payment_data.transaction_id || null;
        const referenceNumber = payment_data.reference_number || null;
        const notes = payment_data.notes || null;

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
          paymentMethod,
          bankName,
          transactionId,
          referenceNumber,
          bill.id
        ]);

        // Record payment transaction
        await runQuery(`
          INSERT INTO payment_transactions (
            billing_id, amount, payment_method, bank_name,
            transaction_id, reference_number, transaction_date,
            notes, created_by_id
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        `, [
          bill.id,
          paymentAmount,
          paymentMethod,
          bankName,
          transactionId,
          referenceNumber,
          payment_data.transaction_date || new Date().toISOString(),
          notes,
          user.id
        ]);

        // Update appointment status based on payment
        if (paymentStatus === 'paid') {
          // Update both billing status and main status
          await runQuery(`
            UPDATE appointments SET 
              billing_status = 'paid',
              status = 'scheduled', 
              updated_at = datetime('now')
            WHERE id = ?
          `, [appointment_id]);
        } else {
          // Partial payment - only update billing status
          await runQuery(`
            UPDATE appointments SET 
              billing_status = 'billed',
              updated_at = datetime('now')
            WHERE id = ?
          `, [appointment_id]);
        }

        // Record treasury transaction
        await treasuryHelper.recordTransaction({
          transaction_type: 'income',
          category: 'appointment_payment',
          amount: paymentAmount,
          payment_method: paymentMethod,
          reference_number: referenceNumber || `PAY-${Date.now()}`,
          description: `Payment for appointment ${appointment_id} - ${appointment.type}`,
          billing_id: bill.id,
          patient_id: appointment.patient_id,
          appointment_id: appointment_id,
          bank_name: bankName,
          transaction_date: payment_data.transaction_date || new Date().toISOString(),
          status: 'completed',
          created_by_id: user.id,
          notes: notes || `Payment for ${appointment.full_name}`
        });

        // Update cash drawer if payment is cash
        if (paymentMethod === 'cash') {
          await treasuryHelper.updateCashDrawer(
            payment_data.transaction_date || new Date().toISOString(),
            paymentAmount,
            'income',
            paymentMethod
          );
        }

        return { billId: bill.id, appointmentId: appointment_id };
      });

      // Get updated appointment and bill
      const updatedAppointment = await getOne(`
        SELECT a.*, p.full_name as patient_name, p.patient_id as patient_record_id
        FROM appointments a
        JOIN patients p ON a.patient_id = p.id
        WHERE a.id = ?
      `, [result.appointmentId]);

      const updatedBill = await getOne('SELECT * FROM billing WHERE id = ?', [result.billId]);

      console.log('✅ Payment processed successfully for appointment:', result.appointmentId);

      res.json({
        success: true,
        message: 'Payment processed successfully',
        appointment: updatedAppointment,
        bill: updatedBill
      });

    } catch (error) {
      console.error('❌ Error processing appointment payment:', error);
      res.status(500).json({
        success: false,
        error: error.message || 'Server error processing payment'
      });
    }
  },

  // Create manual bill (not linked to appointment)
  createManualBill: async (req, res) => {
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

      const result = await withTransaction(async () => {
        // Verify patient exists
        const patient = await getOne('SELECT id, full_name FROM patients WHERE id = ?', [patient_id]);
        if (!patient) {
          throw new Error('Patient not found');
        }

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

        return billResult.lastID;
      });

      // Get complete bill details
      const bill = await getOne(`
        SELECT b.*, p.full_name as patient_name, p.patient_id as patient_record_id
        FROM billing b
        JOIN patients p ON b.patient_id = p.id
        WHERE b.id = ?
      `, [result]);

      console.log('✅ Manual bill created successfully:', bill.bill_number);

      res.status(201).json({
        success: true,
        message: 'Manual bill created successfully',
        bill
      });

    } catch (error) {
      console.error('❌ Error creating manual bill:', error);
      res.status(500).json({
        success: false,
        error: error.message || 'Server error creating manual bill'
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
        getOne(countQuery, countParams)
      ]);

      res.json({
        success: true,
        bills,
        pagination: {
          page: parseInt(page),
          limit: parseInt(limit),
          total: countResult.total,
          pages: Math.ceil(countResult.total / limit)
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

  // Get appointments without bills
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
        WHERE a.billing_status = 'unbilled'
        AND a.status = 'pending'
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
        getOne(countQuery, countParams)
      ]);

      res.json({
        success: true,
        claims,
        pagination: {
          page: parseInt(page),
          limit: parseInt(limit),
          total: countResult.total,
          pages: Math.ceil(countResult.total / limit)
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

  // Update insurance claim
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

  // Process payment for existing bill
  processPayment: async (req, res) => {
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

      const result = await withTransaction(async () => {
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
          throw new Error('Bill not found');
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
        await treasuryHelper.recordTransaction({
          transaction_type: 'income',
          category: 'bill_payment',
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
              billing_status = 'paid',
              updated_at = datetime('now')
            WHERE id = ?
          `, [bill.appointment_id]);
        }

        return id;
      });

      // Get updated bill with calculated balance
      const updatedBill = await getOne(`
        SELECT b.*, p.full_name, p.patient_id
        FROM billing b
        JOIN patients p ON b.patient_id = p.id
        WHERE b.id = ?
      `, [result]);

      console.log('✅ Payment processed successfully for bill:', updatedBill.bill_number);

      res.json({
        success: true,
        message: 'Payment processed successfully',
        bill: updatedBill
      });

    } catch (error) {
      console.error('Process payment error:', error);
      res.status(500).json({
        success: false,
        error: error.message || 'Server error processing payment'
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
        getOne(`
          SELECT COUNT(*) as count, COALESCE(SUM(final_amount), 0) as amount 
          FROM billing WHERE payment_status = 'pending'
        `),
        getOne(`
          SELECT COUNT(*) as count, COALESCE(SUM(final_amount), 0) as amount 
          FROM billing WHERE payment_status = 'paid'
        `),
        getOne(`
          SELECT COUNT(*) as count, COALESCE(SUM(final_amount), 0) as amount 
          FROM billing WHERE payment_status = 'overdue'
        `),
        getOne(`
          SELECT COUNT(*) as count, COALESCE(SUM(refund_amount), 0) as amount 
          FROM billing WHERE payment_status = 'refunded'
        `),
        getOne(`
          SELECT COALESCE(SUM(paid_amount), 0) as amount 
          FROM billing WHERE payment_status IN ('paid', 'partial')
        `),
        getOne(`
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
            count: pendingResult.count,
            amount: pendingResult.amount
          },
          paid: {
            count: paidResult.count,
            amount: paidResult.amount
          },
          overdue: {
            count: overdueResult.count,
            amount: overdueResult.amount
          },
          refunded: {
            count: refundedResult.count,
            amount: refundedResult.amount
          },
          total_revenue: totalRevenueResult.amount,
          today_revenue: todayRevenueResult.amount
        }
      });
    } catch (error) {
      console.error('Get billing stats error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error fetching billing stats'
      });
    }
  },

  // MISSING METHODS - ADDED BELOW

  // Update bill details
  updateBill: async (req, res) => {
    try {
      const { id } = req.params;
      const { total_amount, discount_amount, notes } = req.body;

      const result = await runQuery(`
        UPDATE billing SET
          total_amount = COALESCE(?, total_amount),
          discount_amount = COALESCE(?, discount_amount),
          final_amount = COALESCE(?, total_amount) - COALESCE(?, discount_amount),
          notes = COALESCE(?, notes),
          updated_at = datetime('now')
        WHERE id = ?
      `, [total_amount, discount_amount, total_amount, discount_amount, notes, id]);

      if (result.changes === 0) {
        return res.status(404).json({
          success: false,
          error: 'Bill not found'
        });
      }

      const bill = await getOne(`
        SELECT b.*, p.full_name as patient_name, p.patient_id as patient_record_id
        FROM billing b
        JOIN patients p ON b.patient_id = p.id
        WHERE b.id = ?
      `, [id]);

      res.json({
        success: true,
        message: 'Bill updated successfully',
        bill
      });

    } catch (error) {
      console.error('Update bill error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error updating bill'
      });
    }
  },

  // Process refund
  processRefund: async (req, res) => {
    try {
      const { id } = req.params;
      const { amount, refund_method, reason, notes } = req.body;
      const user = req.user;

      if (!amount || !refund_method || !reason) {
        return res.status(400).json({
          success: false,
          error: 'Amount, refund method, and reason are required'
        });
      }

      const result = await withTransaction(async () => {
        // Get bill details
        const bill = await getOne(`
          SELECT b.*, p.id as patient_id, p.full_name
          FROM billing b
          JOIN patients p ON b.patient_id = p.id
          WHERE b.id = ?
        `, [id]);

        if (!bill) {
          throw new Error('Bill not found');
        }

        if (bill.paid_amount < amount) {
          throw new Error('Refund amount cannot exceed paid amount');
        }

        // Update bill refund information
        await runQuery(`
          UPDATE billing SET
            refund_amount = COALESCE(refund_amount, 0) + ?,
            payment_status = 'refunded',
            refund_reason = ?,
            refund_date = datetime('now'),
            refunded_by_id = ?,
            updated_at = datetime('now')
          WHERE id = ?
        `, [amount, reason, user.id, id]);

        // Record refund transaction
        await runQuery(`
          INSERT INTO refund_transactions (
            billing_id, amount, refund_method, reference_number,
            reason, notes, processed_by_id
          ) VALUES (?, ?, ?, ?, ?, ?, ?)
        `, [
          id,
          amount,
          refund_method,
          `REF-${Date.now()}`,
          reason,
          notes,
          user.id
        ]);

        // Record treasury transaction (expense)
        await treasuryHelper.recordTransaction({
          transaction_type: 'expense',
          category: 'refund',
          amount: amount,
          payment_method: refund_method,
          reference_number: `REF-${Date.now()}`,
          description: `Refund for bill ${bill.bill_number} - ${reason}`,
          billing_id: id,
          patient_id: bill.patient_id,
          bank_name: refund_method === 'bank_transfer' ? 'Bank Refund' : null,
          transaction_date: new Date().toISOString(),
          status: 'completed',
          created_by_id: user.id,
          notes: notes || `Refund processed for ${bill.full_name}`
        });

        // Update cash drawer if refund is cash
        if (refund_method === 'cash') {
          await treasuryHelper.updateCashDrawer(
            new Date().toISOString(),
            amount,
            'expense',
            refund_method
          );
        }

        return id;
      });

      const updatedBill = await getOne(`
        SELECT b.*, p.full_name as patient_name
        FROM billing b
        JOIN patients p ON b.patient_id = p.id
        WHERE b.id = ?
      `, [result]);

      res.json({
        success: true,
        message: 'Refund processed successfully',
        bill: updatedBill
      });

    } catch (error) {
      console.error('Process refund error:', error);
      res.status(500).json({
        success: false,
        error: error.message || 'Server error processing refund'
      });
    }
  },

  // Get treasury dashboard
  getTreasuryDashboard: async (req, res) => {
    try {
      const today = new Date().toISOString().split('T')[0];

      const [
        balanceResult,
        todayIncomeResult,
        todayExpensesResult,
        cashDrawerResult,
        recentTransactions
      ] = await Promise.all([
        treasuryHelper.getCurrentBalance(),
        getOne(`
          SELECT COALESCE(SUM(amount), 0) as amount 
          FROM treasury 
          WHERE transaction_type = 'income' 
          AND DATE(transaction_date) = ?
          AND status = 'completed'
        `, [today]),
        getOne(`
          SELECT COALESCE(SUM(amount), 0) as amount 
          FROM treasury 
          WHERE transaction_type = 'expense' 
          AND DATE(transaction_date) = ?
          AND status = 'completed'
        `, [today]),
        getOne(`
          SELECT * FROM cash_drawer 
          WHERE date = ? 
          ORDER BY id DESC LIMIT 1
        `, [today]),
        getQuery(`
          SELECT t.*, p.full_name as patient_name, b.bill_number
          FROM treasury t
          LEFT JOIN patients p ON t.patient_id = p.id
          LEFT JOIN billing b ON t.billing_id = b.id
          ORDER BY t.created_at DESC 
          LIMIT 10
        `)
      ]);

      res.json({
        success: true,
        dashboard: {
          current_balance: balanceResult.net_balance,
          total_income: balanceResult.total_income,
          total_expenses: balanceResult.total_expenses,
          today_income: todayIncomeResult.amount,
          today_expenses: todayExpensesResult.amount,
          cash_drawer: cashDrawerResult,
          recent_transactions: recentTransactions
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

  // Record expense
  recordExpense: async (req, res) => {
    try {
      const { category, amount, payment_method, description, bank_name, notes } = req.body;
      const user = req.user;

      if (!category || !amount || !payment_method || !description) {
        return res.status(400).json({
          success: false,
          error: 'Category, amount, payment method, and description are required'
        });
      }

      const result = await withTransaction(async () => {
        // Record treasury transaction (expense)
        const transactionResult = await treasuryHelper.recordTransaction({
          transaction_type: 'expense',
          category: category,
          amount: parseFloat(amount),
          payment_method: payment_method,
          reference_number: `EXP-${Date.now()}`,
          description: description,
          bank_name: bank_name,
          transaction_date: new Date().toISOString(),
          status: 'completed',
          created_by_id: user.id,
          notes: notes || ''
        });

        // Update cash drawer if expense is cash
        if (payment_method === 'cash') {
          await treasuryHelper.updateCashDrawer(
            new Date().toISOString(),
            amount,
            'expense',
            payment_method
          );
        }

        return transactionResult;
      });

      res.json({
        success: true,
        message: 'Expense recorded successfully',
        transaction_id: result.lastID
      });

    } catch (error) {
      console.error('Record expense error:', error);
      res.status(500).json({
        success: false,
        error: error.message || 'Server error recording expense'
      });
    }
  },

  // Open cash drawer
  openCashDrawer: async (req, res) => {
    try {
      const { opening_balance, notes } = req.body;
      const user = req.user;

      const today = new Date().toISOString().split('T')[0];

      // Check if cash drawer is already open for today
      const existingDrawer = await getOne(`
        SELECT * FROM cash_drawer WHERE date = ? AND status = 'open'
      `, [today]);

      if (existingDrawer) {
        return res.status(400).json({
          success: false,
          error: 'Cash drawer is already open for today'
        });
      }

      const result = await runQuery(`
        INSERT INTO cash_drawer (
          date, opening_balance, opened_by_id, notes, status
        ) VALUES (?, ?, ?, ?, 'open')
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

  // Close cash drawer
  closeCashDrawer: async (req, res) => {
    try {
      const { actual_cash, notes } = req.body;
      const user = req.user;

      const today = new Date().toISOString().split('T')[0];

      // Get current cash drawer
      const cashDrawer = await getOne(`
        SELECT * FROM cash_drawer WHERE date = ? AND status = 'open'
      `, [today]);

      if (!cashDrawer) {
        return res.status(404).json({
          success: false,
          error: 'No open cash drawer found for today'
        });
      }

      const result = await runQuery(`
        UPDATE cash_drawer SET
          closing_balance = ?,
          actual_cash = ?,
          status = 'closed',
          closed_by_id = ?,
          closed_at = datetime('now'),
          notes = COALESCE(?, notes)
        WHERE id = ?
      `, [cashDrawer.opening_balance + cashDrawer.total_cash_sales - cashDrawer.total_cash_refunds, actual_cash, user.id, notes, cashDrawer.id]);

      const updatedDrawer = await getOne('SELECT * FROM cash_drawer WHERE id = ?', [cashDrawer.id]);

      res.json({
        success: true,
        message: 'Cash drawer closed successfully',
        cash_drawer: updatedDrawer
      });

    } catch (error) {
      console.error('Close cash drawer error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error closing cash drawer'
      });
    }
  }
};

module.exports = billingController;