const express = require('express');
const router = express.Router();
const medicalStaffController = require('../controllers/medicalStaffController');
const { authenticate } = require('../middleware/auth');
const { checkPermission } = require('../middleware/permissions');

// Request logging middleware
const requestLogger = (req, res, next) => {
  console.log('👨‍⚕️ Medical Staff route accessed:', {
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

// Route definitions - UPDATED MODULE NAME TO 'hr' (since medical staff is under HR in Flutter)
const routes = [
  {
    path: '/',
    method: 'get',
    controller: medicalStaffController.getMedicalStaff,
    permissions: ['patients', 'view']
  },
  {
    path: '/available',
    method: 'get',
    controller: medicalStaffController.getAvailableMedicalStaff,
    permissions: ['patients', 'view']
  },
  {
    path: '/:id',
    method: 'get',
    controller: medicalStaffController.getMedicalStaffById,
    permissions: ['patients', 'view']
  },
  {
    path: '/',
    method: 'post',
    controller: medicalStaffController.createMedicalStaff,
    permissions: ['hr', 'create']
  },
  {
    path: '/:id',
    method: 'put',
    controller: medicalStaffController.updateMedicalStaff,
    permissions: ['hr', 'edit']
  },
  {
    path: '/:id',
    method: 'delete',
    controller: medicalStaffController.deleteMedicalStaff,
    permissions: ['hr', 'delete']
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