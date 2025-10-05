const express = require('express');
const router = express.Router();
const hrController = require('../controllers/hrController');
const { authMiddleware } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

// Employees
router.post('/employees', authMiddleware, checkPermission('hr', 'create'), hrController.createEmployee);
router.get('/employees', authMiddleware, checkPermission('hr', 'view'), hrController.getEmployees);

// Attendance
router.post('/attendance', authMiddleware, checkPermission('hr', 'create'), hrController.markAttendance);
router.get('/attendance', authMiddleware, checkPermission('hr', 'view'), hrController.getAttendance);
router.put('/attendance/:id', authMiddleware, checkPermission('hr', 'edit'), hrController.updateAttendance);
router.get('/attendance/summary', authMiddleware, checkPermission('hr', 'view'), hrController.getAttendanceSummary);

module.exports = router;