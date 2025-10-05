const express = require('express');
const router = express.Router();
const laboratoryController = require('../controllers/laboratoryController');
const { authMiddleware } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

// Test Types
router.post('/test-types', authMiddleware, checkPermission('laboratory', 'create'), laboratoryController.createTestType);
router.get('/test-types', authMiddleware, checkPermission('laboratory', 'view'), laboratoryController.getTestTypes);
router.put('/test-types/:id', authMiddleware, checkPermission('laboratory', 'edit'), laboratoryController.updateTestType);

// Lab Tests
router.post('/tests', authMiddleware, checkPermission('laboratory', 'create'), laboratoryController.createLabTest);
router.get('/tests', authMiddleware, checkPermission('laboratory', 'view'), laboratoryController.getLabTests);
router.get('/tests/:id', authMiddleware, checkPermission('laboratory', 'view'), laboratoryController.getLabTest);
router.put('/tests/:id', authMiddleware, checkPermission('laboratory', 'edit'), laboratoryController.updateLabTest);
router.get('/categories', authMiddleware, checkPermission('laboratory', 'view'), laboratoryController.getTestCategories);

module.exports = router;