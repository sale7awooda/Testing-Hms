const express = require('express');
const router = express.Router();
const medicalProfessionalsController = require('../controllers/medicalProfessionalsController');
const { authMiddleware } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

// Apply auth middleware to all routes
router.use(authMiddleware);

// GET routes - accessible to all authenticated users for basic data
router.get('/', medicalProfessionalsController.getMedicalStaff);
router.get('/available-doctors', medicalProfessionalsController.getAvailableDoctors);
router.get('/available-nurses', medicalProfessionalsController.getAvailableNurses);

// POST, PUT, DELETE routes - require specific permissions
router.post('/', checkPermission('hr', 'create'), medicalProfessionalsController.createMedicalStaff);
router.put('/:id', checkPermission('hr', 'edit'), medicalProfessionalsController.updateMedicalStaff);

module.exports = router;