// // controllers/appointmentController.js - Completely Refactored
// const { 
//   runQuery, 
//   getQuery, 
//   getOne, 
//   beginTransaction, 
//   commitTransaction, 
//   rollbackTransaction 
// } = require('../config/database');

// // Constants
// const APPOINTMENT_STATUS = {
//   SCHEDULED: 'scheduled',
//   COMPLETED: 'completed',
//   CANCELLED: 'cancelled',
//   NO_SHOW: 'noShow'
// };

// const APPOINTMENT_TYPES = [
//   'consultation',
//   'checkup',
//   'follow_up',
//   'emergency',
//   'surgery',
//   'lab_test'
// ];

// // Validation helpers
// const validateAppointmentData = (data) => {
//   const { patient_id, doctor_id, appointment_date, type } = data;
//   const errors = [];

//   if (!patient_id) errors.push('Patient ID is required');
//   if (!doctor_id) errors.push('Doctor ID is required');
//   if (!appointment_date) errors.push('Appointment date is required');
//   if (!type) errors.push('Appointment type is required');

//   if (type && !APPOINTMENT_TYPES.includes(type)) {
//     errors.push(`Invalid appointment type. Must be one of: ${APPOINTMENT_TYPES.join(', ')}`);
//   }

//   // Validate date format (YYYY-MM-DD)
//   if (appointment_date && !/^\d{4}-\d{2}-\d{2}$/.test(appointment_date)) {
//     errors.push('Appointment date must be in YYYY-MM-DD format');
//   }

//   return errors;
// };

// // Check daily appointment limit
// const checkDailyAppointmentLimit = async (doctor_id, appointment_date, maxDailyAppointments = 8) => {
//   try {
//     const result = await getOne(
//       `SELECT COUNT(*) as count FROM appointments 
//        WHERE doctor_id = ? 
//        AND DATE(appointment_date) = DATE(?)
//        AND status != ?`,
//       [doctor_id, appointment_date, APPOINTMENT_STATUS.CANCELLED]
//     );

//     return result.count >= maxDailyAppointments;
//   } catch (error) {
//     console.error('Error checking daily limit:', error);
//     throw error;
//   }
// };

// // Format appointment response
// const getFormattedAppointment = async (appointmentId) => {
//   try {
//     console.log('🔍 Retrieving appointment with ID:', appointmentId);
    
//     const appointment = await getOne(
//       `SELECT 
//         a.*,
//         p.full_name as patient_name,
//         p.patient_id as patient_record_id,
//         p.phone as patient_phone,
//         p.age as patient_age,
//         p.gender as patient_gender,
//         d.specialization,
//         u.full_name as doctor_name,
//         u.email as doctor_email,
//         u.phone as doctor_phone,
//         u2.full_name as created_by_name
//        FROM appointments a 
//        JOIN patients p ON a.patient_id = p.id 
//        JOIN doctors d ON a.doctor_id = d.id
//        JOIN users u ON d.user_id = u.id
//        LEFT JOIN users u2 ON a.created_by_id = u2.id
//        WHERE a.id = ?`,
//       [appointmentId]
//     );
    
//     return appointment;
//   } catch (error) {
//     console.error('❌ Error in getFormattedAppointment:', error);
//     return null;
//   }
// };

// // Get doctor availability
// const getDoctorAvailability = async (doctor_id, startDate, days = 14) => {
//   try {
//     const doctor = await getOne(
//       `SELECT available_days, max_daily_appointments FROM doctors WHERE id = ?`,
//       [doctor_id]
//     );

//     if (!doctor) return [];

//     const availableDays = doctor.available_days ? JSON.parse(doctor.available_days) : ['monday', 'tuesday', 'wednesday', 'thursday', 'friday'];
//     const maxDailyAppointments = doctor.max_daily_appointments || 8;

//     const availability = [];

//     for (let i = 1; i <= days; i++) {
//       const date = new Date(startDate);
//       date.setDate(date.getDate() + i);

//       const dayNames = ['sunday', 'monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday'];
//       const currentDay = dayNames[date.getDay()];

//       if (availableDays.includes(currentDay)) {
//         const countResult = await getOne(
//           `SELECT COUNT(*) as count FROM appointments 
//            WHERE doctor_id = ? 
//            AND DATE(appointment_date) = DATE(?)
//            AND status != ?`,
//           [doctor_id, date.toISOString().split('T')[0], APPOINTMENT_STATUS.CANCELLED]
//         );

//         const appointmentCount = countResult.count;
//         const availableSlots = maxDailyAppointments - appointmentCount;

//         if (availableSlots > 0) {
//           const availabilityScore = Math.round((availableSlots / maxDailyAppointments) * 100);

//           availability.push({
//             date: date.toISOString().split('T')[0],
//             day: currentDay,
//             appointment_count: appointmentCount,
//             max_appointments: maxDailyAppointments,
//             available_slots: availableSlots,
//             availability_score: availabilityScore
//           });
//         }
//       }
//     }

//     availability.sort((a, b) => b.availability_score - a.availability_score);
//     return availability.slice(0, 6);
//   } catch (error) {
//     console.error('Error getting doctor availability:', error);
//     return [];
//   }
// };

// // Main controller methods
// const appointmentController = {
//   // CREATE APPOINTMENT - COMPLETELY REFACTORED
//   createAppointment: async (req, res) => {
//     let transactionStarted = false;
    
//     try {
//       console.log('🎯 Starting appointment creation process...');
//       console.log('👤 User:', req.user);
//       console.log('📦 Request body:', req.body);

//       const {
//         patient_id,
//         doctor_id,
//         appointment_date,
//         type,
//         reason = '',
//         is_emergency = false
//       } = req.body;

//       // Validate required fields
//       const validationErrors = validateAppointmentData(req.body);
//       if (validationErrors.length > 0) {
//         return res.status(400).json({
//           error: 'Validation failed',
//           details: validationErrors
//         });
//       }

//       // Start transaction
//       await beginTransaction();
//       transactionStarted = true;
//       console.log('✅ Transaction started');

//       // Verify patient exists
//       const patient = await getOne('SELECT id FROM patients WHERE id = ?', [patient_id]);
//       if (!patient) {
//         await rollbackTransaction();
//         return res.status(404).json({
//           error: 'Patient not found'
//         });
//       }

//       // Verify doctor exists and is available
//       const doctorInfo = await getOne(
//         `SELECT d.id, u.full_name, d.is_available, d.max_daily_appointments 
//          FROM doctors d 
//          JOIN users u ON d.user_id = u.id 
//          WHERE d.id = ?`,
//         [doctor_id]
//       );
      
//       if (!doctorInfo) {
//         await rollbackTransaction();
//         return res.status(404).json({
//           error: 'Doctor not found'
//         });
//       }

//       if (!doctorInfo.is_available) {
//         await rollbackTransaction();
//         return res.status(400).json({
//           error: 'Doctor is not available for new appointments'
//         });
//       }

//       // Check daily appointment limit
//       const atLimit = await checkDailyAppointmentLimit(
//         doctor_id, 
//         appointment_date, 
//         doctorInfo.max_daily_appointments
//       );

//       if (atLimit) {
//         await rollbackTransaction();
//         return res.status(400).json({
//           error: `Doctor has reached the maximum of ${doctorInfo.max_daily_appointments} appointments for this day`
//         });
//       }

//       // Create appointment using runQuery
//       console.log('📝 Inserting appointment into database...');
//       const result = await runQuery(
//         `INSERT INTO appointments (
//           patient_id, doctor_id, appointment_date, type, reason, 
//           is_emergency, status, created_by_id, created_at
//         ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, datetime('now'))`,
//         [
//           patient_id, 
//           doctor_id, 
//           appointment_date, 
//           type,
//           reason, 
//           is_emergency ? 1 : 0,
//           APPOINTMENT_STATUS.SCHEDULED,
//           req.user.id
//         ]
//       );

//       console.log('✅ Appointment inserted - ID:', result.lastID);

//       if (!result.lastID) {
//         await rollbackTransaction();
//         return res.status(500).json({
//           error: 'Failed to create appointment - no ID returned'
//         });
//       }

//       // Get complete appointment details
//       const appointment = await getFormattedAppointment(result.lastID);

//       if (!appointment) {
//         await rollbackTransaction();
//         return res.status(500).json({
//           error: 'Failed to retrieve created appointment'
//         });
//       }

//       // Commit transaction
//       await commitTransaction();
//       transactionStarted = false;
//       console.log('✅ Transaction committed');

//       console.log('🎉 Appointment created successfully:', appointment.id);

//       res.status(201).json({
//         message: 'Appointment scheduled successfully',
//         appointment
//       });

//     } catch (error) {
//       console.error('💥 CRITICAL ERROR in createAppointment:', error);
      
//       // Rollback transaction if it was started
//       if (transactionStarted) {
//         try {
//           await rollbackTransaction();
//           console.log('✅ Transaction rolled back');
//         } catch (rollbackError) {
//           console.error('❌ Error rolling back transaction:', rollbackError);
//         }
//       }

//       res.status(500).json({
//         error: 'Server error creating appointment',
//         details: process.env.NODE_ENV === 'development' ? error.message : 'Internal server error'
//       });
//     }
//   },

//   // GET APPOINTMENTS
//   getAppointments: async (req, res) => {
//     try {
//       const {
//         page = 1,
//         limit = 10,
//         status,
//         date,
//         doctor_id,
//         patient_id
//       } = req.query;

//       const offset = (page - 1) * limit;

//       let query = `
//         SELECT 
//           a.*, 
//           p.full_name as patient_name, 
//           p.patient_id as patient_record_id,
//           p.phone as patient_phone,
//           d.specialization,
//           u.full_name as doctor_name,
//           u.email as doctor_email
//         FROM appointments a 
//         JOIN patients p ON a.patient_id = p.id 
//         JOIN doctors d ON a.doctor_id = d.id
//         JOIN users u ON d.user_id = u.id
//         WHERE 1=1
//       `;

//       let countQuery = `
//         SELECT COUNT(*) as total 
//         FROM appointments a
//         JOIN patients p ON a.patient_id = p.id 
//         JOIN doctors d ON a.doctor_id = d.id
//         JOIN users u ON d.user_id = u.id
//         WHERE 1=1
//       `;

//       const params = [];
//       const countParams = [];

//       if (status) {
//         query += ' AND a.status = ?';
//         countQuery += ' AND a.status = ?';
//         params.push(status);
//         countParams.push(status);
//       }

//       if (date) {
//         query += ' AND DATE(a.appointment_date) = ?';
//         countQuery += ' AND DATE(a.appointment_date) = ?';
//         params.push(date);
//         countParams.push(date);
//       }

//       if (doctor_id) {
//         query += ' AND a.doctor_id = ?';
//         countQuery += ' AND a.doctor_id = ?';
//         params.push(doctor_id);
//         countParams.push(doctor_id);
//       }

//       if (patient_id) {
//         query += ' AND a.patient_id = ?';
//         countQuery += ' AND a.patient_id = ?';
//         params.push(patient_id);
//         countParams.push(patient_id);
//       }

//       query += ' ORDER BY a.appointment_date DESC, a.created_at DESC LIMIT ? OFFSET ?';
//       params.push(parseInt(limit), offset);

//       const [appointments, countResult] = await Promise.all([
//         getQuery(query, params),
//         getQuery(countQuery, countParams)
//       ]);

//       const total = countResult[0]?.total || 0;

//       res.json({
//         appointments,
//         pagination: {
//           page: parseInt(page),
//           limit: parseInt(limit),
//           total,
//           pages: Math.ceil(total / limit)
//         }
//       });

//     } catch (error) {
//       console.error('❌ Get appointments error:', error);
//       res.status(500).json({
//         error: 'Server error fetching appointments',
//         details: process.env.NODE_ENV === 'development' ? error.message : undefined
//       });
//     }
//   },

//   // GET APPOINTMENT BY ID
//   getAppointmentById: async (req, res) => {
//     try {
//       const { id } = req.params;

//       const appointment = await getFormattedAppointment(id);

//       if (!appointment) {
//         return res.status(404).json({
//           error: 'Appointment not found'
//         });
//       }

//       res.json({
//         appointment
//       });

//     } catch (error) {
//       console.error('❌ Get appointment by ID error:', error);
//       res.status(500).json({
//         error: 'Server error fetching appointment',
//         details: process.env.NODE_ENV === 'development' ? error.message : undefined
//       });
//     }
//   },

//   // GET AVAILABLE DOCTORS
//   getAvailableDoctors: async (req, res) => {
//     try {
//       const { date, specialization } = req.query;

//       let query = `
//         SELECT 
//           d.*,
//           u.full_name,
//           u.email,
//           u.phone,
//           d.available_days,
//           d.max_daily_appointments
//         FROM doctors d
//         JOIN users u ON d.user_id = u.id
//         WHERE d.is_available = 1
//       `;

//       const params = [];

//       if (date) {
//         query += ` AND d.id NOT IN (
//           SELECT doctor_id FROM appointments 
//           WHERE DATE(appointment_date) = DATE(?) 
//           AND status != ?
//           GROUP BY doctor_id
//           HAVING COUNT(*) >= d.max_daily_appointments
//         )`;
//         params.push(date, APPOINTMENT_STATUS.CANCELLED);
//       }

//       if (specialization) {
//         query += ' AND d.specialization = ?';
//         params.push(specialization);
//       }

//       query += ' ORDER BY u.full_name';

//       const doctors = await getQuery(query, params);

//       res.json({
//         doctors
//       });

//     } catch (error) {
//       console.error('❌ Get available doctors error:', error);
//       res.status(500).json({
//         error: 'Server error fetching available doctors',
//         details: process.env.NODE_ENV === 'development' ? error.message : undefined
//       });
//     }
//   },

//   // GET AVAILABLE DATES
//   getAvailableDates: async (req, res) => {
//     try {
//       const { doctor_id } = req.query;

//       if (!doctor_id) {
//         return res.status(400).json({
//           error: 'Doctor ID is required'
//         });
//       }

//       const availability = await getDoctorAvailability(doctor_id, new Date(), 14);

//       res.json({
//         available_dates: availability
//       });

//     } catch (error) {
//       console.error('❌ Get available dates error:', error);
//       res.status(500).json({
//         error: 'Server error fetching available dates',
//         details: process.env.NODE_ENV === 'development' ? error.message : undefined
//       });
//     }
//   },

//   // UPDATE APPOINTMENT STATUS
//   updateAppointmentStatus: async (req, res) => {
//     try {
//       const { id } = req.params;
//       const { status } = req.body;

//       console.log('🔄 Updating appointment status:', id, 'to:', status);

//       if (!Object.values(APPOINTMENT_STATUS).includes(status)) {
//         return res.status(400).json({
//           error: `Invalid status. Must be one of: ${Object.values(APPOINTMENT_STATUS).join(', ')}`
//         });
//       }

//       const result = await runQuery(
//         'UPDATE appointments SET status = ?, updated_at = datetime("now") WHERE id = ?',
//         [status, id]
//       );

//       if (result.changes === 0) {
//         return res.status(404).json({ error: 'Appointment not found' });
//       }

//       const appointment = await getFormattedAppointment(id);

//       console.log('✅ Appointment status updated successfully:', id);

//       res.json({
//         message: 'Appointment status updated successfully',
//         appointment
//       });

//     } catch (error) {
//       console.error('❌ Update appointment status error:', error);
//       res.status(500).json({
//         error: 'Server error updating appointment status',
//         details: process.env.NODE_ENV === 'development' ? error.message : undefined
//       });
//     }
//   },

//   // UPDATE APPOINTMENT
//   updateAppointment: async (req, res) => {
//     let transactionStarted = false;
    
//     try {
//       const { id } = req.params;
//       const updateData = req.body;

//       console.log('📦 Updating appointment:', id, 'with data:', updateData);

//       // Check if appointment exists
//       const existingAppointment = await getOne('SELECT * FROM appointments WHERE id = ?', [id]);
//       if (!existingAppointment) {
//         return res.status(404).json({ error: 'Appointment not found' });
//       }

//       await beginTransaction();
//       transactionStarted = true;

//       // Build dynamic update query
//       const updateFields = [];
//       const updateParams = [];

//       const allowedFields = ['patient_id', 'doctor_id', 'appointment_date', 'type', 'reason', 'is_emergency', 'status'];
      
//       allowedFields.forEach(field => {
//         if (updateData[field] !== undefined) {
//           updateFields.push(`${field} = ?`);
//           updateParams.push(field === 'is_emergency' ? (updateData[field] ? 1 : 0) : updateData[field]);
//         }
//       });

//       if (updateFields.length === 0) {
//         await rollbackTransaction();
//         return res.status(400).json({ error: 'No valid fields to update' });
//       }

//       updateFields.push('updated_at = datetime("now")');
//       updateParams.push(id);

//       const updateQuery = `UPDATE appointments SET ${updateFields.join(', ')} WHERE id = ?`;

//       const result = await runQuery(updateQuery, updateParams);

//       if (result.changes === 0) {
//         await rollbackTransaction();
//         return res.status(404).json({ error: 'Appointment not found or no changes made' });
//       }

//       // Get updated appointment
//       const appointment = await getFormattedAppointment(id);

//       await commitTransaction();
//       transactionStarted = false;

//       console.log('✅ Appointment updated successfully:', id);

//       res.json({
//         message: 'Appointment updated successfully',
//         appointment
//       });

//     } catch (error) {
//       console.error('❌ Update appointment error:', error);
      
//       if (transactionStarted) {
//         await rollbackTransaction();
//       }
      
//       res.status(500).json({
//         error: 'Server error updating appointment',
//         details: process.env.NODE_ENV === 'development' ? error.message : undefined
//       });
//     }
//   },

//   // DELETE APPOINTMENT
//   deleteAppointment: async (req, res) => {
//     try {
//       const { id } = req.params;

//       console.log('🗑️ Deleting appointment:', id);

//       const result = await runQuery('DELETE FROM appointments WHERE id = ?', [id]);

//       if (result.changes === 0) {
//         return res.status(404).json({ error: 'Appointment not found' });
//       }

//       console.log('✅ Appointment deleted successfully:', id);

//       res.json({
//         message: 'Appointment deleted successfully'
//       });

//     } catch (error) {
//       console.error('❌ Delete appointment error:', error);
//       res.status(500).json({
//         error: 'Server error deleting appointment',
//         details: process.env.NODE_ENV === 'development' ? error.message : undefined
//       });
//     }
//   },

//   // GET APPOINTMENT STATS
//   getAppointmentStats: async (req, res) => {
//     try {
//       const today = new Date().toISOString().split('T')[0];

//       const [
//         scheduledResult,
//         completedResult,
//         todayResult,
//         cancelledResult
//       ] = await Promise.all([
//         getQuery('SELECT COUNT(*) as count FROM appointments WHERE status = ?', [APPOINTMENT_STATUS.SCHEDULED]),
//         getQuery('SELECT COUNT(*) as count FROM appointments WHERE status = ?', [APPOINTMENT_STATUS.COMPLETED]),
//         getQuery('SELECT COUNT(*) as count FROM appointments WHERE DATE(appointment_date) = ? AND status = ?', [today, APPOINTMENT_STATUS.SCHEDULED]),
//         getQuery('SELECT COUNT(*) as count FROM appointments WHERE status = ?', [APPOINTMENT_STATUS.CANCELLED])
//       ]);

//       const stats = {
//         scheduled: scheduledResult[0].count,
//         completed: completedResult[0].count,
//         today: todayResult[0].count,
//         cancelled: cancelledResult[0].count,
//         total: scheduledResult[0].count + completedResult[0].count + cancelledResult[0].count
//       };

//       res.json(stats);

//     } catch (error) {
//       console.error('❌ Get appointment stats error:', error);
//       res.status(500).json({
//         error: 'Server error fetching appointment stats',
//         details: process.env.NODE_ENV === 'development' ? error.message : undefined
//       });
//     }
//   }
// };

const { 
  runQuery, 
  getQuery, 
  getOne, 
  beginTransaction, 
  commitTransaction, 
  rollbackTransaction 
} = require('../config/database');

// Constants
const APPOINTMENT_STATUS = {
  PENDING_PAYMENT: 'pending_payment',
  CONFIRMED: 'confirmed',
  SCHEDULED: 'scheduled',
  COMPLETED: 'completed',
  CANCELLED: 'cancelled',
  NO_SHOW: 'no_show',
  REFUNDED: 'refunded'
};

const APPOINTMENT_TYPES = [
  'consultation',
  'checkup',
  'follow_up',
  'emergency',
  'surgery',
  'lab_test',
  'nurse_consultation'
];

// Validation helpers
const validateAppointmentData = (data) => {
  const { patient_id, doctor_id, appointment_date, type } = data;
  const errors = [];

  if (!patient_id) errors.push('Patient ID is required');
  if (!doctor_id) errors.push('Doctor ID is required');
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
const checkDailyAppointmentLimit = async (doctor_id, appointment_date, maxDailyAppointments = 8) => {
  try {
    const result = await getOne(
      `SELECT COUNT(*) as count FROM appointments 
       WHERE doctor_id = ? 
       AND DATE(appointment_date) = DATE(?)
       AND status IN (?, ?, ?)`,
      [doctor_id, appointment_date, APPOINTMENT_STATUS.CONFIRMED, APPOINTMENT_STATUS.SCHEDULED, APPOINTMENT_STATUS.PENDING_PAYMENT]
    );

    return result.count >= maxDailyAppointments;
  } catch (error) {
    console.error('Error checking daily limit:', error);
    throw error;
  }
};

// Create patient history record
const createPatientHistory = async (patient_id, service_type, service_id, description, provider_name, provider_type, status) => {
  try {
    await runQuery(
      `INSERT INTO patient_history (
        patient_id, service_type, service_id, service_date, description,
        provider_name, provider_type, status
      ) VALUES (?, ?, ?, datetime('now'), ?, ?, ?, ?)`,
      [patient_id, service_type, service_id, description, provider_name, provider_type, status]
    );
  } catch (error) {
    console.error('Error creating patient history:', error);
  }
};

// Format appointment response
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
        ms.specialization,
        ms.staff_type,
        u.full_name as doctor_name,
        u.email as doctor_email,
        u.phone as doctor_phone,
        u2.full_name as created_by_name,
        b.payment_status,
        b.final_amount
       FROM appointments a 
       JOIN patients p ON a.patient_id = p.id 
       JOIN medical_staff ms ON a.doctor_id = ms.id
       JOIN users u ON ms.user_id = u.id
       LEFT JOIN users u2 ON a.created_by_id = u2.id
       LEFT JOIN billing b ON a.billing_id = b.id
       WHERE a.id = ?`,
      [appointmentId]
    );
    
    return appointment;
  } catch (error) {
    console.error('❌ Error in getFormattedAppointment:', error);
    return null;
  }
};

// Main controller methods
const appointmentController = {
  // GET APPOINTMENTS WITH FILTERS
  getAppointments: async (req, res) => {
    try {
      const {
        page = 1,
        limit = 10,
        status,
        date,
        doctor_id,
        patient_id,
        payment_status
      } = req.query;

      const offset = (page - 1) * limit;

      let query = `
        SELECT 
          a.*, 
          p.full_name as patient_name, 
          p.patient_id as patient_record_id,
          p.phone as patient_phone,
          ms.specialization,
          ms.staff_type,
          u.full_name as doctor_name,
          u.email as doctor_email,
          b.payment_status,
          b.final_amount
        FROM appointments a 
        JOIN patients p ON a.patient_id = p.id 
        JOIN medical_staff ms ON a.doctor_id = ms.id
        JOIN users u ON ms.user_id = u.id
        LEFT JOIN billing b ON a.billing_id = b.id
        WHERE 1=1
      `;

      let countQuery = `
        SELECT COUNT(*) as total 
        FROM appointments a
        JOIN patients p ON a.patient_id = p.id 
        JOIN medical_staff ms ON a.doctor_id = ms.id
        JOIN users u ON ms.user_id = u.id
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

      if (doctor_id) {
        query += ' AND a.doctor_id = ?';
        countQuery += ' AND a.doctor_id = ?';
        params.push(doctor_id);
        countParams.push(doctor_id);
      }

      if (patient_id) {
        query += ' AND a.patient_id = ?';
        countQuery += ' AND a.patient_id = ?';
        params.push(patient_id);
        countParams.push(patient_id);
      }

      if (payment_status) {
        query += ' AND b.payment_status = ?';
        countQuery += ' AND b.payment_status = ?';
        params.push(payment_status);
        countParams.push(payment_status);
      }

      query += ' ORDER BY a.appointment_date DESC, a.created_at DESC LIMIT ? OFFSET ?';
      params.push(parseInt(limit), offset);

      const [appointments, countResult] = await Promise.all([
        getQuery(query, params),
        getQuery(countQuery, countParams)
      ]);

      const total = countResult[0]?.total || 0;

      res.json({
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
        error: 'Server error fetching appointments',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  },

  // GET APPOINTMENT BY ID
  getAppointmentById: async (req, res) => {
    try {
      const { id } = req.params;

      const appointment = await getFormattedAppointment(id);

      if (!appointment) {
        return res.status(404).json({
          error: 'Appointment not found'
        });
      }

      res.json({
        appointment
      });

    } catch (error) {
      console.error('❌ Get appointment by ID error:', error);
      res.status(500).json({
        error: 'Server error fetching appointment',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  },

  // CREATE APPOINTMENT
  createAppointment: async (req, res) => {
    let transactionStarted = false;
    
    try {
      console.log('🎯 Starting appointment creation process...');
      console.log('👤 User:', req.user);
      console.log('📦 Request body:', req.body);

      const {
        patient_id,
        doctor_id,
        appointment_date,
        appointment_time,
        type,
        reason = '',
        is_emergency = false
      } = req.body;

      // Validate required fields
      const validationErrors = validateAppointmentData(req.body);
      if (validationErrors.length > 0) {
        return res.status(400).json({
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
          error: 'Patient not found'
        });
      }

      // Verify medical staff exists and is available
      const staffInfo = await getOne(
        `SELECT ms.id, ms.staff_type, ms.max_daily_appointments, ms.is_available, ms.consultation_fee,
                u.full_name, u.email, u.phone
         FROM medical_staff ms 
         JOIN users u ON ms.user_id = u.id 
         WHERE ms.id = ? AND ms.is_available = 1`,
        [doctor_id]
      );
      
      if (!staffInfo) {
        await rollbackTransaction();
        return res.status(404).json({
          error: 'Medical professional not found or not available'
        });
      }

      // For emergency appointments, bypass daily limit check
      if (!is_emergency) {
        // Check daily appointment limit
        const atLimit = await checkDailyAppointmentLimit(
          doctor_id, 
          appointment_date, 
          staffInfo.max_daily_appointments
        );

        if (atLimit) {
          await rollbackTransaction();
          return res.status(400).json({
            error: `Medical professional has reached the maximum of ${staffInfo.max_daily_appointments} appointments for this day`
          });
        }
      }

      // Create billing record for the appointment
      let billingId = null;
      if (staffInfo.consultation_fee > 0) {
        const billingResult = await runQuery(
          `INSERT INTO billing (
            patient_id, bill_number, bill_date, due_date, total_amount,
            final_amount, payment_status, created_by_id
          ) VALUES (?, ?, datetime('now'), datetime('now', '+7 days'), ?, ?, ?, ?)`,
          [
            patient_id,
            `BILL-${Date.now()}`,
            staffInfo.consultation_fee,
            staffInfo.consultation_fee,
            'pending',
            req.user.id
          ]
        );

        billingId = billingResult.lastID;

        // Add billing item
        await runQuery(
          `INSERT INTO billing_items (
            billing_id, service_type, service_name, description,
            quantity, unit_price, total_price
          ) VALUES (?, ?, ?, ?, ?, ?, ?)`,
          [
            billingId,
            'consultation',
            `${type} Consultation - ${staffInfo.full_name}`,
            reason,
            1,
            staffInfo.consultation_fee,
            staffInfo.consultation_fee
          ]
        );
      }

      // Determine initial status based on consultation fee
      const initialStatus = staffInfo.consultation_fee > 0 ? 
        APPOINTMENT_STATUS.PENDING_PAYMENT : APPOINTMENT_STATUS.CONFIRMED;

      // Create appointment
      const result = await runQuery(
        `INSERT INTO appointments (
          patient_id, doctor_id, appointment_date, appointment_time, type, reason, 
          is_emergency, status, created_by_id, billing_id, created_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, datetime('now'))`,
        [
          patient_id, 
          doctor_id, 
          appointment_date, 
          appointment_time,
          type,
          reason, 
          is_emergency ? 1 : 0,
          initialStatus,
          req.user.id,
          billingId
        ]
      );

      console.log('✅ Appointment inserted - ID:', result.lastID);

      // Create patient history record
      await createPatientHistory(
        patient_id,
        'appointment',
        result.lastID,
        `${type} appointment with ${staffInfo.full_name}`,
        staffInfo.full_name,
        staffInfo.staff_type,
        initialStatus
      );

      // Get complete appointment details
      const appointment = await getFormattedAppointment(result.lastID);

      // Commit transaction
      await commitTransaction();
      transactionStarted = false;

      console.log('🎉 Appointment created successfully:', appointment.id);

      res.status(201).json({
        message: 'Appointment scheduled successfully',
        appointment,
        requires_payment: staffInfo.consultation_fee > 0,
        consultation_fee: staffInfo.consultation_fee
      });

    } catch (error) {
      console.error('💥 CRITICAL ERROR in createAppointment:', error);
      
      // Rollback transaction if it was started
      if (transactionStarted) {
        try {
          await rollbackTransaction();
          console.log('✅ Transaction rolled back');
        } catch (rollbackError) {
          console.error('❌ Error rolling back transaction:', rollbackError);
        }
      }

      res.status(500).json({
        error: 'Server error creating appointment',
        details: process.env.NODE_ENV === 'development' ? error.message : 'Internal server error'
      });
    }
  },

  // UPDATE APPOINTMENT STATUS WITH PERMISSION CHECK
  updateAppointmentStatus: async (req, res) => {
    let transactionStarted = false;
    
    try {
      const { id } = req.params;
      const { status, refund_reason } = req.body;
      const user = req.user;

      console.log('🔄 Updating appointment status:', id, 'to:', status, 'by user:', user.role);

      if (!Object.values(APPOINTMENT_STATUS).includes(status)) {
        return res.status(400).json({
          error: `Invalid status. Must be one of: ${Object.values(APPOINTMENT_STATUS).join(', ')}`
        });
      }

      // Check if appointment exists and get current status
      const appointment = await getOne(
        `SELECT a.*, b.payment_status, b.id as billing_id 
         FROM appointments a 
         LEFT JOIN billing b ON a.billing_id = b.id 
         WHERE a.id = ?`,
        [id]
      );

      if (!appointment) {
        return res.status(404).json({ error: 'Appointment not found' });
      }

      // Permission checks based on status change
      if (status === APPOINTMENT_STATUS.REFUNDED) {
        // Only accountant can process refunds
        if (user.role !== 'accountant' && user.role !== 'admin') {
          return res.status(403).json({
            error: 'Only accountants can process refunds'
          });
        }
        if (!refund_reason) {
          return res.status(400).json({
            error: 'Refund reason is required'
          });
        }
      }

      if (status === APPOINTMENT_STATUS.CANCELLED) {
        // Check if appointment is confirmed (paid) - only accountant can cancel paid appointments
        if (appointment.status === APPOINTMENT_STATUS.CONFIRMED && 
            user.role !== 'accountant' && user.role !== 'admin') {
          return res.status(403).json({
            error: 'Only accountants can cancel confirmed (paid) appointments'
          });
        }
      }

      await beginTransaction();
      transactionStarted = true;

      // Update appointment status
      const result = await runQuery(
        'UPDATE appointments SET status = ?, updated_at = datetime("now") WHERE id = ?',
        [status, id]
      );

      if (result.changes === 0) {
        await rollbackTransaction();
        return res.status(404).json({ error: 'Appointment not found' });
      }

      // Handle refund if applicable
      if (status === APPOINTMENT_STATUS.REFUNDED && appointment.billing_id) {
        await runQuery(
          'UPDATE billing SET payment_status = ?, notes = ? WHERE id = ?',
          ['refunded', refund_reason, appointment.billing_id]
        );
      }

      // Update patient history
      await createPatientHistory(
        appointment.patient_id,
        'appointment',
        id,
        `Appointment status updated to ${status}`,
        null,
        null,
        status
      );

      await commitTransaction();
      transactionStarted = false;

      const updatedAppointment = await getFormattedAppointment(id);

      console.log('✅ Appointment status updated successfully:', id);

      res.json({
        message: 'Appointment status updated successfully',
        appointment: updatedAppointment
      });

    } catch (error) {
      console.error('❌ Update appointment status error:', error);
      
      if (transactionStarted) {
        await rollbackTransaction();
      }
      
      res.status(500).json({
        error: 'Server error updating appointment status',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  },

  // GET APPOINTMENT STATS FOR ACCOUNTANT
  getAppointmentStats: async (req, res) => {
    try {
      const today = new Date().toISOString().split('T')[0];

      const [
        pendingPaymentResult,
        confirmedResult,
        scheduledResult,
        completedResult,
        todayResult,
        cancelledResult,
        revenueResult
      ] = await Promise.all([
        getQuery('SELECT COUNT(*) as count FROM appointments WHERE status = ?', [APPOINTMENT_STATUS.PENDING_PAYMENT]),
        getQuery('SELECT COUNT(*) as count FROM appointments WHERE status = ?', [APPOINTMENT_STATUS.CONFIRMED]),
        getQuery('SELECT COUNT(*) as count FROM appointments WHERE status = ?', [APPOINTMENT_STATUS.SCHEDULED]),
        getQuery('SELECT COUNT(*) as count FROM appointments WHERE status = ?', [APPOINTMENT_STATUS.COMPLETED]),
        getQuery('SELECT COUNT(*) as count FROM appointments WHERE DATE(appointment_date) = ? AND status IN (?, ?, ?)', 
          [today, APPOINTMENT_STATUS.CONFIRMED, APPOINTMENT_STATUS.SCHEDULED, APPOINTMENT_STATUS.PENDING_PAYMENT]),
        getQuery('SELECT COUNT(*) as count FROM appointments WHERE status = ?', [APPOINTMENT_STATUS.CANCELLED]),
        getQuery(`SELECT COALESCE(SUM(b.final_amount), 0) as revenue 
                  FROM appointments a 
                  JOIN billing b ON a.billing_id = b.id 
                  WHERE a.status = ? AND b.payment_status = 'paid'`, 
          [APPOINTMENT_STATUS.CONFIRMED])
      ]);

      const stats = {
        pending_payment: pendingPaymentResult[0].count,
        confirmed: confirmedResult[0].count,
        scheduled: scheduledResult[0].count,
        completed: completedResult[0].count,
        today: todayResult[0].count,
        cancelled: cancelledResult[0].count,
        revenue: revenueResult[0].revenue,
        total: pendingPaymentResult[0].count + confirmedResult[0].count + 
               scheduledResult[0].count + completedResult[0].count + cancelledResult[0].count
      };

      res.json(stats);

    } catch (error) {
      console.error('❌ Get appointment stats error:', error);
      res.status(500).json({
        error: 'Server error fetching appointment stats',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  },

  // GET PATIENT HISTORY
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
        error: 'Server error fetching patient history',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  }
};

// Add this debug line to check if controller loads properly
console.log('✅ Appointment controller loaded with methods:', Object.keys(appointmentController));

module.exports = appointmentController;