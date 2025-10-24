// controllers/medicalStaffController.js - NEW UNIFIED CONTROLLER
const { runQuery, getQuery, getOne } = require('../config/database');

const medicalStaffController = {
  // Get all medical staff with filtering
  getAllMedicalStaff: async (req, res) => {
    try {
      const { staff_type, department, is_available, specialization } = req.query;
      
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
        LEFT JOIN departments dep ON u.department_id = dep.id
        WHERE u.is_active = 1
      `;
      
      const params = [];
      
      if (staff_type) {
        query += ' AND ms.staff_type = ?';
        params.push(staff_type);
      }
      
      if (department) {
        query += ' AND ms.department = ?';
        params.push(department);
      }
      
      if (is_available !== undefined) {
        query += ' AND ms.is_available = ?';
        params.push(is_available === 'true' ? 1 : 0);
      }
      
      if (specialization) {
        query += ' AND ms.specialization LIKE ?';
        params.push(`%${specialization}%`);
      }
      
      query += ' ORDER BY u.full_name';
      
      const medicalStaff = await getQuery(query, params);
      
      res.json({
        medical_staff: medicalStaff
      });
    } catch (error) {
      console.error('Get medical staff error:', error);
      res.status(500).json({ 
        error: 'Server error fetching medical staff',
        details: error.message 
      });
    }
  },

  // Get available medical staff for appointments
  getAvailableMedicalStaff: async (req, res) => {
    try {
      const { staff_type, date, time } = req.query;
      
      if (!staff_type) {
        return res.status(400).json({ error: 'Staff type is required' });
      }
      
      let query = `
        SELECT 
          ms.*,
          u.full_name,
          u.email,
          u.phone,
          dep.name as department_name
        FROM medical_staff ms
        JOIN users u ON ms.user_id = u.id
        LEFT JOIN departments dep ON u.department_id = dep.id
        WHERE ms.staff_type = ? 
        AND ms.is_available = 1
        AND u.is_active = 1
      `;
      
      const params = [staff_type];
      
      // If date is provided, check availability
      if (date) {
        query += ` AND ms.id NOT IN (
          SELECT medical_staff_id FROM appointments 
          WHERE DATE(appointment_date) = DATE(?) 
          AND status IN ('pending_payment', 'confirmed', 'completed')
          GROUP BY medical_staff_id
          HAVING COUNT(*) >= ms.max_daily_appointments
        )`;
        params.push(date);
      }
      
      query += ' ORDER BY u.full_name';
      
      const availableStaff = await getQuery(query, params);
      
      res.json({
        available_staff: availableStaff
      });
    } catch (error) {
      console.error('Get available medical staff error:', error);
      res.status(500).json({ 
        error: 'Server error fetching available medical staff',
        details: error.message 
      });
    }
  },

  // Get medical staff by ID
  getMedicalStaffById: async (req, res) => {
    try {
      const { id } = req.params;
      
      const medicalStaff = await getOne(`
        SELECT 
          ms.*,
          u.full_name,
          u.email,
          u.phone,
          u.role,
          dep.name as department_name
        FROM medical_staff ms
        JOIN users u ON ms.user_id = u.id
        LEFT JOIN departments dep ON u.department_id = dep.id
        WHERE ms.id = ? AND u.is_active = 1
      `, [id]);
      
      if (!medicalStaff) {
        return res.status(404).json({ error: 'Medical staff not found' });
      }
      
      res.json({
        medical_staff: medicalStaff
      });
    } catch (error) {
      console.error('Get medical staff by ID error:', error);
      res.status(500).json({ 
        error: 'Server error fetching medical staff',
        details: error.message 
      });
    }
  },

  // Create new medical staff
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
      
      // Validate required fields based on staff type
      const errors = [];
      
      if (!user_id) errors.push('User ID is required');
      if (!staff_type) errors.push('Staff type is required');
      
      if (staff_type === 'doctor' && !license_number) {
        errors.push('License number is required for doctors');
      }
      
      if (staff_type === 'nurse' && !license_number) {
        errors.push('License number is required for nurses');
      }
      
      if ((staff_type === 'technician' || staff_type === 'medical_assistant') && !employee_id) {
        errors.push('Employee ID is required for technicians and medical assistants');
      }
      
      if (errors.length > 0) {
        return res.status(400).json({ error: 'Validation failed', details: errors });
      }
      
      // Check if user exists and is active
      const user = await getOne('SELECT id FROM users WHERE id = ? AND is_active = 1', [user_id]);
      if (!user) {
        return res.status(404).json({ error: 'User not found or inactive' });
      }
      
      // Check for duplicate license/employee numbers
      if (license_number) {
        const existing = await getOne('SELECT id FROM medical_staff WHERE license_number = ?', [license_number]);
        if (existing) {
          return res.status(400).json({ error: 'License number already exists' });
        }
      }
      
      if (employee_id) {
        const existing = await getOne('SELECT id FROM medical_staff WHERE employee_id = ?', [employee_id]);
        if (existing) {
          return res.status(400).json({ error: 'Employee ID already exists' });
        }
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
          department, qualifications, years_of_experience || 0, consultation_fee || 0,
          is_available !== undefined ? (is_available ? 1 : 0) : 1,
          available_days ? JSON.stringify(available_days) : '["monday","tuesday","wednesday","thursday","friday"]',
          available_time_start || '09:00',
          available_time_end || '17:00',
          max_daily_appointments || 8,
          shift || 'morning'
        ]
      );
      
      const newStaff = await getOne(`
        SELECT 
          ms.*,
          u.full_name,
          u.email,
          u.phone,
          u.role,
          dep.name as department_name
        FROM medical_staff ms
        JOIN users u ON ms.user_id = u.id
        LEFT JOIN departments dep ON u.department_id = dep.id
        WHERE ms.id = ?
      `, [result.lastID]);
      
      res.status(201).json({
        message: 'Medical staff created successfully',
        medical_staff: newStaff
      });
      
    } catch (error) {
      console.error('Create medical staff error:', error);
      res.status(500).json({ 
        error: 'Server error creating medical staff',
        details: error.message 
      });
    }
  },

  // Update medical staff
  updateMedicalStaff: async (req, res) => {
    try {
      const { id } = req.params;
      const updateData = req.body;
      
      // Check if medical staff exists
      const existingStaff = await getOne('SELECT id FROM medical_staff WHERE id = ?', [id]);
      if (!existingStaff) {
        return res.status(404).json({ error: 'Medical staff not found' });
      }
      
      // Build dynamic update query
      const updateFields = [];
      const updateParams = [];
      
      const allowedFields = [
        'specialization', 'department', 'qualifications', 'years_of_experience',
        'consultation_fee', 'is_available', 'available_days', 'available_time_start',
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
      
      const updatedStaff = await getOne(`
        SELECT 
          ms.*,
          u.full_name,
          u.email,
          u.phone,
          u.role,
          dep.name as department_name
        FROM medical_staff ms
        JOIN users u ON ms.user_id = u.id
        LEFT JOIN departments dep ON u.department_id = dep.id
        WHERE ms.id = ?
      `, [id]);
      
      res.json({
        message: 'Medical staff updated successfully',
        medical_staff: updatedStaff
      });
      
    } catch (error) {
      console.error('Update medical staff error:', error);
      res.status(500).json({ 
        error: 'Server error updating medical staff',
        details: error.message 
      });
    }
  },

  // Get staff types
  getStaffTypes: async (req, res) => {
    try {
      const staffTypes = await getQuery(`
        SELECT DISTINCT staff_type, COUNT(*) as count 
        FROM medical_staff 
        GROUP BY staff_type 
        ORDER BY staff_type
      `);
      
      res.json({
        staff_types: staffTypes
      });
    } catch (error) {
      console.error('Get staff types error:', error);
      res.status(500).json({ 
        error: 'Server error fetching staff types',
        details: error.message 
      });
    }
  },

  // Get staff statistics
  getStaffStats: async (req, res) => {
    try {
      const [typeStats, availabilityStats, departmentStats] = await Promise.all([
        getQuery('SELECT staff_type, COUNT(*) as count FROM medical_staff GROUP BY staff_type'),
        getQuery('SELECT is_available, COUNT(*) as count FROM medical_staff GROUP BY is_available'),
        getQuery('SELECT department, COUNT(*) as count FROM medical_staff WHERE department IS NOT NULL GROUP BY department')
      ]);
      
      res.json({
        by_type: typeStats,
        by_availability: availabilityStats,
        by_department: departmentStats
      });
    } catch (error) {
      console.error('Get staff stats error:', error);
      res.status(500).json({ 
        error: 'Server error fetching staff statistics',
        details: error.message 
      });
    }
  }
};

module.exports = medicalStaffController;