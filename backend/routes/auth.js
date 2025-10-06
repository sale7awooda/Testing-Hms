const express = require('express');
const router = express.Router();
const authController = require('../controllers/authController');
const { authMiddleware } = require('../middleware/auth');

router.post('/login', authController.login);
router.post('/users', authMiddleware, authController.createUser);
router.get('/users', authMiddleware, authController.getUsers);
router.get('/me', authMiddleware, authController.getCurrentUser);

module.exports = router;
