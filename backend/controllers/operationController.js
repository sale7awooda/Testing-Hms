const { runQuery, getQuery, getOne, getDb } = require('../config/database');

const operationController = {
  scheduleOperation: async (req, res) => {
    try {
      const { patient_id, surgeon_id, operation_type, operation_date, operation_time, theater_id, notes } = req.body;
      
      if (!patient_id || !surgeon_id || !operation_type || !operation_date || !operation_time || !theater_id) {
        return res.status(400).json({ error: 'All fields are required except notes' });
      }

      // Check theater availability
      const theaterConflict = await getOne(
        `SELECT * FROM operations 
         WHERE theater_id = ? AND operation_date = ? AND operation_time = ? AND status != "cancelled"`,
        [theater_id, operation_date, operation_time]
      );

      if (theaterConflict) {
        return res.status(400).json({ error: 'Operation theater is not available at this time' });
      }

      const result = await runQuery(
        `INSERT INTO operations (patient_id, surgeon_id, operation_type, operation_date, operation_time, theater_id, notes, status) 
         VALUES (?, ?, ?, ?, ?, ?, ?, "scheduled")`,
        [patient_id, surgeon_id, operation_type, operation_date, operation_time, theater_id, notes]
      );

      const operation = await getOne(
        `SELECT o.*, p.full_name as patient_name, p.patient_id, 
                d.name as surgeon_name, d.specialization,
                t.theater_number
         FROM operations o 
         JOIN patients p ON o.patient_id = p.id 
         JOIN doctors d ON o.surgeon_id = d.id 
         JOIN operation_theaters t ON o.theater_id = t.id 
         WHERE o.id = ?`,
        [result.lastID]
      );

      res.status(201).json({
        message: 'Operation scheduled successfully',
        operation
      });

    } catch (error) {
      console.error('Schedule operation error:', error);
      res.status(500).json({ 
        error: 'Server error scheduling operation',
        details: error.message 
      });
    }
  },

  getOperations: async (req, res) => {
    try {
      const { page = 1, limit = 10, status, date } = req.query;
      const offset = (page - 1) * limit;

      let query = `
        SELECT o.*, p.full_name as patient_name, p.patient_id, 
               d.name as surgeon_name, d.specialization,
               t.theater_number
        FROM operations o 
        JOIN patients p ON o.patient_id = p.id 
        JOIN doctors d ON o.surgeon_id = d.id 
        JOIN operation_theaters t ON o.theater_id = t.id 
        WHERE 1=1
      `;
      let countQuery = `
        SELECT COUNT(*) as total 
        FROM operations o 
        WHERE 1=1
      `;
      const params = [];

      if (status) {
        query += ' AND o.status = ?';
        countQuery += ' AND o.status = ?';
        params.push(status);
      }

      if (date) {
        query += ' AND o.operation_date = ?';
        countQuery += ' AND o.operation_date = ?';
        params.push(date);
      }

      query += ' ORDER BY o.operation_date, o.operation_time LIMIT ? OFFSET ?';
      params.push(parseInt(limit), offset);

      const [operations, countResult] = await Promise.all([
        getQuery(query, params),
        getQuery(countQuery, params)
      ]);

      res.json({
        operations,
        pagination: {
          page: parseInt(page),
          limit: parseInt(limit),
          total: countResult[0].total,
          pages: Math.ceil(countResult[0].total / limit)
        }
      });

    } catch (error) {
      console.error('Get operations error:', error);
      res.status(500).json({ 
        error: 'Server error fetching operations',
        details: error.message 
      });
    }
  },

  updateOperationStatus: async (req, res) => {
    try {
      const { id } = req.params;
      const { status, outcome, notes } = req.body;

      const validStatuses = ['scheduled', 'in_progress', 'completed', 'cancelled'];
      if (!validStatuses.includes(status)) {
        return res.status(400).json({ 
          error: `Invalid status. Must be one of: ${validStatuses.join(', ')}` 
        });
      }

      const result = await runQuery(
        `UPDATE operations 
         SET status = ?, outcome = ?, notes = COALESCE(?, notes), updated_at = datetime("now")
         WHERE id = ?`,
        [status, outcome, notes, id]
      );

      if (result.changes === 0) {
        return res.status(404).json({ error: 'Operation not found' });
      }

      const operation = await getOne(
        `SELECT o.*, p.full_name as patient_name, p.patient_id, 
                d.name as surgeon_name, d.specialization,
                t.theater_number
         FROM operations o 
         JOIN patients p ON o.patient_id = p.id 
         JOIN doctors d ON o.surgeon_id = d.id 
         JOIN operation_theaters t ON o.theater_id = t.id 
         WHERE o.id = ?`,
        [id]
      );

      res.json({
        message: 'Operation status updated successfully',
        operation
      });

    } catch (error) {
      console.error('Update operation status error:', error);
      res.status(500).json({ 
        error: 'Server error updating operation status',
        details: error.message 
      });
    }
  },

  getOperationStats: async (req, res) => {
    try {
      const today = new Date().toISOString().split('T')[0];
      
      const [scheduledResult, completedResult, todayResult] = await Promise.all([
        getQuery('SELECT COUNT(*) as count FROM operations WHERE status = "scheduled"'),
        getQuery('SELECT COUNT(*) as count FROM operations WHERE status = "completed"'),
        getQuery('SELECT COUNT(*) as count FROM operations WHERE operation_date = ? AND status = "scheduled"', [today])
      ]);

      res.json({
        scheduled: scheduledResult[0].count,
        completed: completedResult[0].count,
        today: todayResult[0].count
      });
    } catch (error) {
      console.error('Get operation stats error:', error);
      res.status(500).json({ 
        error: 'Server error fetching operation stats',
        details: error.message 
      });
    }
  }
};

module.exports = operationController;