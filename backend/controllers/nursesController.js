// controllers/nursesController.js
const { getQuery } = require('../config/database');

const nursesController = {
  getAllNurses: async (req, res) => {
    try {
      const nurses = await getQuery(`
        SELECT 
          n.*,
          u.full_name,
          u.email,
          u.phone,
          u.role
        FROM nurses n
        JOIN users u ON n.user_id = u.id
        WHERE u.is_active = 1
        ORDER BY u.full_name
      `);
      
      res.json(nurses);
    } catch (error) {
      console.error('Get nurses error:', error);
      res.status(500).json({ 
        error: 'Server error fetching nurses',
        details: error.message 
      });
    }
  }
};

module.exports = nursesController;