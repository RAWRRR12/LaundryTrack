const express = require('express');
const router = express.Router();
const {
    registerOwner,
    registerCustomer,
    login,
    getMe,
    updateProfile,
} = require('../controllers/authController');
const { authenticate } = require('../middlewares/authMiddleware');

router.post('/register-owner', registerOwner);
router.post('/register-customer', registerCustomer);
router.post('/login', login);
router.get('/me', authenticate, getMe);
router.put('/profile', authenticate, updateProfile);

module.exports = router;
