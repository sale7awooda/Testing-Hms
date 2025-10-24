const express = require('express');
const router = express.Router();
const admissionController = require('../controllers/admissionController');
const { authMiddleware } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

// Request logging middleware
const requestLogger = (req, res, next) => {
  console.log('🏥 Admissions route accessed:', {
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

// Route definitions
const routes = [
  {
    path: '/stats',
    method: 'get',
    controller: admissionController.getAdmissionStats,
    permissions: ['admissions', 'view']
  },
  {
    path: '/',
    method: 'post',
    controller: admissionController.createAdmission,
    permissions: ['admissions', 'create']
  },
  {
    path: '/',
    method: 'get',
    controller: admissionController.getAdmissions,
    permissions: ['admissions', 'view']
  },
  {
    path: '/:id/discharge',
    method: 'put',
    controller: admissionController.dischargePatient,
    permissions: ['admissions', 'edit']
  }
];

// Register routes
routes.forEach(route => {
  const middlewares = [authMiddleware];
  
  if (route.permissions) {
    middlewares.push(checkPermission(...route.permissions));
  }
  
  middlewares.push(route.controller);
  
  router[route.method](route.path, ...middlewares);
});

module.exports = router;