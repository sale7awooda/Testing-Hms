const { runQuery, getQuery, getOne } = require('../config/database');

const appointmentController = {
  createAppointment: async (req, res) => {
    try {
      const {
        patientId, doctorId, roomId, appointmentDate, duration = 20, reason
      } = req.body;

      const result = await runQuery(
        `INSERT INTO appointments (patient_id, doctor_id, room_id, appointment_date, duration, reason) 
         VALUES (?, ?, ?, ?, ?, ?)`,
        [patientId, doctorId, roomId, appointmentDate, duration, reason]
      );

      // Get created appointment with details
      const appointments = await getQuery(`
        SELECT a.*, p.full_name as patient_name, u.full_name as doctor_name, r.room_number
        FROM appointments a
        LEFT JOIN patients p ON a.patient_id = p.id
        LEFT JOIN users u ON a.doctor_id = u.id
        LEFT JOIN rooms r ON a.room_id = r.id
        WHERE a.id = ?
      `, [result.id]);

      res.status(201).json({
        message: 'Appointment created successfully',
        appointment: appointments[0]
      });
    } catch (error) {
      console.error('Create appointment error:', error);
      res.status(500).json({ error: 'Server error creating appointment' });
    }
  },

  getAppointments: async (req, res) => {
    try {
      const { date, doctorId, status, page = 1, limit = 50 } = req.query;
      const offset = (page - 1) * limit;

      let query = `
        SELECT a.*, p.full_name as patient_name, p.phone as patient_phone, 
               u.full_name as doctor_name, r.room_number
        FROM appointments a
        LEFT JOIN patients p ON a.patient_id = p.id
        LEFT JOIN users u ON a.doctor_id = u.id
        LEFT JOIN rooms r ON a.room_id = r.id
        WHERE 1=1
      `;
      let countQuery = `
        SELECT COUNT(*) as total 
        FROM appointments a 
        WHERE 1=1
      `;
      const params = [];

      if (date) {
        const startDate = new Date(date);
        const endDate = new Date(startDate);
        endDate.setDate(endDate.getDate() + 1);
        
        query += ` AND a.appointment_date >= ? AND a.appointment_date < ?`;
        countQuery += ` AND a.appointment_date >= ? AND a.appointment_date < ?`;
        params.push(startDate.toISOString(), endDate.toISOString());
      }

      if (doctorId) {
        query += ` AND a.doctor_id = ?`;
        countQuery += ` AND a.doctor_id = ?`;
        params.push(doctorId);
      }

      if (status) {
        query += ` AND a.status = ?`;
        countQuery += ` AND a.status = ?`;
        params.push(status);
      }

      query += ` ORDER BY a.appointment_date LIMIT ? OFFSET ?`;
      params.push(parseInt(limit), offset);

      const appointments = await getQuery(query, params);
      const countResult = await getQuery(countQuery, params.slice(0, params.length - 2));

      res.json({
        appointments,
        pagination: {
          page: parseInt(page),
          limit: parseInt(limit),
          total: countResult[0].total,
          pages: Math.ceil(countResult[0].total / limit)
        }
      });
    } catch (error) {
      console.error('Get appointments error:', error);
      res.status(500).json({ error: 'Server error fetching appointments' });
    }
  },

  getAppointment: async (req, res) => {
    try {
      const { id } = req.params;

      const appointments = await getQuery(`
        SELECT a.*, p.full_name as patient_name, p.phone as patient_phone, p.age as patient_age,
               u.full_name as doctor_name, r.room_number, r.room_type
        FROM appointments a
        LEFT JOIN patients p ON a.patient_id = p.id
        LEFT JOIN users u ON a.doctor_id = u.id
        LEFT JOIN rooms r ON a.room_id = r.id
        WHERE a.id = ?
      `, [id]);

      if (appointments.length === 0) {
        return res.status(404).json({ error: 'Appointment not found' });
      }

      res.json(appointments[0]);
    } catch (error) {
      console.error('Get appointment error:', error);
      res.status(500).json({ error: 'Server error fetching appointment' });
    }
  },

  updateAppointment: async (req, res) => {
    try {
      const { id } = req.params;
      const {
        patientId, doctorId, roomId, appointmentDate, duration, reason, status
      } = req.body;

      const result = await runQuery(
        `UPDATE appointments SET 
         patient_id = ?, doctor_id = ?, room_id = ?, appointment_date = ?, 
         duration = ?, reason = ?, status = ?, updated_at = datetime("now")
         WHERE id = ?`,
        [patientId, doctorId, roomId, appointmentDate, duration, reason, status, id]
      );

      if (result.changes === 0) {
        return res.status(404).json({ error: 'Appointment not found' });
      }

      const appointments = await getQuery(`
        SELECT a.*, p.full_name as patient_name, u.full_name as doctor_name, r.room_number
        FROM appointments a
        LEFT JOIN patients p ON a.patient_id = p.id
        LEFT JOIN users u ON a.doctor_id = u.id
        LEFT JOIN rooms r ON a.room_id = r.id
        WHERE a.id = ?
      `, [id]);

      res.json({
        message: 'Appointment updated successfully',
        appointment: appointments[0]
      });
    } catch (error) {
      console.error('Update appointment error:', error);
      res.status(500).json({ error: 'Server error updating appointment' });
    }
  },

  deleteAppointment: async (req, res) => {
    try {
      const { id } = req.params;

      const result = await runQuery('DELETE FROM appointments WHERE id = ?', [id]);

      if (result.changes === 0) {
        return res.status(404).json({ error: 'Appointment not found' });
      }

      res.json({ message: 'Appointment deleted successfully' });
    } catch (error) {
      console.error('Delete appointment error:', error);
      res.status(500).json({ error: 'Server error deleting appointment' });
    }
  },

  getAvailableSlots: async (req, res) => {
    try {
      const { date, doctorId } = req.query;
      
      if (!date || !doctorId) {
        return res.status(400).json({ error: 'Date and doctorId are required' });
      }

      const startDate = new Date(date);
      const endDate = new Date(startDate);
      endDate.setDate(endDate.getDate() + 1);

      // Get existing appointments for the doctor on that day
      const appointments = await getQuery(`
        SELECT appointment_date, duration 
        FROM appointments 
        WHERE doctor_id = ? AND appointment_date >= ? AND appointment_date < ? AND status != 'cancelled'
      `, [doctorId, startDate.toISOString(), endDate.toISOString()]);

      // Generate available slots (every 20 minutes from 8 AM to 6 PM)
      const availableSlots = [];
      const startTime = new Date(startDate);
      startTime.setHours(8, 0, 0, 0); // 8:00 AM
      const endTime = new Date(startDate);
      endTime.setHours(18, 0, 0, 0); // 6:00 PM

      const slotDuration = 20; // minutes

      for (let time = new Date(startTime); time < endTime; time.setMinutes(time.getMinutes() + slotDuration)) {
        const slotTime = new Date(time);
        const isBooked = appointments.some(apt => {
          const aptTime = new Date(apt.appointment_date);
          return Math.abs(aptTime - slotTime) < slotDuration * 60 * 1000;
        });

        if (!isBooked) {
          availableSlots.push({
            time: slotTime.toISOString(),
            display: slotTime.toLocaleTimeString('en-US', { hour: '2-digit', minute: '2-digit' })
          });
        }
      }

      res.json({ availableSlots });
    } catch (error) {
      console.error('Get available slots error:', error);
      res.status(500).json({ error: 'Server error fetching available slots' });
    }
  }
};

module.exports = appointmentController;