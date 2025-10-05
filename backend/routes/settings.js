const express = require('express');
const router = express.Router();
const settingsController = require('../controllers/settingsController');
const { authMiddleware } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

// System Settings
router.get('/system', authMiddleware, checkPermission('settings', 'view'), settingsController.getSystemSettings);
router.put('/system', authMiddleware, checkPermission('settings', 'edit'), settingsController.updateSystemSettings);

// Departments
router.get('/departments', authMiddleware, checkPermission('settings', 'view'), settingsController.getDepartments);
router.post('/departments', authMiddleware, checkPermission('settings', 'create'), settingsController.createDepartment);
router.put('/departments/:id', authMiddleware, checkPermission('settings', 'edit'), settingsController.updateDepartment);

// Rooms
router.get('/rooms', authMiddleware, checkPermission('settings', 'view'), settingsController.getRooms);
router.post('/rooms', authMiddleware, checkPermission('settings', 'create'), settingsController.createRoom);
router.put('/rooms/:id', authMiddleware, checkPermission('settings', 'edit'), settingsController.updateRoom);

module.exports = router;