const { getQuery } = require('../config/database');

const reportsController = {
  getDashboardStats: async (req, res) => {
    try {
      const today = new Date().toISOString().split('T')[0];
      const monthStart = new Date();
      monthStart.setDate(1);
      const monthStartStr = monthStart.toISOString().split('T')[0];

      // Total patients
      const patientStats = await getQuery(`
        SELECT 
          COUNT(*) as total_patients,
          COUNT(CASE WHEN type = 'inpatient' THEN 1 END) as inpatients,
          COUNT(CASE WHEN type = 'outpatient' THEN 1 END) as outpatients,
          COUNT(CASE WHEN type = 'emergency' THEN 1 END) as emergency_patients
        FROM patients
      `);

      // Today's appointments
      const appointmentStats = await getQuery(`
        SELECT 
          COUNT(*) as total_appointments,
          COUNT(CASE WHEN status = 'scheduled' THEN 1 END) as scheduled,
          COUNT(CASE WHEN status = 'completed' THEN 1 END) as completed,
          COUNT(CASE WHEN status = 'cancelled' THEN 1 END) as cancelled
        FROM appointments 
        WHERE DATE(appointment_date) = ?
      `, [today]);

      // Lab tests
      const labStats = await getQuery(`
        SELECT 
          COUNT(*) as total_tests,
          COUNT(CASE WHEN status = 'pending' THEN 1 END) as pending_tests,
          COUNT(CASE WHEN status = 'inProgress' THEN 1 END) as in_progress_tests,
          COUNT(CASE WHEN status = 'completed' THEN 1 END) as completed_tests
        FROM lab_tests
      `);

      // Financial stats
      const financialStats = await getQuery(`
        SELECT 
          COUNT(*) as total_bills,
          SUM(total_amount) as total_revenue,
          SUM(paid_amount) as total_collected,
          SUM(CASE WHEN is_paid = 1 THEN total_amount ELSE 0 END) as paid_amount
        FROM billing
        WHERE DATE(billing_date) >= ?
      `, [monthStartStr]);

      // Room occupancy
      const roomStats = await getQuery(`
        SELECT 
          COUNT(*) as total_rooms,
          SUM(bed_count) as total_beds,
          SUM(available_beds) as available_beds,
          SUM(bed_count - available_beds) as occupied_beds
        FROM rooms 
        WHERE is_available = 1
      `);

      res.json({
        patientStats: patientStats[0],
        appointmentStats: appointmentStats[0],
        labStats: labStats[0],
        financialStats: financialStats[0],
        roomStats: roomStats[0]
      });
    } catch (error) {
      console.error('Get dashboard stats error:', error);
      res.status(500).json({ error: 'Server error fetching dashboard stats' });
    }
  },

  getPatientReports: async (req, res) => {
    try {
      const { startDate, endDate, type } = req.query;

      let dateFilter = '';
      let typeFilter = '';
      const params = [];

      if (startDate && endDate) {
        dateFilter = 'AND DATE(created_at) BETWEEN ? AND ?';
        params.push(startDate, endDate);
      }

      if (type) {
        typeFilter = 'AND type = ?';
        params.push(type);
      }

      const patients = await getQuery(`
        SELECT 
          type,
          COUNT(*) as count,
          AVG(age) as average_age
        FROM patients 
        WHERE 1=1 ${dateFilter} ${typeFilter}
        GROUP BY type
        ORDER BY type
      `, params);

      const monthlyTrend = await getQuery(`
        SELECT 
          strftime('%Y-%m', created_at) as month,
          COUNT(*) as patient_count
        FROM patients 
        WHERE created_at >= date('now', '-12 months')
        GROUP BY strftime('%Y-%m', created_at)
        ORDER BY month
      `);

      res.json({
        summary: patients,
        monthlyTrend
      });
    } catch (error) {
      console.error('Get patient reports error:', error);
      res.status(500).json({ error: 'Server error fetching patient reports' });
    }
  },

  getFinancialReports: async (req, res) => {
    try {
      const { startDate, endDate } = req.query;

      let dateFilter = '';
      const params = [];

      if (startDate && endDate) {
        dateFilter = 'WHERE DATE(billing_date) BETWEEN ? AND ?';
        params.push(startDate, endDate);
      }

      const revenueByMonth = await getQuery(`
        SELECT 
          strftime('%Y-%m', billing_date) as month,
          COUNT(*) as bill_count,
          SUM(total_amount) as total_revenue,
          SUM(paid_amount) as collected_revenue
        FROM billing 
        ${dateFilter}
        GROUP BY strftime('%Y-%m', billing_date)
        ORDER BY month
      `, params);

      const revenueByService = await getQuery(`
        SELECT 
          bi.description as service,
          SUM(bi.quantity) as total_quantity,
          SUM(bi.total_price) as total_revenue
        FROM billing_items bi
        LEFT JOIN billing b ON bi.billing_id = b.id
        ${dateFilter.replace('billing', 'b')}
        GROUP BY bi.description
        ORDER BY total_revenue DESC
      `, params);

      const paymentMethods = await getQuery(`
        SELECT 
          payment_method,
          COUNT(*) as bill_count,
          SUM(total_amount) as total_amount,
          SUM(paid_amount) as paid_amount
        FROM billing 
        ${dateFilter}
        GROUP BY payment_method
        ORDER BY total_amount DESC
      `, params);

      res.json({
        revenueByMonth,
        revenueByService,
        paymentMethods
      });
    } catch (error) {
      console.error('Get financial reports error:', error);
      res.status(500).json({ error: 'Server error fetching financial reports' });
    }
  },

  getLabReports: async (req, res) => {
    try {
      const { startDate, endDate, category } = req.query;

      let dateFilter = '';
      let categoryFilter = '';
      const params = [];

      if (startDate && endDate) {
        dateFilter = 'AND DATE(lt.request_date) BETWEEN ? AND ?';
        params.push(startDate, endDate);
      }

      if (category) {
        categoryFilter = 'AND ltt.category = ?';
        params.push(category);
      }

      const testsByCategory = await getQuery(`
        SELECT 
          ltt.category,
          COUNT(*) as test_count,
          AVG(ltt.price) as average_price,
          SUM(ltt.price) as total_revenue
        FROM lab_tests lt
        LEFT JOIN lab_test_types ltt ON lt.test_type_id = ltt.id
        WHERE 1=1 ${dateFilter} ${categoryFilter}
        GROUP BY ltt.category
        ORDER BY test_count DESC
      `, params);

      const testsByStatus = await getQuery(`
        SELECT 
          status,
          COUNT(*) as count
        FROM lab_tests 
        WHERE 1=1 ${dateFilter}
        GROUP BY status
        ORDER BY status
      `, params);

      const popularTests = await getQuery(`
        SELECT 
          ltt.name as test_name,
          ltt.category,
          COUNT(*) as request_count,
          AVG(ltt.price) as average_price
        FROM lab_tests lt
        LEFT JOIN lab_test_types ltt ON lt.test_type_id = ltt.id
        WHERE 1=1 ${dateFilter}
        GROUP BY ltt.id, ltt.name, ltt.category
        ORDER BY request_count DESC
        LIMIT 10
      `, params);

      res.json({
        testsByCategory,
        testsByStatus,
        popularTests
      });
    } catch (error) {
      console.error('Get lab reports error:', error);
      res.status(500).json({ error: 'Server error fetching lab reports' });
    }
  },

  getAppointmentReports: async (req, res) => {
    try {
      const { startDate, endDate, doctorId } = req.query;

      let dateFilter = '';
      let doctorFilter = '';
      const params = [];

      if (startDate && endDate) {
        dateFilter = 'AND DATE(appointment_date) BETWEEN ? AND ?';
        params.push(startDate, endDate);
      }

      if (doctorId) {
        doctorFilter = 'AND doctor_id = ?';
        params.push(doctorId);
      }

      const appointmentsByStatus = await getQuery(`
        SELECT 
          status,
          COUNT(*) as count
        FROM appointments 
        WHERE 1=1 ${dateFilter} ${doctorFilter}
        GROUP BY status
        ORDER BY status
      `, params);

      const appointmentsByDoctor = await getQuery(`
        SELECT 
          u.full_name as doctor_name,
          d.name as department_name,
          COUNT(*) as total_appointments,
          COUNT(CASE WHEN a.status = 'completed' THEN 1 END) as completed,
          COUNT(CASE WHEN a.status = 'cancelled' THEN 1 END) as cancelled
        FROM appointments a
        LEFT JOIN users u ON a.doctor_id = u.id
        LEFT JOIN departments d ON u.department_id = d.id
        WHERE 1=1 ${dateFilter}
        GROUP BY a.doctor_id
        ORDER BY total_appointments DESC
      `, params);

      const monthlyTrend = await getQuery(`
        SELECT 
          strftime('%Y-%m', appointment_date) as month,
          COUNT(*) as appointment_count
        FROM appointments 
        WHERE appointment_date >= date('now', '-12 months') ${doctorFilter}
        GROUP BY strftime('%Y-%m', appointment_date)
        ORDER BY month
      `, doctorId ? [doctorId] : []);

      res.json({
        appointmentsByStatus,
        appointmentsByDoctor,
        monthlyTrend
      });
    } catch (error) {
      console.error('Get appointment reports error:', error);
      res.status(500).json({ error: 'Server error fetching appointment reports' });
    }
  }
};

module.exports = reportsController;