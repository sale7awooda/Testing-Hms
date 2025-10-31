const { runQuery, getQuery, getOne, getDb } = require('../config/database');

// Constants
const REQUIRED_FIELDS = ['full_name', 'phone', 'address', 'age', 'gender', 'type'];
const PATIENT_TYPES = ['inpatient', 'outpatient', 'emergency'];

// Utility functions
const generatePatientId = async () => {
  const db = await getDb();
  
  return new Promise((resolve, reject) => {
    // Use a more reliable approach - get the maximum patient_id for today
    db.get(
      `SELECT patient_id FROM patients 
       WHERE patient_id LIKE ? 
       ORDER BY patient_id DESC 
       LIMIT 1`,
      [`P${getDateString()}%`],
      (err, result) => {
        if (err) return reject(err);

        const dateString = getDateString();
        
        if (result && result.patient_id) {
          // Extract the incremental number from existing patient_id
          const lastIncremental = parseInt(result.patient_id.slice(7)); // P251010001 -> 001
          const nextIncremental = (lastIncremental + 1).toString().padStart(3, '0');
          resolve(`P${dateString}${nextIncremental}`);
        } else {
          // No patients for today, start with 001
          resolve(`P${dateString}001`);
        }
      }
    );
  });
};

const getDateString = () => {
  const now = new Date();
  const year = now.getFullYear().toString().slice(-2);
  const month = (now.getMonth() + 1).toString().padStart(2, '0');
  const day = now.getDate().toString().padStart(2, '0');
  return `${year}${month}${day}`;
};

const validatePatientData = (data) => {
  const missingFields = REQUIRED_FIELDS.filter(field => !data[field]);
  if (missingFields.length > 0) {
    throw new Error(`Missing required fields: ${missingFields.join(', ')}`);
  }

  if (data.type && !PATIENT_TYPES.includes(data.type)) {
    throw new Error(`Invalid patient type. Must be one of: ${PATIENT_TYPES.join(', ')}`);
  }

  if (data.age && (data.age < 0 || data.age > 150)) {
    throw new Error('Age must be between 0 and 150');
  }
};

const executeTransaction = (db, operation) => {
  return new Promise((resolve, reject) => {
    db.run('BEGIN TRANSACTION', (beginErr) => {
      if (beginErr) return reject(beginErr);
      
      operation()
        .then((result) => {
          db.run('COMMIT', (commitErr) => {
            if (commitErr) {
              db.run('ROLLBACK', () => reject(commitErr));
              return;
            }
            resolve(result);
          });
        })
        .catch((error) => {
          db.run('ROLLBACK', () => reject(error));
        });
    });
  });
};

const createPatientInTransaction = async (db, patientData, maxRetries = 3) => {
  let retries = 0;
  
  while (retries < maxRetries) {
    try {
      const patientId = await generatePatientId();
      
      const query = `
        INSERT INTO patients (
          patient_id, full_name, phone, address, age, gender,
          type, symptoms, medical_history, has_insurance, 
          insurance_details, emergency_contacts
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      `;
      
      const params = [
        patientId,
        patientData.full_name,
        patientData.phone,
        patientData.address,
        patientData.age,
        patientData.gender,
        patientData.type,
        patientData.symptoms || null,
        patientData.medical_history || null,
        patientData.has_insurance ? 1 : 0,
        patientData.insurance_details || null,
        patientData.emergency_contacts || null
      ];

      return new Promise((resolve, reject) => {
        db.run(query, params, function(insertErr) {
          if (insertErr) {
            if (insertErr.code === 'SQLITE_CONSTRAINT' && insertErr.message.includes('patient_id')) {
              // Patient ID conflict - retry with new ID
              retries++;
              if (retries >= maxRetries) {
                reject(new Error(`Failed to generate unique patient ID after ${maxRetries} attempts`));
              } else {
                // Recursively retry with new ID generation
                createPatientInTransaction(db, patientData, maxRetries - retries)
                  .then(resolve)
                  .catch(reject);
              }
              return;
            }
            reject(insertErr);
            return;
          }
          resolve({ lastID: this.lastID, patientId });
        });
      });
      
      break; // Success, break the loop
    } catch (error) {
      retries++;
      if (retries >= maxRetries) {
        throw error;
      }
      // Wait a bit before retrying (exponential backoff)
      await new Promise(resolve => setTimeout(resolve, Math.pow(2, retries) * 100));
    }
  }
};

// Main controller methods
const patientController = {
  createPatient: async (req, res) => {
    let db;
    try {
      console.log('🆕 Creating patient with data:', req.body);

      // Validate input data
      validatePatientData(req.body);

      // Get database instance
      db = await getDb();

      // Execute transaction
      const result = await executeTransaction(db, () => 
        createPatientInTransaction(db, req.body)
      );

      // Fetch created patient
      const patients = await getQuery(
        'SELECT * FROM patients WHERE patient_id = ?', 
        [result.patientId]
      );

      if (patients.length === 0) {
        throw new Error('Failed to retrieve created patient');
      }

      console.log('✅ Patient created successfully:', patients[0].patient_id);

      res.status(201).json({
        message: 'Patient created successfully',
        patient: patients[0]
      });

    } catch (error) {
      console.error('❌ Create patient error:', error);

      if (error.code === 'SQLITE_CONSTRAINT') {
        if (error.message.includes('patient_id')) {
          return res.status(409).json({
            error: 'Patient ID conflict. Please try again.'
          });
        }
        return res.status(400).json({
          error: 'Database constraint error: ' + error.message
        });
      }

      if (error.message.includes('Missing required fields') || 
          error.message.includes('Invalid patient type') ||
          error.message.includes('Age must be')) {
        return res.status(400).json({ error: error.message });
      }

      res.status(500).json({ 
        error: 'Server error creating patient',
        details: error.message
      });
    }
  },

  getTodayStats: async (req, res) => {
    try {
      const todayStart = new Date();
      todayStart.setHours(0, 0, 0, 0);
      
      const todayEnd = new Date();
      todayEnd.setHours(23, 59, 59, 999);

      const statsResult = await getQuery(
        'SELECT COUNT(*) as count FROM patients WHERE created_at >= ? AND created_at < ?',
        [todayStart.toISOString(), todayEnd.toISOString()]
      );

      const nextPatientId = await generatePatientId();

      res.json({
        date: todayStart.toISOString().split('T')[0],
        patients_today: statsResult[0].count,
        next_patient_id: nextPatientId
      });
    } catch (error) {
      console.error('Get today stats error:', error);
      res.status(500).json({ 
        error: 'Server error fetching today\'s stats',
        details: error.message
      });
    }
  },

  getPatients: async (req, res) => {
    try {
      const { page = 1, limit = 10, search = '' } = req.query;
      const offset = (page - 1) * limit;

      // Build query with search
      let query = `SELECT * FROM patients WHERE 1=1`;
      let countQuery = `SELECT COUNT(*) as total FROM patients WHERE 1=1`;
      const params = [];

      if (search) {
        const searchParam = `%${search}%`;
        query += ` AND (full_name LIKE ? OR patient_id LIKE ? OR phone LIKE ?)`;
        countQuery += ` AND (full_name LIKE ? OR patient_id LIKE ? OR phone LIKE ?)`;
        params.push(searchParam, searchParam, searchParam);
      }

      query += ` ORDER BY created_at DESC LIMIT ? OFFSET ?`;
      params.push(parseInt(limit), offset);

      // Execute parallel queries
      const [patients, countResult] = await Promise.all([
        getQuery(query, params),
        getQuery(countQuery, params.slice(0, params.length - 2))
      ]);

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
      res.status(500).json({ 
        error: 'Server error fetching patients',
        details: error.message
      });
    }
  },

  getPatient: async (req, res) => {
    try {
      const { id } = req.params;

      const patients = await getQuery(
        'SELECT * FROM patients WHERE id = ?', 
        [id]
      );

      if (patients.length === 0) {
        return res.status(404).json({ error: 'Patient not found' });
      }

      res.json(patients[0]);
    } catch (error) {
      console.error('Get patient error:', error);
      res.status(500).json({ 
        error: 'Server error fetching patient',
        details: error.message
      });
    }
  },

  updatePatient: async (req, res) => {
    try {
      const { id } = req.params;

      // Validate update data
      if (req.body.type && !PATIENT_TYPES.includes(req.body.type)) {
        return res.status(400).json({
          error: `Invalid patient type. Must be one of: ${PATIENT_TYPES.join(', ')}`
        });
      }

      const result = await runQuery(
        `UPDATE patients SET 
          full_name = ?, phone = ?, address = ?, age = ?, gender = ?,
          type = ?, symptoms = ?, medical_history = ?, has_insurance = ?,
          insurance_details = ?, emergency_contacts = ?, updated_at = datetime("now")
         WHERE id = ?`,
        [
          req.body.full_name,
          req.body.phone,
          req.body.address,
          req.body.age,
          req.body.gender,
          req.body.type,
          req.body.symptoms || null,
          req.body.medical_history || null,
          req.body.has_insurance ? 1 : 0,
          req.body.insurance_details || null,
          req.body.emergency_contacts || null,
          id
        ]
      );

      if (result.changes === 0) {
        return res.status(404).json({ error: 'Patient not found' });
      }

      const patients = await getQuery(
        'SELECT * FROM patients WHERE id = ?', 
        [id]
      );

      res.json({
        message: 'Patient updated successfully',
        patient: patients[0]
      });
    } catch (error) {
      console.error('Update patient error:', error);
      res.status(500).json({ 
        error: 'Server error updating patient',
        details: error.message
      });
    }
  },

  deletePatient: async (req, res) => {
    try {
      if (req.user.role !== 'admin') {
        return res.status(403).json({ 
          error: 'Only admins can delete patient records' 
        });
      }

      const { id } = req.params;

      const result = await runQuery(
        'DELETE FROM patients WHERE id = ?', 
        [id]
      );

      if (result.changes === 0) {
        return res.status(404).json({ error: 'Patient not found' });
      }

      res.json({ message: 'Patient deleted successfully' });
    } catch (error) {
      console.error('Delete patient error:', error);
      res.status(500).json({ 
        error: 'Server error deleting patient',
        details: error.message
      });
    }
  },

  getTotalStats: async (req, res) => {
    try {
      // Execute all count queries in parallel for better performance
      const [totalResult, inpatientResult, outpatientResult, emergencyResult] = await Promise.all([
        getQuery('SELECT COUNT(*) as total FROM patients'),
        getQuery('SELECT COUNT(*) as count FROM patients WHERE type = ?', ['inpatient']),
        getQuery('SELECT COUNT(*) as count FROM patients WHERE type = ?', ['outpatient']),
        getQuery('SELECT COUNT(*) as count FROM patients WHERE type = ?', ['emergency'])
      ]);

      res.json({
        total: totalResult[0].total,
        inpatient: inpatientResult[0].count,
        outpatient: outpatientResult[0].count,
        emergency: emergencyResult[0].count
      });
    } catch (error) {
      console.error('Get total stats error:', error);
      res.status(500).json({ 
        error: 'Server error fetching total stats',
        details: error.message
      });
    }
  }
};

module.exports = patientController;