const { runQuery, getQuery, getOne, getDb } = require('../config/database');

const admissionController = {
  createAdmission: async (req, res) => {
    try {
      const { patient_id, room_id, admission_date, expected_discharge, diagnosis, attending_doctor } = req.body;
      
      // Validate required fields
      if (!patient_id || !room_id || !admission_date || !diagnosis) {
        return res.status(400).json({ error: 'Patient ID, room ID, admission date, and diagnosis are required' });
      }

      // Check if patient exists
      const patient = await getOne('SELECT * FROM patients WHERE id = ?', [patient_id]);
      if (!patient) {
        return res.status(404).json({ error: 'Patient not found' });
      }

      // Check if room is available
      const room = await getOne('SELECT * FROM rooms WHERE id = ? AND status = "available"', [room_id]);
      if (!room) {
        return res.status(400).json({ error: 'Room not available' });
      }

      const result = await runQuery(
        `INSERT INTO admissions (patient_id, room_id, admission_date, expected_discharge, diagnosis, attending_doctor, status) 
         VALUES (?, ?, ?, ?, ?, ?, "admitted")`,
        [patient_id, room_id, admission_date, expected_discharge, diagnosis, attending_doctor]
      );

      // Update room status
      await runQuery('UPDATE rooms SET status = "occupied" WHERE id = ?', [room_id]);

      // Fetch created admission with patient details
      const admission = await getOne(
        `SELECT a.*, p.full_name, p.patient_id as patient_number, r.room_number 
         FROM admissions a 
         JOIN patients p ON a.patient_id = p.id 
         JOIN rooms r ON a.room_id = r.id 
         WHERE a.id = ?`,
        [result.lastID]
      );

      res.status(201).json({
        message: 'Patient admitted successfully',
        admission
      });

    } catch (error) {
      console.error('Create admission error:', error);
      res.status(500).json({ 
        error: 'Server error creating admission',
        details: error.message 
      });
    }
  },

  getAdmissions: async (req, res) => {
    try {
      const { page = 1, limit = 10, status, search = '' } = req.query;
      const offset = (page - 1) * limit;

      let query = `
        SELECT a.*, p.full_name, p.patient_id as patient_number, r.room_number, 
               d.name as doctor_name
        FROM admissions a 
        JOIN patients p ON a.patient_id = p.id 
        JOIN rooms r ON a.room_id = r.id 
        LEFT JOIN doctors d ON a.attending_doctor = d.id 
        WHERE 1=1
      `;
      let countQuery = `
        SELECT COUNT(*) as total 
        FROM admissions a 
        JOIN patients p ON a.patient_id = p.id 
        WHERE 1=1
      `;
      const params = [];

      if (status) {
        query += ' AND a.status = ?';
        countQuery += ' AND a.status = ?';
        params.push(status);
      }

      if (search) {
        const searchParam = `%${search}%`;
        query += ' AND (p.full_name LIKE ? OR p.patient_id LIKE ? OR r.room_number LIKE ?)';
        countQuery += ' AND (p.full_name LIKE ? OR p.patient_id LIKE ?)';
        params.push(searchParam, searchParam, searchParam);
      }

      query += ' ORDER BY a.admission_date DESC LIMIT ? OFFSET ?';
      params.push(parseInt(limit), offset);

      const [admissions, countResult] = await Promise.all([
        getQuery(query, params),
        getQuery(countQuery, params.slice(0, params.length - 2))
      ]);

      res.json({
        admissions,
        pagination: {
          page: parseInt(page),
          limit: parseInt(limit),
          total: countResult[0].total,
          pages: Math.ceil(countResult[0].total / limit)
        }
      });

    } catch (error) {
      console.error('Get admissions error:', error);
      res.status(500).json({ 
        error: 'Server error fetching admissions',
        details: error.message 
      });
    }
  },

  dischargePatient: async (req, res) => {
    try {
      const { id } = req.params;
      const { discharge_date, discharge_summary } = req.body;

      const admission = await getOne('SELECT * FROM admissions WHERE id = ?', [id]);
      if (!admission) {
        return res.status(404).json({ error: 'Admission not found' });
      }

      if (admission.status === 'discharged') {
        return res.status(400).json({ error: 'Patient already discharged' });
      }

      await runQuery(
        `UPDATE admissions 
         SET discharge_date = ?, discharge_summary = ?, status = "discharged", updated_at = datetime("now")
         WHERE id = ?`,
        [discharge_date, discharge_summary, id]
      );

      // Free up the room
      await runQuery('UPDATE rooms SET status = "available" WHERE id = ?', [admission.room_id]);

      const updatedAdmission = await getOne(
        `SELECT a.*, p.full_name, p.patient_id as patient_number, r.room_number 
         FROM admissions a 
         JOIN patients p ON a.patient_id = p.id 
         JOIN rooms r ON a.room_id = r.id 
         WHERE a.id = ?`,
        [id]
      );

      res.json({
        message: 'Patient discharged successfully',
        admission: updatedAdmission
      });

    } catch (error) {
      console.error('Discharge patient error:', error);
      res.status(500).json({ 
        error: 'Server error discharging patient',
        details: error.message 
      });
    }
  },

  getAdmissionStats: async (req, res) => {
    try {
      const [currentResult, dischargedResult, roomsResult] = await Promise.all([
        getQuery('SELECT COUNT(*) as count FROM admissions WHERE status = "admitted"'),
        getQuery('SELECT COUNT(*) as count FROM admissions WHERE status = "discharged"'),
        getQuery('SELECT COUNT(*) as count FROM rooms WHERE status = "available"')
      ]);

      res.json({
        current_admissions: currentResult[0].count,
        discharged_today: dischargedResult[0].count,
        available_rooms: roomsResult[0].count
      });
    } catch (error) {
      console.error('Get admission stats error:', error);
      res.status(500).json({ 
        error: 'Server error fetching admission stats',
        details: error.message 
      });
    }
  }
};

module.exports = admissionController;