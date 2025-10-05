const { runQuery, getQuery, getOne } = require('../config/database');

const hrController = {
  // Employee Management
  createEmployee: async (req, res) => {
    try {
      const { userId, qualification, salary, hireDate, preferredShift = 'morning' } = req.body;

      const result = await runQuery(
        `INSERT INTO employees (user_id, qualification, salary, hire_date, preferred_shift) 
         VALUES (?, ?, ?, ?, ?)`,
        [userId, qualification, salary, hireDate, preferredShift]
      );

      const employees = await getQuery(`
        SELECT e.*, u.full_name, u.phone, u.email, u.role, d.name as department_name
        FROM employees e
        LEFT JOIN users u ON e.user_id = u.id
        LEFT JOIN departments d ON u.department_id = d.id
        WHERE e.id = ?
      `, [result.id]);

      res.status(201).json({
        message: 'Employee created successfully',
        employee: employees[0]
      });
    } catch (error) {
      console.error('Create employee error:', error);
      res.status(500).json({ error: 'Server error creating employee' });
    }
  },

  getEmployees: async (req, res) => {
    try {
      const { departmentId, active = true, page = 1, limit = 50 } = req.query;
      const offset = (page - 1) * limit;

      let query = `
        SELECT e.*, u.full_name, u.phone, u.email, u.role, u.is_active, 
               d.name as department_name, d.id as department_id
        FROM employees e
        LEFT JOIN users u ON e.user_id = u.id
        LEFT JOIN departments d ON u.department_id = d.id
        WHERE u.is_active = ?
      `;
      let countQuery = `
        SELECT COUNT(*) as total 
        FROM employees e
        LEFT JOIN users u ON e.user_id = u.id
        WHERE u.is_active = ?
      `;
      const params = [active ? 1 : 0];

      if (departmentId) {
        query += ` AND u.department_id = ?`;
        countQuery += ` AND u.department_id = ?`;
        params.push(departmentId);
      }

      query += ` ORDER BY u.full_name LIMIT ? OFFSET ?`;
      params.push(parseInt(limit), offset);

      const employees = await getQuery(query, params);
      const countResult = await getQuery(countQuery, params.slice(0, params.length - 2));

      res.json({
        employees,
        pagination: {
          page: parseInt(page),
          limit: parseInt(limit),
          total: countResult[0].total,
          pages: Math.ceil(countResult[0].total / limit)
        }
      });
    } catch (error) {
      console.error('Get employees error:', error);
      res.status(500).json({ error: 'Server error fetching employees' });
    }
  },

  // Attendance Management
  markAttendance: async (req, res) => {
    try {
      const { employeeId, date, shift, checkIn, status = 'present', notes = '' } = req.body;

      // Check if attendance already exists for this employee, date, and shift
      const existingAttendance = await getOne(
        'SELECT * FROM attendance WHERE employee_id = ? AND date = ? AND shift = ?',
        [employeeId, date, shift]
      );

      let result;
      if (existingAttendance) {
        // Update existing attendance
        result = await runQuery(
          `UPDATE attendance SET check_in = ?, status = ?, notes = ? 
           WHERE employee_id = ? AND date = ? AND shift = ?`,
          [checkIn, status, notes, employeeId, date, shift]
        );
      } else {
        // Create new attendance
        result = await runQuery(
          `INSERT INTO attendance (employee_id, date, shift, check_in, status, notes) 
           VALUES (?, ?, ?, ?, ?, ?)`,
          [employeeId, date, shift, checkIn, status, notes]
        );
      }

      const attendance = await getOne(`
        SELECT a.*, e.user_id, u.full_name as employee_name
        FROM attendance a
        LEFT JOIN employees e ON a.employee_id = e.id
        LEFT JOIN users u ON e.user_id = u.id
        WHERE a.id = ?
      `, [existingAttendance ? existingAttendance.id : result.id]);

      res.json({
        message: 'Attendance marked successfully',
        attendance
      });
    } catch (error) {
      console.error('Mark attendance error:', error);
      res.status(500).json({ error: 'Server error marking attendance' });
    }
  },

  getAttendance: async (req, res) => {
    try {
      const { employeeId, startDate, endDate, shift, page = 1, limit = 50 } = req.query;
      const offset = (page - 1) * limit;

      let query = `
        SELECT a.*, e.user_id, u.full_name as employee_name, u.role,
               d.name as department_name
        FROM attendance a
        LEFT JOIN employees e ON a.employee_id = e.id
        LEFT JOIN users u ON e.user_id = u.id
        LEFT JOIN departments d ON u.department_id = d.id
        WHERE 1=1
      `;
      let countQuery = `
        SELECT COUNT(*) as total 
        FROM attendance a
        LEFT JOIN employees e ON a.employee_id = e.id
        WHERE 1=1
      `;
      const params = [];

      if (employeeId) {
        query += ` AND a.employee_id = ?`;
        countQuery += ` AND a.employee_id = ?`;
        params.push(employeeId);
      }

      if (startDate) {
        query += ` AND a.date >= ?`;
        countQuery += ` AND a.date >= ?`;
        params.push(startDate);
      }

      if (endDate) {
        query += ` AND a.date <= ?`;
        countQuery += ` AND a.date <= ?`;
        params.push(endDate);
      }

      if (shift) {
        query += ` AND a.shift = ?`;
        countQuery += ` AND a.shift = ?`;
        params.push(shift);
      }

      query += ` ORDER BY a.date DESC, a.check_in DESC LIMIT ? OFFSET ?`;
      params.push(parseInt(limit), offset);

      const attendance = await getQuery(query, params);
      const countResult = await getQuery(countQuery, params.slice(0, params.length - 2));

      res.json({
        attendance,
        pagination: {
          page: parseInt(page),
          limit: parseInt(limit),
          total: countResult[0].total,
          pages: Math.ceil(countResult[0].total / limit)
        }
      });
    } catch (error) {
      console.error('Get attendance error:', error);
      res.status(500).json({ error: 'Server error fetching attendance' });
    }
  },

  updateAttendance: async (req, res) => {
    try {
      const { id } = req.params;
      const { checkOut, status, notes } = req.body;

      const updateData = [];
      const updateParams = [];

      if (checkOut !== undefined) {
        updateData.push('check_out = ?');
        updateParams.push(checkOut);
      }

      if (status !== undefined) {
        updateData.push('status = ?');
        updateParams.push(status);
      }

      if (notes !== undefined) {
        updateData.push('notes = ?');
        updateParams.push(notes);
      }

      if (updateData.length === 0) {
        return res.status(400).json({ error: 'No fields to update' });
      }

      const query = `UPDATE attendance SET ${updateData.join(', ')} WHERE id = ?`;
      updateParams.push(id);

      const result = await runQuery(query, updateParams);

      if (result.changes === 0) {
        return res.status(404).json({ error: 'Attendance record not found' });
      }

      const attendance = await getOne(`
        SELECT a.*, e.user_id, u.full_name as employee_name
        FROM attendance a
        LEFT JOIN employees e ON a.employee_id = e.id
        LEFT JOIN users u ON e.user_id = u.id
        WHERE a.id = ?
      `, [id]);

      res.json({
        message: 'Attendance updated successfully',
        attendance
      });
    } catch (error) {
      console.error('Update attendance error:', error);
      res.status(500).json({ error: 'Server error updating attendance' });
    }
  },

  getAttendanceSummary: async (req, res) => {
    try {
      const { startDate, endDate, departmentId } = req.query;

      let dateFilter = '';
      let deptFilter = '';
      const params = [];

      if (startDate && endDate) {
        dateFilter = 'AND a.date BETWEEN ? AND ?';
        params.push(startDate, endDate);
      }

      if (departmentId) {
        deptFilter = 'AND u.department_id = ?';
        params.push(departmentId);
      }

      const summary = await getQuery(`
        SELECT 
          u.department_id,
          d.name as department_name,
          COUNT(DISTINCT a.employee_id) as total_employees,
          COUNT(a.id) as total_records,
          SUM(CASE WHEN a.status = 'present' THEN 1 ELSE 0 END) as present_count,
          SUM(CASE WHEN a.status = 'absent' THEN 1 ELSE 0 END) as absent_count,
          SUM(CASE WHEN a.status = 'late' THEN 1 ELSE 0 END) as late_count,
          SUM(CASE WHEN a.status = 'leave' THEN 1 ELSE 0 END) as leave_count
        FROM attendance a
        LEFT JOIN employees e ON a.employee_id = e.id
        LEFT JOIN users u ON e.user_id = u.id
        LEFT JOIN departments d ON u.department_id = d.id
        WHERE 1=1 ${dateFilter} ${deptFilter}
        GROUP BY u.department_id
        ORDER BY d.name
      `, params);

      res.json(summary);
    } catch (error) {
      console.error('Get attendance summary error:', error);
      res.status(500).json({ error: 'Server error fetching attendance summary' });
    }
  }
};

module.exports = hrController;