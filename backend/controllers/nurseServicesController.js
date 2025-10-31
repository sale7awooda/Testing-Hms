const { runQuery, getQuery, getOne } = require('../config/database');

const nurseServicesController = {
  // Get all nurse services
  getNurseServices: async (req, res) => {
    try {
      const { is_active } = req.query;
      
      let query = 'SELECT * FROM nurse_services WHERE 1=1';
      const params = [];

      if (is_active !== undefined) {
        query += ' AND is_active = ?';
        params.push(is_active === 'true' ? 1 : 0);
      }

      query += ' ORDER BY service_name';

      const services = await getQuery(query, params);

      res.json({
        success: true,
        services
      });

    } catch (error) {
      console.error('❌ Get nurse services error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error fetching nurse services'
      });
    }
  },

  // Get nurse service by ID
  getNurseServiceById: async (req, res) => {
    try {
      const { id } = req.params;

      const service = await getOne('SELECT * FROM nurse_services WHERE id = ?', [id]);

      if (!service) {
        return res.status(404).json({
          success: false,
          error: 'Nurse service not found'
        });
      }

      res.json({
        success: true,
        service
      });

    } catch (error) {
      console.error('❌ Get nurse service by ID error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error fetching nurse service'
      });
    }
  },

  // Create nurse service
  createNurseService: async (req, res) => {
    try {
      const {
        service_name,
        service_code,
        description,
        base_fee,
        duration_minutes = 30,
        is_active = true
      } = req.body;

      if (!service_name || !service_code || base_fee === undefined) {
        return res.status(400).json({
          success: false,
          error: 'Service name, service code, and base fee are required'
        });
      }

      // Check if service code already exists
      const existingService = await getOne('SELECT id FROM nurse_services WHERE service_code = ?', [service_code]);
      if (existingService) {
        return res.status(400).json({
          success: false,
          error: 'Service code already exists'
        });
      }

      const result = await runQuery(
        `INSERT INTO nurse_services (service_name, service_code, description, base_fee, duration_minutes, is_active) 
         VALUES (?, ?, ?, ?, ?, ?)`,
        [service_name, service_code, description, base_fee, duration_minutes, is_active ? 1 : 0]
      );

      const newService = await getOne('SELECT * FROM nurse_services WHERE id = ?', [result.lastID]);

      res.status(201).json({
        success: true,
        message: 'Nurse service created successfully',
        service: newService
      });

    } catch (error) {
      console.error('❌ Create nurse service error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error creating nurse service'
      });
    }
  },

  // Update nurse service
  updateNurseService: async (req, res) => {
    try {
      const { id } = req.params;
      const updateData = req.body;

      const existingService = await getOne('SELECT id FROM nurse_services WHERE id = ?', [id]);
      if (!existingService) {
        return res.status(404).json({ 
          success: false,
          error: 'Nurse service not found' 
        });
      }

      const updateFields = [];
      const updateParams = [];

      const allowedFields = [
        'service_name', 'service_code', 'description', 'base_fee', 
        'duration_minutes', 'is_active'
      ];

      allowedFields.forEach(field => {
        if (updateData[field] !== undefined) {
          updateFields.push(`${field} = ?`);
          updateParams.push(updateData[field]);
        }
      });

      if (updateFields.length === 0) {
        return res.status(400).json({ 
          success: false,
          error: 'No valid fields to update' 
        });
      }

      updateFields.push('updated_at = datetime("now")');
      updateParams.push(id);

      const updateQuery = `UPDATE nurse_services SET ${updateFields.join(', ')} WHERE id = ?`;

      await runQuery(updateQuery, updateParams);

      const updatedService = await getOne('SELECT * FROM nurse_services WHERE id = ?', [id]);

      res.json({
        success: true,
        message: 'Nurse service updated successfully',
        service: updatedService
      });

    } catch (error) {
      console.error('❌ Update nurse service error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error updating nurse service'
      });
    }
  },

  // Delete nurse service (soft delete)
  deleteNurseService: async (req, res) => {
    try {
      const { id } = req.params;

      const existingService = await getOne('SELECT id FROM nurse_services WHERE id = ?', [id]);
      if (!existingService) {
        return res.status(404).json({ 
          success: false,
          error: 'Nurse service not found' 
        });
      }

      await runQuery(
        'UPDATE nurse_services SET is_active = 0, updated_at = datetime("now") WHERE id = ?',
        [id]
      );

      res.json({
        success: true,
        message: 'Nurse service deleted successfully'
      });

    } catch (error) {
      console.error('❌ Delete nurse service error:', error);
      res.status(500).json({
        success: false,
        error: 'Server error deleting nurse service'
      });
    }
  }
};

module.exports = nurseServicesController;