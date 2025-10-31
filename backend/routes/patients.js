const express = require('express');
const router = express.Router();
const patientController = require('../controllers/patientController');
const { authenticate } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

// Request logging middleware
const requestLogger = (req, res, next) => {
  console.log('🏥 Patients route accessed:', {
    method: req.method,
    path: req.path,
    query: req.query,
    user: req.user ? {
      id: req.user.id,
      username: req.user.username,
      role: req.user.role
    } : 'No user'
  });
  next();
};

router.use(requestLogger);

// Route definitions - CORRECT MODULE NAME 'patients'
const routes = [
  {
    path: '/stats/today',
    method: 'get',
    controller: patientController.getTodayStats,
    permissions: ['patients', 'view']
  },
  {
    path: '/stats/total',
    method: 'get', 
    controller: patientController.getTotalStats,
    permissions: ['patients', 'view']
  },
  {
    path: '/',
    method: 'post',
    controller: patientController.createPatient,
    permissions: ['patients', 'create']
  },
  {
    path: '/',
    method: 'get',
    controller: patientController.getPatients,
    permissions: ['patients', 'view']
  },
  {
    path: '/:id',
    method: 'get',
    controller: patientController.getPatient,
    permissions: ['patients', 'view']
  },
  {
    path: '/:id',
    method: 'put',
    controller: patientController.updatePatient,
    permissions: ['patients', 'edit']
  },
  {
    path: '/:id',
    method: 'delete',
    controller: patientController.deletePatient,
    permissions: ['patients', 'delete']
  }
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