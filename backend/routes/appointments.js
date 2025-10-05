const express = require('express');
const router = express.Router();
const appointmentController = require('../controllers/appointmentController');
const { authMiddleware } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

router.post('/', authMiddleware, checkPermission('appointments', 'create'), appointmentController.createAppointment);
router.get('/', authMiddleware, checkPermission('appointments', 'view'), appointmentController.getAppointments);
router.get('/available-slots', authMiddleware, checkPermission('appointments', 'view'), appointmentController.getAvailableSlots);
router.get('/:id', authMiddleware, checkPermission('appointments', 'view'), appointmentController.getAppointment);
router.put('/:id', authMiddleware, checkPermission('appointments', 'edit'), appointmentController.updateAppointment);
router.delete('/:id', authMiddleware, checkPermission('appointments', 'delete'), appointmentController.deleteAppointment);

module.exports = router;