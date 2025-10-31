// routes/appointments.js - UPDATED WITH BILLING INTEGRATION
const express = require('express');
const router = express.Router();
const appointmentController = require('../controllers/appointmentController');
const { authenticate } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

// Request logging middleware
const requestLogger = (req, res, next) => {
  console.log('📅 Appointments route accessed:', {
    method: req.method,
    path: req.path,
    user: req.user ? {
      id: req.user.id,
      username: req.user.username,
      role: req.user.role
    } : 'No user'
  });
  next();
};

router.use(requestLogger);

// Route definitions - UPDATED WITH BILLING INTEGRATION
const routes = [
  // GET Routes - View permissions
  {
    path: '/',
    method: 'get',
    controller: appointmentController.getAppointments,
    permissions: ['appointments', 'view']
  },
  {
    path: '/stats',
    method: 'get',
    controller: appointmentController.getAppointmentStats,
    permissions: ['appointments', 'view']
  },
  {
    path: '/patient-history/:patient_id',
    method: 'get',
    controller: appointmentController.getPatientHistory,
    permissions: ['appointments', 'view']
  },
  {
    path: '/:id',
    method: 'get',
    controller: appointmentController.getAppointmentById,
    permissions: ['appointments', 'view']
  },
  // NEW ROUTE: Get appointment with bill information
  {
    path: '/:id/with-bill',
    method: 'get',
    controller: appointmentController.getAppointmentWithBill,
    permissions: ['appointments', 'view']
  },
  
  // POST Routes - Create permissions
  {
    path: '/',
    method: 'post',
    controller: appointmentController.createAppointment,
    permissions: ['appointments', 'create']
  },
  
  // PUT Routes - Edit permissions
  {
    path: '/:id',
    method: 'put',
    controller: appointmentController.updateAppointment,
    permissions: ['appointments', 'edit']
  },
  {
    path: '/:id/status',
    method: 'put',
    controller: appointmentController.updateAppointmentStatus,
    permissions: ['appointments', 'edit']
  },
];

// Register routes
routes.forEach(route => {
  const middlewares = [authenticate];
  
  if (route.permissions) {
    middlewares.push(checkPermission(...route.permissions));
  }
  
  middlewares.push(route.controller);
  
  router[route.method](route.path, ...middlewares);
});

module.exports = router;