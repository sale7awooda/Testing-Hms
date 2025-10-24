// routes/medicalStaff.js - NEW UNIFIED ROUTES
const express = require('express');
const router = express.Router();
const medicalStaffController = require('../controllers/medicalStaffController');
const { authMiddleware } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

// Apply auth middleware to all routes
router.use(authMiddleware);

// GET routes
router.get('/', checkPermission('hr', 'view'), medicalStaffController.getAllMedicalStaff);
router.get('/available', medicalStaffController.getAvailableMedicalStaff);
router.get('/types', medicalStaffController.getStaffTypes);
router.get('/stats', checkPermission('hr', 'view'), medicalStaffController.getStaffStats);
router.get('/:id', checkPermission('hr', 'view'), medicalStaffController.getMedicalStaffById);

// POST routes
router.post('/', checkPermission('hr', 'create'), medicalStaffController.createMedicalStaff);

// PUT routes
router.put('/:id', checkPermission('hr', 'edit'), medicalStaffController.updateMedicalStaff);

module.exports = router;