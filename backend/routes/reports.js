const express = require('express');
const router = express.Router();
const reportsController = require('../controllers/reportsController');
const { authMiddleware } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

router.get('/dashboard-stats', authMiddleware, checkPermission('reports', 'view'), reportsController.getDashboardStats);
router.get('/patients', authMiddleware, checkPermission('reports', 'view'), reportsController.getPatientReports);
router.get('/financial', authMiddleware, checkPermission('reports', 'view'), reportsController.getFinancialReports);
router.get('/laboratory', authMiddleware, checkPermission('reports', 'view'), reportsController.getLabReports);
router.get('/appointments', authMiddleware, checkPermission('reports', 'view'), reportsController.getAppointmentReports);

module.exports = router;