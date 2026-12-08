require('dotenv').config();
const express = require('express');
const cors = require('cors');
const prisma = require('./config/prisma');
const authRoutes = require('./routes/authRoutes');
const serviceRoutes = require('./routes/serviceRoutes');
const staffRoutes = require('./routes/staffRoutes');
const orderRoutes = require('./routes/orderRoutes');
const tenantRoutes = require('./routes/tenantRoutes');

const app = express();
const PORT = process.env.PORT || 5000;

app.use(cors());
app.use(express.json());

app.get('/api/health', async (req, res) => {
    try {
        await prisma.$queryRaw`SELECT 1`;
        res.json({
            status: 'OK',
            message: 'LaundryTrack API & PostgreSQL terhubung!',
        });
    } catch (error) {
        res.status(500).json({
            status: 'ERROR',
            message: 'Gagal terhubung ke database',
            error: error.message,
        });
    }
});

// Routes Utama
app.use('/api/auth', authRoutes);
app.use('/api/services', serviceRoutes);
app.use('/api/staff', staffRoutes);
app.use('/api/orders', orderRoutes);
app.use('/api/tenants', tenantRoutes);

app.listen(PORT, () => {
    console.log(`Server LaundryTrack berjalan di http://localhost:${PORT}`);
});
