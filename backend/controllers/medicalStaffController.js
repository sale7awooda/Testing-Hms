const { runQuery, getQuery, getOne } = require('../config/database');

const medicalStaffController = {
  // Get all medical staff with filters
  getMedicalStaff: async (req, res) => {
    try {
      const { staff_type, department, is_available, specialization } = req.query;
      
      let query = `
        SELECT 
          ms.*
        FROM medical_staff ms
        WHERE 1=1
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
        query += ' AND ms.specialization = ?';
        params.push(specialization);
      }

      query += ' ORDER BY ms.full_name';

      const staff = await getQuery(query, params);

      res.json({
        success: true,
        medical_staff: staff
      });

    } catch (error) {
      console.error('❌ Get medical staff error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error fetching medical staff',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  },

  // Get medical staff by ID
  getMedicalStaffById: async (req, res) => {
    try {
      const { id } = req.params;

      const staff = await getOne('SELECT * FROM medical_staff WHERE id = ?', [id]);

      if (!staff) {
        return res.status(404).json({
          success: false,
          error: 'Medical staff not found'
        });
      }

      res.json({
        success: true,
        staff
      });

    } catch (error) {
      console.error('❌ Get medical staff by ID error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error fetching medical staff',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  },

  // Create medical staff
  createMedicalStaff: async (req, res) => {
    try {
      const {
        full_name,
        staff_type,
        license_number,
        employee_id,
        specialization,
        department,
        qualifications,
        years_of_experience,
        consultation_fee,
        is_available = true,
        available_days,
        available_time_start,
        available_time_end,
        max_daily_appointments,
        shift,
        phone,
        email,
        address
      } = req.body;

      // Validate required fields
      if (!full_name || !staff_type || !employee_id) {
        return res.status(400).json({
          success: false,
          error: 'Full name, staff type, and employee ID are required'
        });
      }

      // Check if employee ID already exists
      const existingStaff = await getOne('SELECT id FROM medical_staff WHERE employee_id = ?', [employee_id]);
      if (existingStaff) {
        return res.status(400).json({
          success: false,
          error: 'Employee ID already exists'
        });
      }

      const result = await runQuery(
        `INSERT INTO medical_staff (
          full_name, staff_type, license_number, employee_id, specialization,
          department, qualifications, years_of_experience, consultation_fee,
          is_available, available_days, available_time_start, available_time_end,
          max_daily_appointments, shift, phone, email, address
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          full_name, 
          staff_type, 
          license_number, 
          employee_id, 
          specialization,
          department, 
          qualifications, 
          years_of_experience || 0, 
          consultation_fee || 0,
          is_available ? 1 : 0, 
          available_days ? JSON.stringify(available_days) : '["monday","tuesday","wednesday","thursday","friday"]',
          available_time_start || '09:00',
          available_time_end || '17:00',
          max_daily_appointments || 8,
          shift || 'morning',
          phone,
          email,
          address
        ]
      );

      const newStaff = await getOne('SELECT * FROM medical_staff WHERE id = ?', [result.lastID]);

      res.status(201).json({
        success: true,
        message: 'Medical staff created successfully',
        staff: newStaff
      });

    } catch (error) {
      console.error('❌ Create medical staff error:', error);
      res.status(500).json({
        success: false,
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
        return res.status(404).json({ 
          success: false,
          error: 'Medical staff not found' 
        });
      }

      // Build dynamic update query
      const updateFields = [];
      const updateParams = [];

      const allowedFields = [
        'full_name', 'staff_type', 'license_number', 'employee_id', 'specialization',
        'department', 'qualifications', 'years_of_experience', 'consultation_fee',
        'is_available', 'available_days', 'available_time_start', 'available_time_end',
        'max_daily_appointments', 'shift', 'phone', 'email', 'address'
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
        return res.status(400).json({ 
          success: false,
          error: 'No valid fields to update' 
        });
      }

      updateFields.push('updated_at = datetime("now")');
      updateParams.push(id);

      const updateQuery = `UPDATE medical_staff SET ${updateFields.join(', ')} WHERE id = ?`;

      const result = await runQuery(updateQuery, updateParams);

      if (result.changes === 0) {
        return res.status(404).json({ 
          success: false,
          error: 'Medical staff not found or no changes made' 
        });
      }

      const updatedStaff = await getOne('SELECT * FROM medical_staff WHERE id = ?', [id]);

      res.json({
        success: true,
        message: 'Medical staff updated successfully',
        staff: updatedStaff
      });

    } catch (error) {
      console.error('❌ Update medical staff error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error updating medical staff',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  },

  // Delete medical staff
  deleteMedicalStaff: async (req, res) => {
    try {
      const { id } = req.params;

      // Check if staff exists
      const existingStaff = await getOne('SELECT id FROM medical_staff WHERE id = ?', [id]);
      if (!existingStaff) {
        return res.status(404).json({ 
          success: false,
          error: 'Medical staff not found' 
        });
      }

      // Check if staff has appointments
      const existingAppointments = await getOne(
        'SELECT id FROM appointments WHERE medical_staff_id = ? AND status IN ("pending", "scheduled")',
        [id]
      );

      if (existingAppointments) {
        return res.status(400).json({
          success: false,
          error: 'Cannot delete medical staff with pending or scheduled appointments'
        });
      }

      const result = await runQuery('DELETE FROM medical_staff WHERE id = ?', [id]);

      if (result.changes === 0) {
        return res.status(404).json({ 
          success: false,
          error: 'Medical staff not found' 
        });
      }

      res.json({
        success: true,
        message: 'Medical staff deleted successfully'
      });

    } catch (error) {
      console.error('❌ Delete medical staff error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error deleting medical staff',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  },
  // Add this method to medicalStaffController
getNursesWithServices: async (req, res) => {
  try {
    const { is_available } = req.query;
    
    let query = `
      SELECT 
        ms.*,
        (SELECT GROUP_CONCAT(service_name) 
         FROM nurse_services ns 
         WHERE ns.is_active = 1) as available_services
      FROM medical_staff ms
      WHERE ms.staff_type = 'nurse'
    `;

    const params = [];

    if (is_available !== undefined) {
      query += ' AND ms.is_available = ?';
      params.push(is_available === 'true' ? 1 : 0);
    }

    query += ' ORDER BY ms.full_name';

    const nurses = await getQuery(query, params);

    // Parse available services
    const nursesWithServices = nurses.map(nurse => ({
      ...nurse,
      available_services: nurse.available_services ? nurse.available_services.split(',') : []
    }));

    res.json({
      success: true,
      nurses: nursesWithServices
    });

  } catch (error) {
    console.error('❌ Get nurses with services error:', error);
    res.status(500).json({
      success: false,
      error: 'Server error fetching nurses with services'
    });
  }
},

  // Get available medical staff for appointments
  getAvailableMedicalStaff: async (req, res) => {
    try {
      const { date, staff_type, department } = req.query;

      let query = `
        SELECT 
          ms.*,
          (SELECT COUNT(*) FROM appointments a 
           WHERE a.medical_staff_id = ms.id 
           AND DATE(a.appointment_date) = DATE(?)
           AND a.status = 'scheduled'
          ) as current_appointments
        FROM medical_staff ms
        WHERE ms.is_available = 1
      `;

      const params = [date || new Date().toISOString().split('T')[0]];

      if (staff_type) {
        query += ' AND ms.staff_type = ?';
        params.push(staff_type);
      }

      if (department) {
        query += ' AND ms.department = ?';
        params.push(department);
      }

      query += ' ORDER BY ms.full_name';

      const staff = await getQuery(query, params);

      // Calculate available slots
      const staffWithAvailability = staff.map(staffMember => {
        const availableSlots = staffMember.max_daily_appointments - (staffMember.current_appointments || 0);
        const availabilityScore = Math.round((availableSlots / staffMember.max_daily_appointments) * 100);
        
        return {
          ...staffMember,
          available_slots: availableSlots,
          availability_score: availabilityScore,
          has_available_slots: availableSlots > 0
        };
      });

      res.json({
        success: true,
        medical_staff: staffWithAvailability
      });

    } catch (error) {
      console.error('❌ Get available medical staff error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error fetching available medical staff',
        details: process.env.NODE_ENV === 'development' ? error.message : undefined
      });
    }
  }
};

module.exports = medicalStaffController;