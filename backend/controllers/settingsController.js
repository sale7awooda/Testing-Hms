const { runQuery, getQuery, getOne } = require('../config/database');

const settingsController = {
  getSystemSettings: async (req, res) => {
    try {
      const settings = await getOne('SELECT * FROM system_settings ORDER BY id DESC LIMIT 1');
      
      if (!settings) {
        return res.status(404).json({ error: 'System settings not found' });
      }

      // Parse JSON fields
      const parsedSettings = {
        ...settings,
        workingHours: JSON.parse(settings.working_hours),
        billingSettings: JSON.parse(settings.billing_settings),
        labSettings: JSON.parse(settings.lab_settings)
      };

      // Remove raw JSON fields
      delete parsedSettings.working_hours;
      delete parsedSettings.billing_settings;
      delete parsedSettings.lab_settings;

      res.json(parsedSettings);
    } catch (error) {
      console.error('Get system settings error:', error);
      res.status(500).json({ error: 'Server error fetching system settings' });
    }
  },

  updateSystemSettings: async (req, res) => {
    try {
      const {
        hospitalName, hospitalAddress, hospitalPhone, hospitalEmail,
        workingHours, billingSettings, labSettings
      } = req.body;

      const result = await runQuery(
        `UPDATE system_settings SET 
         hospital_name = ?, hospital_address = ?, hospital_phone = ?, hospital_email = ?,
         working_hours = ?, billing_settings = ?, lab_settings = ?, updated_at = datetime("now")
         WHERE id = (SELECT id FROM system_settings ORDER BY id DESC LIMIT 1)`,
        [
          hospitalName, hospitalAddress, hospitalPhone, hospitalEmail,
          JSON.stringify(workingHours), JSON.stringify(billingSettings), JSON.stringify(labSettings)
        ]
      );

      if (result.changes === 0) {
        // Insert new settings if none exist
        await runQuery(
          `INSERT INTO system_settings 
           (hospital_name, hospital_address, hospital_phone, hospital_email, working_hours, billing_settings, lab_settings) 
           VALUES (?, ?, ?, ?, ?, ?, ?)`,
          [
            hospitalName, hospitalAddress, hospitalPhone, hospitalEmail,
            JSON.stringify(workingHours), JSON.stringify(billingSettings), JSON.stringify(labSettings)
          ]
        );
      }

      const updatedSettings = await getOne('SELECT * FROM system_settings ORDER BY id DESC LIMIT 1');
      const parsedSettings = {
        ...updatedSettings,
        workingHours: JSON.parse(updatedSettings.working_hours),
        billingSettings: JSON.parse(updatedSettings.billing_settings),
        labSettings: JSON.parse(updatedSettings.lab_settings)
      };

      delete parsedSettings.working_hours;
      delete parsedSettings.billing_settings;
      delete parsedSettings.lab_settings;

      res.json({
        message: 'System settings updated successfully',
        settings: parsedSettings
      });
    } catch (error) {
      console.error('Update system settings error:', error);
      res.status(500).json({ error: 'Server error updating system settings' });
    }
  },

  getDepartments: async (req, res) => {
    try {
      const departments = await getQuery(`
        SELECT * FROM departments 
        WHERE is_active = 1 
        ORDER BY name
      `);
      res.json(departments);
    } catch (error) {
      console.error('Get departments error:', error);
      res.status(500).json({ error: 'Server error fetching departments' });
    }
  },

  createDepartment: async (req, res) => {
    try {
      const { name, description } = req.body;

      const result = await runQuery(
        'INSERT INTO departments (name, description) VALUES (?, ?)',
        [name, description]
      );

      const departments = await getQuery('SELECT * FROM departments WHERE id = ?', [result.id]);

      res.status(201).json({
        message: 'Department created successfully',
        department: departments[0]
      });
    } catch (error) {
      console.error('Create department error:', error);
      res.status(500).json({ error: 'Server error creating department' });
    }
  },

  updateDepartment: async (req, res) => {
    try {
      const { id } = req.params;
      const { name, description, isActive } = req.body;

      const result = await runQuery(
        'UPDATE departments SET name = ?, description = ?, is_active = ? WHERE id = ?',
        [name, description, isActive, id]
      );

      if (result.changes === 0) {
        return res.status(404).json({ error: 'Department not found' });
      }

      const departments = await getQuery('SELECT * FROM departments WHERE id = ?', [id]);

      res.json({
        message: 'Department updated successfully',
        department: departments[0]
      });
    } catch (error) {
      console.error('Update department error:', error);
      res.status(500).json({ error: 'Server error updating department' });
    }
  },

  getRooms: async (req, res) => {
    try {
      const { available, departmentId } = req.query;

      let query = `
        SELECT r.*, d.name as department_name 
        FROM rooms r 
        LEFT JOIN departments d ON r.department_id = d.id 
        WHERE 1=1
      `;
      const params = [];

      if (available !== undefined) {
        query += ' AND r.is_available = ?';
        params.push(available === 'true' ? 1 : 0);
      }

      if (departmentId) {
        query += ' AND r.department_id = ?';
        params.push(departmentId);
      }

      query += ' ORDER BY r.room_number';

      const rooms = await getQuery(query, params);
      res.json(rooms);
    } catch (error) {
      console.error('Get rooms error:', error);
      res.status(500).json({ error: 'Server error fetching rooms' });
    }
  },

  createRoom: async (req, res) => {
    try {
      const { roomNumber, roomType, bedCount, availableBeds, features, departmentId } = req.body;

      const result = await runQuery(
        `INSERT INTO rooms (room_number, room_type, bed_count, available_beds, features, department_id) 
         VALUES (?, ?, ?, ?, ?, ?)`,
        [roomNumber, roomType, bedCount, availableBeds, JSON.stringify(features), departmentId]
      );

      const rooms = await getQuery(`
        SELECT r.*, d.name as department_name 
        FROM rooms r 
        LEFT JOIN departments d ON r.department_id = d.id 
        WHERE r.id = ?
      `, [result.id]);

      res.status(201).json({
        message: 'Room created successfully',
        room: rooms[0]
      });
    } catch (error) {
      console.error('Create room error:', error);
      res.status(500).json({ error: 'Server error creating room' });
    }
  },

  updateRoom: async (req, res) => {
    try {
      const { id } = req.params;
      const { roomNumber, roomType, bedCount, availableBeds, features, isAvailable, departmentId } = req.body;

      const result = await runQuery(
        `UPDATE rooms SET room_number = ?, room_type = ?, bed_count = ?, available_beds = ?, 
         features = ?, is_available = ?, department_id = ? WHERE id = ?`,
        [roomNumber, roomType, bedCount, availableBeds, JSON.stringify(features), isAvailable, departmentId, id]
      );

      if (result.changes === 0) {
        return res.status(404).json({ error: 'Room not found' });
      }

      const rooms = await getQuery(`
        SELECT r.*, d.name as department_name 
        FROM rooms r 
        LEFT JOIN departments d ON r.department_id = d.id 
        WHERE r.id = ?
      `, [id]);

      res.json({
        message: 'Room updated successfully',
        room: rooms[0]
      });
    } catch (error) {
      console.error('Update room error:', error);
      res.status(500).json({ error: 'Server error updating room' });
    }
  }
};

module.exports = settingsController;