// routes/billingRoutes.js - SEPARATED FROM APPOINTMENTS
const express = require('express');
const router = express.Router();
const billingController = require('../controllers/billingController');
const { authenticate, authorize } = require('../middleware/auth');

// All routes require authentication
router.use(authenticate);

// Bill generation routes
router.post('/generate-from-appointment', authorize(['accountant', 'admin', 'receptionist']), billingController.generateBillFromAppointment);
router.post('/manual-bill', authorize(['accountant', 'admin']), billingController.createManualBill);

// Bills routes
router.get('/bills', billingController.getBills);
router.get('/bills/:id/details', billingController.getBillDetails);
router.post('/bills/:id/payment', authorize(['accountant', 'admin', 'receptionist']), billingController.processPayment);
router.post('/bills/:id/refund', authorize(['accountant', 'admin']), billingController.processRefund);

// Insurance claims routes
router.get('/insurance-claims', billingController.getInsuranceClaims);
router.put('/insurance-claims/:id', billingController.updateInsuranceClaim);

// Statistics
router.get('/stats', billingController.getBillingStats);

module.exports = router;