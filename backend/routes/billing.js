// const express = require('express');
// const router = express.Router();
// const billingController = require('../controllers/billingController');
// const { authMiddleware } = require('../middleware/auth');
// const { checkPermission } = require('../middleware/permissions');

// router.post('/', authMiddleware, checkPermission('billing', 'create'), billingController.createBilling);
// router.get('/', authMiddleware, checkPermission('billing', 'view'), billingController.getBillings);
// router.get('/financial-summary', authMiddleware, checkPermission('billing', 'view'), billingController.getFinancialSummary);
// router.get('/:id', authMiddleware, checkPermission('billing', 'view'), billingController.getBilling);
// router.put('/:id/payment', authMiddleware, checkPermission('billing', 'edit'), billingController.updateBillingPayment);
// router.delete('/:id', authMiddleware, checkPermission('billing', 'delete'), billingController.deleteBilling);

// module.exports = router;