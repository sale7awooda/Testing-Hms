const express = require('express');
const router = express.Router();
const billingController = require('../controllers/billingController');
const { authenticate, authorize } = require('../middleware/auth');

// All routes require authentication
router.use(authenticate);

// Bill generation routes
router.post('/generate-from-appointment',
    authorize(['accountant', 'admin', 'receptionist']),
    billingController.generateBillFromAppointment
);

router.post('/manual-bill',
    authorize(['accountant', 'admin']),
    billingController.createManualBill
);

// Combined appointment payment processing
router.post('/process-appointment-payment',
    authorize(['accountant', 'admin', 'receptionist']),
    billingController.processAppointmentPayment
);

// Bills management routes
router.get('/bills',
    authorize(['accountant', 'admin', 'receptionist', 'manager']),
    billingController.getBills
);

router.get('/bills/:id/details',
    authorize(['accountant', 'admin', 'receptionist', 'manager']),
    billingController.getBillDetails
);

router.put('/bills/:id',
    authorize(['accountant', 'admin']),
    billingController.updateBill
);

router.post('/bills/:id/payment',
    authorize(['accountant', 'admin', 'receptionist']),
    billingController.processPayment
);

router.post('/bills/:id/refund',
    authorize(['accountant', 'admin']),
    billingController.processRefund
);

// Treasury routes
router.get('/treasury/dashboard',
    authorize(['accountant', 'admin', 'manager']),
    billingController.getTreasuryDashboard
);

router.post('/treasury/expenses',
    authorize(['accountant', 'admin']),
    billingController.recordExpense
);

// Cash drawer management
router.post('/cash-drawer/open',
    authorize(['accountant', 'admin', 'receptionist']),
    billingController.openCashDrawer
);

router.post('/cash-drawer/close',
    authorize(['accountant', 'admin', 'receptionist']),
    billingController.closeCashDrawer
);

// Appointments for billing
router.get('/appointments/without-bills',
    authorize(['accountant', 'admin', 'receptionist']),
    billingController.getAppointmentsForBilling
);

// Insurance claims routes
router.get('/insurance-claims',
    authorize(['accountant', 'admin', 'manager']),
    billingController.getInsuranceClaims
);

router.put('/insurance-claims/:id',
    authorize(['accountant', 'admin']),
    billingController.updateInsuranceClaim
);

// Statistics
router.get('/stats',
    authorize(['accountant', 'admin', 'manager', 'receptionist']),
    billingController.getBillingStats
);

module.exports = router;