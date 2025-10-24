const { runQuery, getQuery, getOne, getDb } = require('../config/database');

const nurseController = {
  createNurse: async (req, res) => {
    try {
      const { name, email, phone, department, shift, qualification, license_number } = req.body;
      
      if (!name || !email || !phone || !department || !shift) {
        return res.status(400).json({ error: 'Name, email, phone, department, and shift are required' });
      }

      // Check if email already exists
      const existingNurse = await getOne('SELECT * FROM nurses WHERE email = ?', [email]);
      if (existingNurse) {
        return res.status(400).json({ error: 'Nurse with this email already exists' });
      }

      const result = await runQuery(
        `INSERT INTO nurses (name, email, phone, department, shift, qualification, license_number, status) 
         VALUES (?, ?, ?, ?, ?, ?, ?, "active")`,
        [name, email, phone, department, shift, qualification, license_number]
      );

      const nurse = await getOne('SELECT * FROM nurses WHERE id = ?', [result.lastID]);

      res.status(201).json({
        message: 'Nurse created successfully',
        nurse
      });

    } catch (error) {
      console.error('Create nurse error:', error);
      res.status(500).json({ 
        error: 'Server error creating nurse',
        details: error.message 
      });
    }
  },

  getNurses: async (req, res) => {
    try {
      const { page = 1, limit = 10, department, shift, status } = req.query;
      const offset = (page - 1) * limit;

      let query = 'SELECT * FROM nurses WHERE 1=1';
      let countQuery = 'SELECT COUNT(*) as total FROM nurses WHERE 1=1';
      const params = [];

      if (department) {
        query += ' AND department = ?';
        countQuery += ' AND department = ?';
        params.push(department);
      }

      if (shift) {
        query += ' AND shift = ?';
        countQuery += ' AND shift = ?';
        params.push(shift);
      }

      if (status) {
        query += ' AND status = ?';
        countQuery += ' AND status = ?';
        params.push(status);
      }

      query += ' ORDER BY name LIMIT ? OFFSET ?';
      params.push(parseInt(limit), offset);

      const [nurses, countResult] = await Promise.all([
        getQuery(query, params),
        getQuery(countQuery, params.slice(0, params.length - 2))
      ]);

      res.json({
        nurses,
        pagination: {
          page: parseInt(page),
          limit: parseInt(limit),
          total: countResult[0].total,
          pages: Math.ceil(countResult[0].total / limit)
        }
      });

    } catch (error) {
      console.error('Get nurses error:', error);
      res.status(500).json({ 
        error: 'Server error fetching nurses',
        details: error.message 
      });
    }
  },

  assignNurseToPatient: async (req, res) => {
    try {
      const { nurse_id, patient_id, assignment_date, notes } = req.body;
      
      if (!nurse_id || !patient_id || !assignment_date) {
        return res.status(400).json({ error: 'Nurse ID, patient ID, and assignment date are required' });
      }

      // Check if nurse exists and is active
      const nurse = await getOne('SELECT * FROM nurses WHERE id = ? AND status = "active"', [nurse_id]);
      if (!nurse) {
        return res.status(404).json({ error: 'Nurse not found or inactive' });
      }

      // Check if patient exists
      const patient = await getOne('SELECT * FROM patients WHERE id = ?', [patient_id]);
      if (!patient) {
        return res.status(404).json({ error: 'Patient not found' });
      }

      const result = await runQuery(
        `INSERT INTO nurse_assignments (nurse_id, patient_id, assignment_date, notes, status) 
         VALUES (?, ?, ?, ?, "active")`,
        [nurse_id, patient_id, assignment_date, notes]
      );

      const assignment = await getOne(
        `SELECT na.*, n.name as nurse_name, p.full_name as patient_name, p.patient_id
         FROM nurse_assignments na 
         JOIN nurses n ON na.nurse_id = n.id 
         JOIN patients p ON na.patient_id = p.id 
         WHERE na.id = ?`,
        [result.lastID]
      );

      res.status(201).json({
        message: 'Nurse assigned to patient successfully',
        assignment
      });

    } catch (error) {
      console.error('Assign nurse error:', error);
      res.status(500).json({ 
        error: 'Server error assigning nurse',
        details: error.message 
      });
    }
  },

  getNurseAssignments: async (req, res) => {
    try {
      const { page = 1, limit = 10, nurse_id, status } = req.query;
      const offset = (page - 1) * limit;

      let query = `
        SELECT na.*, n.name as nurse_name, p.full_name as patient_name, p.patient_id, 
               p.room_number, p.condition
        FROM nurse_assignments na 
        JOIN nurses n ON na.nurse_id = n.id 
        JOIN patients p ON na.patient_id = p.id 
        WHERE 1=1
      `;
      let countQuery = `
        SELECT COUNT(*) as total 
        FROM nurse_assignments na 
        WHERE 1=1
      `;
      const params = [];

      if (nurse_id) {
        query += ' AND na.nurse_id = ?';
        countQuery += ' AND na.nurse_id = ?';
        params.push(nurse_id);
      }

      if (status) {
        query += ' AND na.status = ?';
        countQuery += ' AND na.status = ?';
        params.push(status);
      }

      query += ' ORDER BY na.assignment_date DESC LIMIT ? OFFSET ?';
      params.push(parseInt(limit), offset);

      const [assignments, countResult] = await Promise.all([
        getQuery(query, params),
        getQuery(countQuery, params)
      ]);

      res.json({
        assignments,
        pagination: {
          page: parseInt(page),
          limit: parseInt(limit),
          total: countResult[0].total,
          pages: Math.ceil(countResult[0].total / limit)
        }
      });

    } catch (error) {
      console.error('Get nurse assignments error:', error);
      res.status(500).json({ 
        error: 'Server error fetching nurse assignments',
        details: error.message 
      });
    }
  },

  getNurseStats: async (req, res) => {
    try {
      const [activeResult, assignmentsResult, departmentsResult] = await Promise.all([
        getQuery('SELECT COUNT(*) as count FROM nurses WHERE status = "active"'),
        getQuery('SELECT COUNT(*) as count FROM nurse_assignments WHERE status = "active"'),
        getQuery('SELECT department, COUNT(*) as count FROM nurses WHERE status = "active" GROUP BY department')
      ]);

      res.json({
        active_nurses: activeResult[0].count,
        active_assignments: assignmentsResult[0].count,
        departments: departmentsResult
      });
    } catch (error) {
      console.error('Get nurse stats error:', error);
      res.status(500).json({ 
        error: 'Server error fetching nurse stats',
        details: error.message 
      });
    }
  }
};

module.exports = nurseController;