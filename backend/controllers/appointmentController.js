// controllers/appointmentController.js - COMPLETELY FIXED VERSION
const {
  runQuery,
  getQuery,
  getOne,
  beginTransaction,
  commitTransaction,
  rollbackTransaction
} = require('../config/database');

// Appointment statuses
const APPOINTMENT_STATUS = {
  PENDING: 'pending',
  SCHEDULED: 'scheduled',
  CANCELLED: 'cancelled',
  COMPLETED: 'completed'
};

const BILLING_STATUS = {
  UNBILLED: 'unbilled',
  BILLED: 'billed',
  PAID: 'paid',
  REFUNDED: 'refunded'
};

const APPOINTMENT_TYPES = [
  'consultation',
  'checkup',
  'follow_up',
  'emergency',
  'nurse_service'
];

// Validation helpers
const validateAppointmentData = (data) => {
  const { patient_id, medical_staff_id, appointment_date, type } = data;
  const errors = [];

  if (!patient_id) errors.push('Patient ID is required');
  if (!medical_staff_id) errors.push('Medical staff ID is required');
  if (!appointment_date) errors.push('Appointment date is required');
  if (!type) errors.push('Appointment type is required');

  if (type && !APPOINTMENT_TYPES.includes(type)) {
    errors.push(`Invalid appointment type. Must be one of: ${APPOINTMENT_TYPES.join(', ')}`);
  }

  if (appointment_date && !/^\d{4}-\d{2}-\d{2}$/.test(appointment_date)) {
    errors.push('Appointment date must be in YYYY-MM-DD format');
  }

  return errors;
};

// Check daily appointment limit
const checkDailyAppointmentLimit = async (medical_staff_id, appointment_date, maxDailyAppointments = 8) => {
  try {
    const result = await getOne(
      `SELECT COUNT(*) as count FROM appointments 
       WHERE medical_staff_id = ? 
       AND DATE(appointment_date) = DATE(?)
       AND status IN (?, ?)`,
      [medical_staff_id, appointment_date, APPOINTMENT_STATUS.PENDING, APPOINTMENT_STATUS.SCHEDULED]
    );

    return result.count >= maxDailyAppointments;
  } catch (error) {
    console.error('Error checking daily limit:', error);
    throw error;
  }
};

// Format appointment response with bill information
const getFormattedAppointment = async (appointmentId) => {
  try {
    const appointment = await getOne(
      `SELECT 
        a.*,
        p.full_name as patient_name,
        p.patient_id as patient_record_id,
        p.phone as patient_phone,
        p.age as patient_age,
        p.gender as patient_gender,
        ms.full_name as medical_staff_name,
        ms.staff_type,
        ms.specialization,
        ms.consultation_fee,
        u.full_name as created_by_name,
        b.bill_number,
        b.payment_status as bill_payment_status
       FROM appointments a 
       JOIN patients p ON a.patient_id = p.id 
       JOIN medical_staff ms ON a.medical_staff_id = ms.id
       LEFT JOIN users u ON a.created_by_id = u.id
       LEFT JOIN billing b ON a.bill_id = b.id
       WHERE a.id = ?`,
      [appointmentId]
    );

    return appointment;
  } catch (error) {
    console.error('❌ Error in getFormattedAppointment:', error);
    return null;
  }
};

const appointmentController = {
  // GET APPOINTMENTS WITH FILTERS - UPDATED WITH BILL FIELDS
  getAppointments: async (req, res) => {
    try {
      const {
        page = 1,
        limit = 10,
        status,
        date,
        medical_staff_id,
        patient_id,
        billing_status,
        has_bill
      } = req.query;

      const offset = (page - 1) * limit;

      let query = `
        SELECT 
          a.*, 
          p.full_name as patient_name, 
          p.patient_id as patient_record_id,
          p.phone as patient_phone,
          ms.full_name as medical_staff_name,
          ms.staff_type,
          ms.specialization,
          u.full_name as created_by_name,
          b.bill_number,
          b.payment_status as bill_payment_status
        FROM appointments a 
        JOIN patients p ON a.patient_id = p.id 
        JOIN medical_staff ms ON a.medical_staff_id = ms.id
        LEFT JOIN users u ON a.created_by_id = u.id
        LEFT JOIN billing b ON a.bill_id = b.id
        WHERE 1=1
      `;

      let countQuery = `
        SELECT COUNT(*) as total 
        FROM appointments a
        JOIN patients p ON a.patient_id = p.id 
        JOIN medical_staff ms ON a.medical_staff_id = ms.id
        WHERE 1=1
      `;

      const params = [];
      const countParams = [];

      if (status) {
        query += ' AND a.status = ?';
        countQuery += ' AND a.status = ?';
        params.push(status);
        countParams.push(status);
      }

      if (date) {
        query += ' AND DATE(a.appointment_date) = ?';
        countQuery += ' AND DATE(a.appointment_date) = ?';
        params.push(date);
        countParams.push(date);
      }

      if (medical_staff_id) {
        query += ' AND a.medical_staff_id = ?';
        countQuery += ' AND a.medical_staff_id = ?';
        params.push(medical_staff_id);
        countParams.push(medical_staff_id);
      }

      if (patient_id) {
        query += ' AND a.patient_id = ?';
        countQuery += ' AND a.patient_id = ?';
        params.push(patient_id);
        countParams.push(patient_id);
      }

      if (billing_status) {
        query += ' AND a.billing_status = ?';
        countQuery += ' AND a.billing_status = ?';
        params.push(billing_status);
        countParams.push(billing_status);
      }

      if (has_bill !== undefined) {
        if (has_bill === 'true') {
          query += ' AND a.has_bill = 1';
          countQuery += ' AND a.has_bill = 1';
        } else if (has_bill === 'false') {
          query += ' AND a.has_bill = 0';
          countQuery += ' AND a.has_bill = 0';
        }
      }

      query += ' ORDER BY a.appointment_date DESC, a.created_at DESC LIMIT ? OFFSET ?';
      params.push(parseInt(limit), offset);

      const [appointments, countResult] = await Promise.all([
        getQuery(query, params),
        getQuery(countQuery, countParams)
      ]);

      const total = countResult[0]?.total || 0;

      res.json({
        success: true,
        appointments,
        pagination: {
          page: parseInt(page),
          limit: parseInt(limit),
          total,
          pages: Math.ceil(total / limit)
        }
      });

    } catch (error) {
      console.error('❌ Get appointments error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error fetching appointments',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  },

  // GET APPOINTMENT BY ID - UPDATED WITH BILL INFO
  getAppointmentById: async (req, res) => {
    try {
      const { id } = req.params;

      const appointment = await getFormattedAppointment(id);

      if (!appointment) {
        return res.status(404).json({
          success: false,
          error: 'Appointment not found'
        });
      }

      res.json({
        success: true,
        appointment
      });

    } catch (error) {
      console.error('❌ Get appointment by ID error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error fetching appointment',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  },

  // CREATE APPOINTMENT - WITH BILL FIELDS
  createAppointment: async (req, res) => {
    let transactionStarted = false;

    try {
      console.log('🎯 Starting appointment creation process...');

      const {
        patient_id,
        medical_staff_id,
        appointment_date,
        appointment_time,
        type,
        service_type,
        reason = '',
        is_emergency = false
      } = req.body;

      // Validate required fields
      const validationErrors = validateAppointmentData(req.body);
      if (validationErrors.length > 0) {
        return res.status(400).json({
          success: false,
          error: 'Validation failed',
          details: validationErrors
        });
      }

      // Start transaction
      await beginTransaction();
      transactionStarted = true;

      // Verify patient exists
      const patient = await getOne('SELECT id, full_name FROM patients WHERE id = ?', [patient_id]);
      if (!patient) {
        await rollbackTransaction();
        return res.status(404).json({
          success: false,
          error: 'Patient not found'
        });
      }

      // Verify medical staff exists and is available
      const staffInfo = await getOne(
        `SELECT ms.*
         FROM medical_staff ms 
         WHERE ms.id = ? AND ms.is_available = 1`,
        [medical_staff_id]
      );

      if (!staffInfo) {
        await rollbackTransaction();
        return res.status(404).json({
          success: false,
          error: 'Medical professional not found or not available'
        });
      }

      // Calculate service fee based on staff type and service
      let serviceFee = staffInfo.consultation_fee || 0;

      // For nurse services, calculate fee based on service type
      if (staffInfo.staff_type === 'nurse' && service_type) {
        const nurseService = await getOne(
          'SELECT base_fee FROM nurse_services WHERE service_code = ? AND is_active = 1',
          [service_type]
        );

        if (nurseService) {
          serviceFee = nurseService.base_fee;
        } else {
          await rollbackTransaction();
          return res.status(400).json({
            success: false,
            error: 'Invalid nurse service type'
          });
        }
      }

      // For emergency nurse services, add emergency fee
      if (staffInfo.staff_type === 'nurse' && is_emergency) {
        serviceFee += 25.00; // Emergency surcharge
      }

      // Check daily appointment limit for non-emergency appointments
      if (!is_emergency) {
        const atLimit = await checkDailyAppointmentLimit(
          medical_staff_id,
          appointment_date,
          staffInfo.max_daily_appointments
        );

        if (atLimit) {
          await rollbackTransaction();
          return res.status(400).json({
            success: false,
            error: `Medical professional has reached the maximum of ${staffInfo.max_daily_appointments} appointments for this day`
          });
        }
      }

      // Create appointment with 'pending' status and bill fields
      const result = await runQuery(
        `INSERT INTO appointments (
          patient_id, medical_staff_id, appointment_date, appointment_time, type, service_type, reason, 
          is_emergency, status, billing_status, created_by_id, service_fee, bill_id, has_bill, created_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL, 0, datetime('now'))`,
        [
          patient_id,
          medical_staff_id,
          appointment_date,
          appointment_time,
          type,
          service_type,
          reason,
          is_emergency ? 1 : 0,
          APPOINTMENT_STATUS.PENDING,
          BILLING_STATUS.UNBILLED,
          req.user.id,
          serviceFee
        ]
      );

      console.log('✅ Appointment inserted - ID:', result.lastID);

      // Create patient history record
      await runQuery(
        `INSERT INTO patient_history (
          patient_id, service_type, service_id, service_date, description,
          provider_name, provider_type, status
        ) VALUES (?, ?, ?, datetime('now'), ?, ?, ?, ?)`,
        [
          patient_id,
          'appointment',
          result.lastID,
          `${type}${service_type ? ` - ${service_type}` : ''} appointment with ${staffInfo.full_name}`,
          staffInfo.full_name,
          staffInfo.staff_type,
          APPOINTMENT_STATUS.PENDING
        ]
      );

      // Commit transaction
      await commitTransaction();
      transactionStarted = false;

      // Get complete appointment details
      const appointment = await getFormattedAppointment(result.lastID);

      console.log('🎉 Appointment created successfully with pending status');

      res.status(201).json({
        success: true,
        message: 'Appointment created successfully',
        appointment,
        service_fee: serviceFee,
        requires_billing: serviceFee > 0 // Indicate if billing is needed
      });

    } catch (error) {
      console.error('💥 CRITICAL ERROR in createAppointment:', error);

      if (transactionStarted) {
        try {
          await rollbackTransaction();
          console.log('✅ Transaction rolled back');
        } catch (rollbackError) {
          console.error('❌ Error rolling back transaction:', rollbackError);
        }
      }

      res.status(500).json({
        success: false,
        error: 'Server error creating appointment',
        details: process.env.NODE_ENV === 'development' ? error.message : 'Internal server error'
      });
    }
  },

  // UPDATE APPOINTMENT BILLING INFORMATION
  updateAppointmentBilling: async (req, res) => {
    let transactionStarted = false;

    try {
      const { id } = req.params;
      const { bill_id, billing_status } = req.body;

      console.log('💰 Updating appointment billing info:', { id, bill_id, billing_status });

      // Validate billing status
      if (billing_status && !Object.values(BILLING_STATUS).includes(billing_status)) {
        return res.status(400).json({
          success: false,
          error: `Invalid billing status. Must be one of: ${Object.values(BILLING_STATUS).join(', ')}`
        });
      }

      // Check if appointment exists
      const appointment = await getOne('SELECT * FROM appointments WHERE id = ?', [id]);
      if (!appointment) {
        return res.status(404).json({
          success: false,
          error: 'Appointment not found'
        });
      }

      // If bill_id is provided, verify the bill exists
      if (bill_id) {
        const bill = await getOne('SELECT id FROM billing WHERE id = ?', [bill_id]);
        if (!bill) {
          return res.status(404).json({
            success: false,
            error: 'Bill not found'
          });
        }
      }

      await beginTransaction();
      transactionStarted = true;

      // Update appointment billing information
      const updateData = {
        billing_status: billing_status || appointment.billing_status,
        bill_id: bill_id !== undefined ? bill_id : appointment.bill_id,
        has_bill: bill_id ? 1 : 0,
        updated_at: new Date().toISOString()
      };

      const result = await runQuery(
        `UPDATE appointments SET 
         billing_status = ?, 
         bill_id = ?, 
         has_bill = ?, 
         updated_at = datetime('now')
         WHERE id = ?`,
        [updateData.billing_status, updateData.bill_id, updateData.has_bill, id]
      );

      if (result.changes === 0) {
        await rollbackTransaction();
        return res.status(404).json({
          success: false,
          error: 'Appointment not found or no changes made'
        });
      }

      await commitTransaction();
      transactionStarted = false;

      const updatedAppointment = await getFormattedAppointment(id);

      console.log('✅ Appointment billing info updated successfully');

      res.json({
        success: true,
        message: 'Appointment billing information updated successfully',
        appointment: updatedAppointment
      });

    } catch (error) {
      console.error('❌ Update appointment billing error:', error);

      if (transactionStarted) {
        try {
          await rollbackTransaction();
        } catch (rollbackError) {
          console.error('❌ Error rolling back transaction:', rollbackError);
        }
      }

      res.status(500).json({
        success: false,
        error: 'Server error updating appointment billing',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  },

  // UPDATE APPOINTMENT DETAILS - UPDATED WITH BILL FIELDS
  updateAppointment: async (req, res) => {
    let transactionStarted = false;

    try {
      const { id } = req.params;
      const {
        patient_id,
        medical_staff_id,
        appointment_date,
        appointment_time,
        type,
        service_type,
        reason = '',
        is_emergency = false
      } = req.body;

      console.log('🔄 Updating appointment ID:', id);

      // Validate required fields
      const validationErrors = validateAppointmentData(req.body);
      if (validationErrors.length > 0) {
        return res.status(400).json({
          success: false,
          error: 'Validation failed',
          details: validationErrors
        });
      }

      // Check if appointment exists and get current status
      const existingAppointment = await getOne(
        `SELECT a.*, ms.staff_type, ms.consultation_fee 
         FROM appointments a 
         JOIN medical_staff ms ON a.medical_staff_id = ms.id 
         WHERE a.id = ?`,
        [id]
      );

      if (!existingAppointment) {
        return res.status(404).json({
          success: false,
          error: 'Appointment not found'
        });
      }

      // Only allow editing pending appointments
      if (existingAppointment.status !== APPOINTMENT_STATUS.PENDING) {
        return res.status(400).json({
          success: false,
          error: 'Only pending appointments can be edited'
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

      // Verify medical staff exists and is available
      const staffInfo = await getOne(
        `SELECT ms.*
         FROM medical_staff ms 
         WHERE ms.id = ? AND ms.is_available = 1`,
        [medical_staff_id]
      );

      if (!staffInfo) {
        return res.status(404).json({
          success: false,
          error: 'Medical professional not found or not available'
        });
      }

      // Calculate service fee based on staff type and service
      let serviceFee = staffInfo.consultation_fee || 0;

      // For nurse services, calculate fee based on service type
      if (staffInfo.staff_type === 'nurse' && service_type) {
        const nurseService = await getOne(
          'SELECT base_fee FROM nurse_services WHERE service_code = ? AND is_active = 1',
          [service_type]
        );

        if (nurseService) {
          serviceFee = nurseService.base_fee;
        } else {
          return res.status(400).json({
            success: false,
            error: 'Invalid nurse service type'
          });
        }
      }

      // For emergency nurse services, add emergency fee
      if (staffInfo.staff_type === 'nurse' && is_emergency) {
        serviceFee += 25.00; // Emergency surcharge
      }

      // Check daily appointment limit for non-emergency appointments
      if (!is_emergency) {
        const atLimit = await checkDailyAppointmentLimit(
          medical_staff_id,
          appointment_date,
          staffInfo.max_daily_appointments
        );

        if (atLimit) {
          return res.status(400).json({
            success: false,
            error: `Medical professional has reached the maximum of ${staffInfo.max_daily_appointments} appointments for this day`
          });
        }
      }

      // Start transaction
      await beginTransaction();
      transactionStarted = true;

      // Update appointment
      const result = await runQuery(
        `UPDATE appointments SET
          patient_id = ?,
          medical_staff_id = ?,
          appointment_date = ?,
          appointment_time = ?,
          type = ?,
          service_type = ?,
          reason = ?,
          is_emergency = ?,
          service_fee = ?,
          updated_at = datetime('now')
        WHERE id = ?`,
        [
          patient_id,
          medical_staff_id,
          appointment_date,
          appointment_time,
          type,
          service_type,
          reason,
          is_emergency ? 1 : 0,
          serviceFee,
          id
        ]
      );

      if (result.changes === 0) {
        await rollbackTransaction();
        return res.status(404).json({
          success: false,
          error: 'Appointment not found or no changes made'
        });
      }

      // Update patient history
      await runQuery(
        `INSERT INTO patient_history (
          patient_id, service_type, service_id, service_date, description,
          provider_name, provider_type, status
        ) VALUES (?, ?, ?, datetime('now'), ?, ?, ?, ?)`,
        [
          patient_id,
          'appointment',
          id,
          `${type}${service_type ? ` - ${service_type}` : ''} appointment updated with ${staffInfo.full_name}`,
          staffInfo.full_name,
          staffInfo.staff_type,
          APPOINTMENT_STATUS.PENDING
        ]
      );

      // Get updated appointment
      const updatedAppointment = await getFormattedAppointment(id);

      // Commit transaction
      await commitTransaction();
      transactionStarted = false;

      console.log('✅ Appointment updated successfully:', id);

      res.json({
        success: true,
        message: 'Appointment updated successfully',
        appointment: updatedAppointment
      });

    } catch (error) {
      console.error('❌ Update appointment error:', error);

      if (transactionStarted) {
        try {
          await rollbackTransaction();
          console.log('✅ Transaction rolled back');
        } catch (rollbackError) {
          console.error('❌ Error rolling back transaction:', rollbackError);
        }
      }

      if (error.code === 'SQLITE_CONSTRAINT') {
        return res.status(400).json({
          success: false,
          error: 'Database constraint error',
          details: error.message
        });
      }

      res.status(500).json({
        success: false,
        error: 'Server error updating appointment',
        details: process.env.NODE_ENV === 'development' ? error.message : 'Internal server error'
      });
    }
  },

  // UPDATE APPOINTMENT STATUS - MISSING METHOD ADDED
  updateAppointmentStatus: async (req, res) => {
    let transactionStarted = false;

    try {
      const { id } = req.params;
      const { status, notes } = req.body;
      const user = req.user;

      console.log('🔄 Updating appointment status:', id, 'to:', status, 'by user:', user.role);

      if (!Object.values(APPOINTMENT_STATUS).includes(status)) {
        return res.status(400).json({
          success: false,
          error: `Invalid status. Must be one of: ${Object.values(APPOINTMENT_STATUS).join(', ')}`
        });
      }

      // Check if appointment exists and get current status
      const appointment = await getOne(
        `SELECT a.*
         FROM appointments a 
         WHERE a.id = ?`,
        [id]
      );

      if (!appointment) {
        return res.status(404).json({
          success: false,
          error: 'Appointment not found'
        });
      }

      await beginTransaction();
      transactionStarted = true;

      // Update appointment status
      const result = await runQuery(
        'UPDATE appointments SET status = ?, notes = ?, updated_at = datetime("now") WHERE id = ?',
        [status, notes, id]
      );

      if (result.changes === 0) {
        await rollbackTransaction();
        return res.status(404).json({
          success: false,
          error: 'Appointment not found'
        });
      }

      // Update patient history
      await runQuery(
        `INSERT INTO patient_history (
          patient_id, service_type, service_id, service_date, description,
          provider_name, provider_type, status, notes
        ) VALUES (?, ?, ?, datetime('now'), ?, ?, ?, ?, ?)`,
        [
          appointment.patient_id,
          'appointment',
          id,
          `Appointment status updated to ${status}`,
          null,
          null,
          status,
          notes || ''
        ]
      );

      await commitTransaction();
      transactionStarted = false;

      const updatedAppointment = await getFormattedAppointment(id);

      console.log('✅ Appointment status updated successfully:', id);

      res.json({
        success: true,
        message: 'Appointment status updated successfully',
        appointment: updatedAppointment
      });

    } catch (error) {
      console.error('❌ Update appointment status error:', error);

      if (transactionStarted) {
        await rollbackTransaction();
      }

      res.status(500).json({
        success: false,
        error: 'Server error updating appointment status',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  },

  // GET APPOINTMENT STATS - MISSING METHOD ADDED
  getAppointmentStats: async (req, res) => {
    try {
      const today = new Date().toISOString().split('T')[0];

      const [
        pendingResult,
        scheduledResult,
        cancelledResult,
        todayResult,
        completedResult,
        unbilledResult,
        billedResult,
        paidResult
      ] = await Promise.all([
        getQuery('SELECT COUNT(*) as count FROM appointments WHERE status = ?', [APPOINTMENT_STATUS.PENDING]),
        getQuery('SELECT COUNT(*) as count FROM appointments WHERE status = ?', [APPOINTMENT_STATUS.SCHEDULED]),
        getQuery('SELECT COUNT(*) as count FROM appointments WHERE status = ?', [APPOINTMENT_STATUS.CANCELLED]),
        getQuery('SELECT COUNT(*) as count FROM appointments WHERE DATE(appointment_date) = ? AND status = ?',
          [today, APPOINTMENT_STATUS.SCHEDULED]),
        getQuery('SELECT COUNT(*) as count FROM appointments WHERE status = ?', [APPOINTMENT_STATUS.COMPLETED]),
        getQuery('SELECT COUNT(*) as count FROM appointments WHERE billing_status = ?', [BILLING_STATUS.UNBILLED]),
        getQuery('SELECT COUNT(*) as count FROM appointments WHERE billing_status = ?', [BILLING_STATUS.BILLED]),
        getQuery('SELECT COUNT(*) as count FROM appointments WHERE billing_status = ?', [BILLING_STATUS.PAID])
      ]);

      const stats = {
        pending: pendingResult[0].count,
        scheduled: scheduledResult[0].count,
        cancelled: cancelledResult[0].count,
        completed: completedResult[0].count,
        today: todayResult[0].count,
        unbilled: unbilledResult[0].count,
        billed: billedResult[0].count,
        paid: paidResult[0].count,
        total: pendingResult[0].count + scheduledResult[0].count + cancelledResult[0].count + completedResult[0].count
      };

      res.json({
        success: true,
        stats
      });

    } catch (error) {
      console.error('❌ Get appointment stats error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error fetching appointment stats',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  },

  // GET PATIENT HISTORY - MISSING METHOD ADDED
  getPatientHistory: async (req, res) => {
    try {
      const { patient_id } = req.params;
      const { page = 1, limit = 10, service_type } = req.query;
      const offset = (page - 1) * limit;

      let query = `
        SELECT * FROM patient_history 
        WHERE patient_id = ?
      `;

      let countQuery = `
        SELECT COUNT(*) as total FROM patient_history 
        WHERE patient_id = ?
      `;

      const params = [patient_id];
      const countParams = [patient_id];

      if (service_type) {
        query += ' AND service_type = ?';
        countQuery += ' AND service_type = ?';
        params.push(service_type);
        countParams.push(service_type);
      }

      query += ' ORDER BY service_date DESC, created_at DESC LIMIT ? OFFSET ?';
      params.push(parseInt(limit), offset);

      const [history, countResult] = await Promise.all([
        getQuery(query, params),
        getQuery(countQuery, countParams)
      ]);

      const total = countResult[0]?.total || 0;

      res.json({
        success: true,
        history,
        pagination: {
          page: parseInt(page),
          limit: parseInt(limit),
          total,
          pages: Math.ceil(total / limit)
        }
      });

    } catch (error) {
      console.error('❌ Get patient history error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error fetching patient history',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  },

  // GET APPOINTMENTS WITHOUT BILLS - SIMPLIFIED WITH HAS_BILL FIELD
  getAppointmentsWithoutBills: async (req, res) => {
    try {
      const {
        page = 1,
        limit = 10,
        date_from,
        date_to
      } = req.query;

      const offset = (page - 1) * limit;

      let query = `
        SELECT 
          a.*, 
          p.full_name as patient_name, 
          p.patient_id as patient_record_id,
          p.phone as patient_phone,
          ms.full_name as medical_staff_name,
          ms.staff_type,
          ms.specialization
        FROM appointments a 
        JOIN patients p ON a.patient_id = p.id 
        JOIN medical_staff ms ON a.medical_staff_id = ms.id
        WHERE a.has_bill = 0
        AND a.service_fee > 0
        AND a.status IN (?, ?)
      `;

      let countQuery = `
        SELECT COUNT(*) as total 
        FROM appointments a
        WHERE a.has_bill = 0
        AND a.service_fee > 0
        AND a.status IN (?, ?)
      `;

      const params = [APPOINTMENT_STATUS.PENDING, APPOINTMENT_STATUS.SCHEDULED];
      const countParams = [APPOINTMENT_STATUS.PENDING, APPOINTMENT_STATUS.SCHEDULED];

      if (date_from) {
        query += ' AND DATE(a.appointment_date) >= ?';
        countQuery += ' AND DATE(a.appointment_date) >= ?';
        params.push(date_from);
        countParams.push(date_from);
      }

      if (date_to) {
        query += ' AND DATE(a.appointment_date) <= ?';
        countQuery += ' AND DATE(a.appointment_date) <= ?';
        params.push(date_to);
        countParams.push(date_to);
      }

      query += ' ORDER BY a.appointment_date DESC, a.created_at DESC LIMIT ? OFFSET ?';
      params.push(parseInt(limit), offset);

      const [appointments, countResult] = await Promise.all([
        getQuery(query, params),
        getQuery(countQuery, countParams)
      ]);

      const total = countResult[0]?.total || 0;

      res.json({
        success: true,
        appointments,
        pagination: {
          page: parseInt(page),
          limit: parseInt(limit),
          total,
          pages: Math.ceil(total / limit)
        }
      });

    } catch (error) {
      console.error('❌ Get appointments without bills error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error fetching appointments without bills',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  }
};

module.exports = appointmentController;