const express = require('express');
const router = express.Router();
const appointmentController = require('../controllers/appointmentController');
const { authMiddleware } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

// Debug logging
console.log('🔍 Appointment Controller:', appointmentController);
console.log('🔍 getAppointments method:', appointmentController.getAppointments);
console.log('🔍 All methods:', Object.keys(appointmentController));

// Apply auth middleware to all routes
router.use(authMiddleware);

// GET routes
router.get('/', checkPermission('appointments', 'view'), appointmentController.getAppointments);
router.get('/stats', checkPermission('appointments', 'view'), appointmentController.getAppointmentStats);
router.get('/patient-history/:patient_id', checkPermission('patients', 'view'), appointmentController.getPatientHistory);
router.get('/:id', checkPermission('appointments', 'view'), appointmentController.getAppointmentById);

// POST routes
router.post('/', checkPermission('appointments', 'create'), appointmentController.createAppointment);

// PUT routes - status updates with specific permission checks
router.put('/:id/status', checkPermission('appointments', 'edit'), appointmentController.updateAppointmentStatus);

module.exports = router;