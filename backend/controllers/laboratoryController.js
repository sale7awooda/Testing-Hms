const { runQuery, getQuery, getOne } = require('../config/database');

const laboratoryController = {
  // Lab Test Types Management
  createTestType: async (req, res) => {
    try {
      const { name, category, description, price, normalRange } = req.body;

      const result = await runQuery(
        `INSERT INTO lab_test_types (name, category, description, price, normal_range) 
         VALUES (?, ?, ?, ?, ?)`,
        [name, category, description, price, normalRange]
      );

      const testTypes = await getQuery('SELECT * FROM lab_test_types WHERE id = ?', [result.id]);

      res.status(201).json({
        message: 'Lab test type created successfully',
        testType: testTypes[0]
      });
    } catch (error) {
      console.error('Create test type error:', error);
      res.status(500).json({ error: 'Server error creating test type' });
    }
  },

  getTestTypes: async (req, res) => {
    try {
      const { category, active = true } = req.query;

      let query = 'SELECT * FROM lab_test_types WHERE 1=1';
      const params = [];

      if (category) {
        query += ' AND category = ?';
        params.push(category);
      }

      if (active) {
        query += ' AND is_active = 1';
      }

      query += ' ORDER BY name';

      const testTypes = await getQuery(query, params);
      res.json(testTypes);
    } catch (error) {
      console.error('Get test types error:', error);
      res.status(500).json({ error: 'Server error fetching test types' });
    }
  },

  updateTestType: async (req, res) => {
    try {
      const { id } = req.params;
      const { name, category, description, price, normalRange, isActive } = req.body;

      const result = await runQuery(
        `UPDATE lab_test_types SET name = ?, category = ?, description = ?, 
         price = ?, normal_range = ?, is_active = ? WHERE id = ?`,
        [name, category, description, price, normalRange, isActive, id]
      );

      if (result.changes === 0) {
        return res.status(404).json({ error: 'Test type not found' });
      }

      const testTypes = await getQuery('SELECT * FROM lab_test_types WHERE id = ?', [id]);
      res.json({
        message: 'Test type updated successfully',
        testType: testTypes[0]
      });
    } catch (error) {
      console.error('Update test type error:', error);
      res.status(500).json({ error: 'Server error updating test type' });
    }
  },

  // Lab Tests Management
  createLabTest: async (req, res) => {
    try {
      const { patientId, testTypeId, notes = '' } = req.body;
      const requestedById = req.user.id;

      const result = await runQuery(
        `INSERT INTO lab_tests (patient_id, test_type_id, requested_by_id, notes) 
         VALUES (?, ?, ?, ?)`,
        [patientId, testTypeId, requestedById, notes]
      );

      // Get created test with details
      const tests = await getQuery(`
        SELECT lt.*, p.full_name as patient_name, p.patient_id as patient_code,
               ltt.name as test_name, ltt.category, ltt.normal_range,
               u1.full_name as requested_by, u2.full_name as performed_by
        FROM lab_tests lt
        LEFT JOIN patients p ON lt.patient_id = p.id
        LEFT JOIN lab_test_types ltt ON lt.test_type_id = ltt.id
        LEFT JOIN users u1 ON lt.requested_by_id = u1.id
        LEFT JOIN users u2 ON lt.performed_by_id = u2.id
        WHERE lt.id = ?
      `, [result.id]);

      res.status(201).json({
        message: 'Lab test created successfully',
        labTest: tests[0]
      });
    } catch (error) {
      console.error('Create lab test error:', error);
      res.status(500).json({ error: 'Server error creating lab test' });
    }
  },

  getLabTests: async (req, res) => {
    try {
      const { status, patientId, page = 1, limit = 50 } = req.query;
      const offset = (page - 1) * limit;

      let query = `
        SELECT lt.*, p.full_name as patient_name, p.patient_id as patient_code,
               ltt.name as test_name, ltt.category, ltt.price,
               u1.full_name as requested_by, u2.full_name as performed_by
        FROM lab_tests lt
        LEFT JOIN patients p ON lt.patient_id = p.id
        LEFT JOIN lab_test_types ltt ON lt.test_type_id = ltt.id
        LEFT JOIN users u1 ON lt.requested_by_id = u1.id
        LEFT JOIN users u2 ON lt.performed_by_id = u2.id
        WHERE 1=1
      `;
      let countQuery = `SELECT COUNT(*) as total FROM lab_tests lt WHERE 1=1`;
      const params = [];

      if (status) {
        query += ` AND lt.status = ?`;
        countQuery += ` AND lt.status = ?`;
        params.push(status);
      }

      if (patientId) {
        query += ` AND lt.patient_id = ?`;
        countQuery += ` AND lt.patient_id = ?`;
        params.push(patientId);
      }

      query += ` ORDER BY lt.request_date DESC LIMIT ? OFFSET ?`;
      params.push(parseInt(limit), offset);

      const labTests = await getQuery(query, params);
      const countResult = await getQuery(countQuery, params.slice(0, params.length - 2));

      res.json({
        labTests,
        pagination: {
          page: parseInt(page),
          limit: parseInt(limit),
          total: countResult[0].total,
          pages: Math.ceil(countResult[0].total / limit)
        }
      });
    } catch (error) {
      console.error('Get lab tests error:', error);
      res.status(500).json({ error: 'Server error fetching lab tests' });
    }
  },

  updateLabTest: async (req, res) => {
    try {
      const { id } = req.params;
      const { result: testResult, status, notes, performedById } = req.body;

      const updateData = [];
      const updateParams = [];

      if (testResult !== undefined) {
        updateData.push('result = ?');
        updateParams.push(testResult);
      }

      if (status !== undefined) {
        updateData.push('status = ?');
        updateParams.push(status);
        
        if (status === 'completed') {
          updateData.push('completion_date = datetime("now")');
        }
      }

      if (notes !== undefined) {
        updateData.push('notes = ?');
        updateParams.push(notes);
      }

      if (performedById !== undefined) {
        updateData.push('performed_by_id = ?');
        updateParams.push(performedById);
      }

      if (updateData.length === 0) {
        return res.status(400).json({ error: 'No fields to update' });
      }

      const query = `UPDATE lab_tests SET ${updateData.join(', ')} WHERE id = ?`;
      updateParams.push(id);

      const dbResult = await runQuery(query, updateParams);

      if (dbResult.changes === 0) {
        return res.status(404).json({ error: 'Lab test not found' });
      }

      const tests = await getQuery(`
        SELECT lt.*, p.full_name as patient_name, p.patient_id as patient_code,
               ltt.name as test_name, ltt.category, ltt.normal_range,
               u1.full_name as requested_by, u2.full_name as performed_by
        FROM lab_tests lt
        LEFT JOIN patients p ON lt.patient_id = p.id
        LEFT JOIN lab_test_types ltt ON lt.test_type_id = ltt.id
        LEFT JOIN users u1 ON lt.requested_by_id = u1.id
        LEFT JOIN users u2 ON lt.performed_by_id = u2.id
        WHERE lt.id = ?
      `, [id]);

      res.json({
        message: 'Lab test updated successfully',
        labTest: tests[0]
      });
    } catch (error) {
      console.error('Update lab test error:', error);
      res.status(500).json({ error: 'Server error updating lab test' });
    }
  },

  getLabTest: async (req, res) => {
    try {
      const { id } = req.params;

      const tests = await getQuery(`
        SELECT lt.*, p.full_name as patient_name, p.patient_id as patient_code, p.age, p.phone,
               ltt.name as test_name, ltt.category, ltt.description, ltt.normal_range, ltt.price,
               u1.full_name as requested_by, u2.full_name as performed_by
        FROM lab_tests lt
        LEFT JOIN patients p ON lt.patient_id = p.id
        LEFT JOIN lab_test_types ltt ON lt.test_type_id = ltt.id
        LEFT JOIN users u1 ON lt.requested_by_id = u1.id
        LEFT JOIN users u2 ON lt.performed_by_id = u2.id
        WHERE lt.id = ?
      `, [id]);

      if (tests.length === 0) {
        return res.status(404).json({ error: 'Lab test not found' });
      }

      res.json(tests[0]);
    } catch (error) {
      console.error('Get lab test error:', error);
      res.status(500).json({ error: 'Server error fetching lab test' });
    }
  },

  getTestCategories: async (req, res) => {
    try {
      const categories = await getQuery(`
        SELECT DISTINCT category, COUNT(*) as test_count 
        FROM lab_test_types 
        WHERE is_active = 1 
        GROUP BY category 
        ORDER BY category
      `);
      res.json(categories);
    } catch (error) {
      console.error('Get test categories error:', error);
      res.status(500).json({ error: 'Server error fetching test categories' });
    }
  }
};

module.exports = laboratoryController;