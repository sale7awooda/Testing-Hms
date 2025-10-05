const { runQuery, getQuery, getOne } = require('../config/database');

const patientController = {
  createPatient: async (req, res) => {
    try {
      const {
        fullName, phone, address, age, type, symptoms, medicalHistory,
        insuranceDetails, emergencyContacts
      } = req.body;

      // Generate patient ID
      const year = new Date().getFullYear();
      const countResult = await getQuery('SELECT COUNT(*) as count FROM patients');
      const count = countResult[0].count;
      const patientId = `PAT${year}${(count + 1).toString().padStart(5, '0')}`;

      const result = await runQuery(
        `INSERT INTO patients (patient_id, full_name, phone, address, age, type, 
         symptoms, medical_history, insurance_details, emergency_contacts) 
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [patientId, fullName, phone, address, age, type, symptoms, 
         medicalHistory, insuranceDetails, emergencyContacts]
      );

      // Get created patient
      const patients = await getQuery('SELECT * FROM patients WHERE id = ?', [result.id]);

      res.status(201).json({
        message: 'Patient created successfully',
        patient: patients[0]
      });
    } catch (error) {
      console.error('Create patient error:', error);
      res.status(500).json({ error: 'Server error creating patient' });
    }
  },

  getPatients: async (req, res) => {
    try {
      const { page = 1, limit = 50, search = '' } = req.query;
      const offset = (page - 1) * limit;

      let query = `SELECT * FROM patients WHERE 1=1`;
      let countQuery = `SELECT COUNT(*) as total FROM patients WHERE 1=1`;
      const params = [];

      if (search) {
        query += ` AND (full_name LIKE ? OR patient_id LIKE ? OR phone LIKE ?)`;
        countQuery += ` AND (full_name LIKE ? OR patient_id LIKE ? OR phone LIKE ?)`;
        const searchParam = `%${search}%`;
        params.push(searchParam, searchParam, searchParam);
      }

      query += ` ORDER BY full_name LIMIT ? OFFSET ?`;
      params.push(parseInt(limit), offset);

      const patients = await getQuery(query, params);
      const countResult = await getQuery(countQuery, params.slice(0, params.length - 2));

      res.json({
        patients,
        pagination: {
          page: parseInt(page),
          limit: parseInt(limit),
          total: countResult[0].total,
          pages: Math.ceil(countResult[0].total / limit)
        }
      });
    } catch (error) {
      console.error('Get patients error:', error);
      res.status(500).json({ error: 'Server error fetching patients' });
    }
  },

  getPatient: async (req, res) => {
    try {
      const { id } = req.params;

      const patients = await getQuery('SELECT * FROM patients WHERE id = ?', [id]);

      if (patients.length === 0) {
        return res.status(404).json({ error: 'Patient not found' });
      }

      res.json(patients[0]);
    } catch (error) {
      console.error('Get patient error:', error);
      res.status(500).json({ error: 'Server error fetching patient' });
    }
  },

  updatePatient: async (req, res) => {
    try {
      const { id } = req.params;
      const {
        fullName, phone, address, age, type, symptoms, medicalHistory,
        insuranceDetails, emergencyContacts
      } = req.body;

      const result = await runQuery(
        `UPDATE patients SET full_name = ?, phone = ?, address = ?, age = ?, type = ?,
         symptoms = ?, medical_history = ?, insurance_details = ?, emergency_contacts = ?, updated_at = datetime("now")
         WHERE id = ?`,
        [fullName, phone, address, age, type, symptoms, medicalHistory,
         insuranceDetails, emergencyContacts, id]
      );

      if (result.changes === 0) {
        return res.status(404).json({ error: 'Patient not found' });
      }

      const patients = await getQuery('SELECT * FROM patients WHERE id = ?', [id]);

      res.json({
        message: 'Patient updated successfully',
        patient: patients[0]
      });
    } catch (error) {
      console.error('Update patient error:', error);
      res.status(500).json({ error: 'Server error updating patient' });
    }
  },

  deletePatient: async (req, res) => {
    try {
      // Only admins can delete patients
      if (req.user.role !== 'admin') {
        return res.status(403).json({ error: 'Only admins can delete patient records' });
      }

      const { id } = req.params;

      const result = await runQuery('DELETE FROM patients WHERE id = ?', [id]);

      if (result.changes === 0) {
        return res.status(404).json({ error: 'Patient not found' });
      }

      res.json({ message: 'Patient deleted successfully' });
    } catch (error) {
      console.error('Delete patient error:', error);
      res.status(500).json({ error: 'Server error deleting patient' });
    }
  }
};

module.exports = patientController;