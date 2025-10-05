const express = require('express');
const router = express.Router();
const patientController = require('../controllers/patientController');
const { authMiddleware } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

router.post('/', authMiddleware, checkPermission('patients', 'create'), patientController.createPatient);
router.get('/', authMiddleware, checkPermission('patients', 'view'), patientController.getPatients);
router.get('/:id', authMiddleware, checkPermission('patients', 'view'), patientController.getPatient);
router.put('/:id', authMiddleware, checkPermission('patients', 'edit'), patientController.updatePatient);
router.delete('/:id', authMiddleware, checkPermission('patients', 'delete'), patientController.deletePatient);

module.exports = router;