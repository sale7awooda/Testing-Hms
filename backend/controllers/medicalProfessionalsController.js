const { runQuery, getQuery, getOne } = require('../config/database');

const medicalProfessionalsController = {
  // Get all medical staff by type
  getMedicalStaff: async (req, res) => {
    try {
      const { type, department, is_available, date } = req.query;
      
      let query = `
        SELECT 
          ms.*,
          u.full_name,
          u.email,
          u.phone,
          u.role,
          dep.name as department_name
        FROM medical_staff ms
        JOIN users u ON ms.user_id = u.id
        LEFT JOIN departments dep ON ms.department = dep.name
        WHERE u.is_active = 1
      `;

      const params = [];

      if (type) {
        query += ' AND ms.staff_type = ?';
        params.push(type);
      }

      if (department) {
        query += ' AND ms.department = ?';
        params.push(department);
      }

      if (is_available !== undefined) {
        query += ' AND ms.is_available = ?';
        params.push(is_available === 'true' ? 1 : 0);
      }

      // If date is provided, check availability for that date
      if (date) {
        query += ` AND ms.id NOT IN (
          SELECT doctor_id FROM appointments 
          WHERE DATE(appointment_date) = DATE(?) 
          AND status IN ('confirmed', 'scheduled', 'pending_payment')
          GROUP BY doctor_id
          HAVING COUNT(*) >= ms.max_daily_appointments
        )`;
        params.push(date);
      }

      query += ' ORDER BY u.full_name';

      const staff = await getQuery(query, params);

      res.json({
        medical_staff: staff
      });

    } catch (error) {
      console.error('❌ Get medical staff error:', error);
      res.status(500).json({
        error: 'Server error fetching medical staff',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  },

  // Get available doctors for appointments
  getAvailableDoctors: async (req, res) => {
    try {
      const { date, specialization } = req.query;

      let query = `
        SELECT 
          ms.*,
          u.full_name,
          u.email,
          u.phone,
          ms.available_days,
          ms.max_daily_appointments,
          (SELECT COUNT(*) FROM appointments a 
           WHERE a.doctor_id = ms.id 
           AND DATE(a.appointment_date) = DATE(?)
           AND a.status IN ('confirmed', 'scheduled', 'pending_payment')
          ) as current_appointments
        FROM medical_staff ms
        JOIN users u ON ms.user_id = u.id
        WHERE ms.staff_type = 'doctor' 
        AND ms.is_available = 1
        AND u.is_active = 1
      `;

      const params = [date || new Date().toISOString().split('T')[0]];

      if (specialization) {
        query += ' AND ms.specialization = ?';
        params.push(specialization);
      }

      query += ' ORDER BY u.full_name';

      const doctors = await getQuery(query, params);

      // Calculate available slots
      const doctorsWithAvailability = doctors.map(doctor => {
        const availableSlots = doctor.max_daily_appointments - (doctor.current_appointments || 0);
        const availabilityScore = Math.round((availableSlots / doctor.max_daily_appointments) * 100);
        
        return {
          ...doctor,
          available_slots: availableSlots,
          availability_score: availabilityScore,
          has_available_slots: availableSlots > 0
        };
      });

      res.json({
        doctors: doctorsWithAvailability
      });

    } catch (error) {
      console.error('❌ Get available doctors error:', error);
      res.status(500).json({
        error: 'Server error fetching available doctors',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  },

  // Get available nurses
  getAvailableNurses: async (req, res) => {
    try {
      const { date, department, shift } = req.query;

      let query = `
        SELECT 
          ms.*,
          u.full_name,
          u.email,
          u.phone,
          ms.shift,
          (SELECT COUNT(*) FROM appointments a 
           WHERE a.doctor_id = ms.id 
           AND DATE(a.appointment_date) = DATE(?)
           AND a.status IN ('confirmed', 'scheduled', 'pending_payment')
          ) as current_assignments
        FROM medical_staff ms
        JOIN users u ON ms.user_id = u.id
        WHERE ms.staff_type = 'nurse' 
        AND ms.is_available = 1
        AND u.is_active = 1
      `;

      const params = [date || new Date().toISOString().split('T')[0]];

      if (department) {
        query += ' AND ms.department = ?';
        params.push(department);
      }

      if (shift) {
        query += ' AND ms.shift = ?';
        params.push(shift);
      }

      query += ' ORDER BY u.full_name';

      const nurses = await getQuery(query, params);

      res.json({
        nurses
      });

    } catch (error) {
      console.error('❌ Get available nurses error:', error);
      res.status(500).json({
        error: 'Server error fetching available nurses',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  },

  // Create medical staff
  createMedicalStaff: async (req, res) => {
    try {
      const {
        user_id,
        staff_type,
        license_number,
        employee_id,
        specialization,
        department,
        qualifications,
        years_of_experience,
        consultation_fee,
        is_available,
        available_days,
        available_time_start,
        available_time_end,
        max_daily_appointments,
        shift
      } = req.body;

      // Validate required fields
      if (!user_id || !staff_type) {
        return res.status(400).json({
          error: 'User ID and staff type are required'
        });
      }

      // Check if user exists
      const user = await getOne('SELECT id FROM users WHERE id = ? AND is_active = 1', [user_id]);
      if (!user) {
        return res.status(404).json({
          error: 'User not found or inactive'
        });
      }

      const result = await runQuery(
        `INSERT INTO medical_staff (
          user_id, staff_type, license_number, employee_id, specialization,
          department, qualifications, years_of_experience, consultation_fee,
          is_available, available_days, available_time_start, available_time_end,
          max_daily_appointments, shift
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          user_id, staff_type, license_number, employee_id, specialization,
          department, qualifications, years_of_experience, consultation_fee,
          is_available ? 1 : 0, 
          available_days ? JSON.stringify(available_days) : '["monday","tuesday","wednesday","thursday","friday"]',
          available_time_start || '09:00',
          available_time_end || '17:00',
          max_daily_appointments || 8,
          shift || 'morning'
        ]
      );

      const staff = await getOne(
        `SELECT ms.*, u.full_name, u.email, u.phone 
         FROM medical_staff ms 
         JOIN users u ON ms.user_id = u.id 
         WHERE ms.id = ?`,
        [result.lastID]
      );

      res.status(201).json({
        message: 'Medical staff created successfully',
        staff
      });

    } catch (error) {
      console.error('❌ Create medical staff error:', error);
      res.status(500).json({
        error: 'Server error creating medical staff',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  },

  // Update medical staff
  updateMedicalStaff: async (req, res) => {
    try {
      const { id } = req.params;
      const updateData = req.body;

      // Check if staff exists
      const existingStaff = await getOne('SELECT id FROM medical_staff WHERE id = ?', [id]);
      if (!existingStaff) {
        return res.status(404).json({ error: 'Medical staff not found' });
      }

      // Build dynamic update query
      const updateFields = [];
      const updateParams = [];

      const allowedFields = [
        'license_number', 'employee_id', 'specialization', 'department',
        'qualifications', 'years_of_experience', 'consultation_fee',
        'is_available', 'available_days', 'available_time_start',
        'available_time_end', 'max_daily_appointments', 'shift'
      ];

      allowedFields.forEach(field => {
        if (updateData[field] !== undefined) {
          updateFields.push(`${field} = ?`);
          if (field === 'available_days' && Array.isArray(updateData[field])) {
            updateParams.push(JSON.stringify(updateData[field]));
          } else if (field === 'is_available') {
            updateParams.push(updateData[field] ? 1 : 0);
          } else {
            updateParams.push(updateData[field]);
          }
        }
      });

      if (updateFields.length === 0) {
        return res.status(400).json({ error: 'No valid fields to update' });
      }

      updateFields.push('updated_at = datetime("now")');
      updateParams.push(id);

      const updateQuery = `UPDATE medical_staff SET ${updateFields.join(', ')} WHERE id = ?`;

      const result = await runQuery(updateQuery, updateParams);

      if (result.changes === 0) {
        return res.status(404).json({ error: 'Medical staff not found or no changes made' });
      }

      const staff = await getOne(
        `SELECT ms.*, u.full_name, u.email, u.phone 
         FROM medical_staff ms 
         JOIN users u ON ms.user_id = u.id 
         WHERE ms.id = ?`,
        [id]
      );

      res.json({
        message: 'Medical staff updated successfully',
        staff
      });

    } catch (error) {
      console.error('❌ Update medical staff error:', error);
      res.status(500).json({
        error: 'Server error updating medical staff',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  }
};

module.exports = medicalProfessionalsController;