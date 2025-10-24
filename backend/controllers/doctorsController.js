// controllers/doctorsController.js
const { getQuery, getOne } = require('../config/database');

const doctorsController = {
  getAllDoctors: async (req, res) => {
    try {
      const doctors = await getQuery(`
        SELECT 
          d.*,
          u.full_name,
          u.email,
          u.phone,
          u.role,
          dep.name as department_name
        FROM doctors d
        JOIN users u ON d.user_id = u.id
        LEFT JOIN departments dep ON u.department_id = dep.id
        WHERE u.is_active = 1
        ORDER BY u.full_name
      `);
      
      res.json(doctors);
    } catch (error) {
      console.error('Get doctors error:', error);
      res.status(500).json({ 
        error: 'Server error fetching doctors',
        details: error.message 
      });
    }
  },

  getAvailableDoctors: async (req, res) => {
    try {
      const { date, time } = req.query;
      
      const doctors = await getQuery(`
        SELECT 
          d.*,
          u.full_name,
          u.email,
          u.phone,
          dep.name as department_name
        FROM doctors d
        JOIN users u ON d.user_id = u.id
        LEFT JOIN departments dep ON u.department_id = dep.id
        WHERE d.is_available = 1 
        AND u.is_active = 1
        ORDER BY u.full_name
      `);
      
      res.json(doctors);
    } catch (error) {
      console.error('Get available doctors error:', error);
      res.status(500).json({ 
        error: 'Server error fetching available doctors',
        details: error.message 
      });
    }
  }
};

module.exports = doctorsController;