const prisma = require('../config/prisma');

// Ambil daftar layanan milik outlet sendiri (untuk Owner & Staff)
const getMyServices = async (req, res) => {
    try {
        const services = await prisma.service.findMany({
            where: { tenantId: req.user.tenantId },
            orderBy: { createdAt: 'desc' },
        });

        res.json({
            status: 'OK',
            data: services,
        });
    } catch (error) {
        res.status(500).json({
            status: 'ERROR',
            message: 'Gagal mengambil daftar layanan.',
            error: error.message,
        });
    }
};

// Ambil daftar layanan aktif dari outlet tertentu (untuk Customer saat memilih laundry)
const getPublicServicesByTenant = async (req, res) => {
    try {
        const { tenantId } = req.params;

        const services = await prisma.service.findMany({
            where: {
                tenantId,
                isActive: true,
            },
            orderBy: { name: 'asc' },
        });

        res.json({
            status: 'OK',
            data: services,
        });
    } catch (error) {
        res.status(500).json({
            status: 'ERROR',
            message: 'Gagal mengambil layanan outlet.',
            error: error.message,
        });
    }
};

// Tambah layanan baru (Khusus OWNER)
const createService = async (req, res) => {
    try {
        const { name, price, unit, estimatedHours } = req.body;

        if (!name || price === undefined) {
            return res.status(400).json({
                status: 'ERROR',
                message: 'Nama layanan dan harga wajib diisi.',
            });
        }

        const service = await prisma.service.create({
            data: {
                tenantId: req.user.tenantId,
                name,
                price: Number(price),
                unit: unit === 'PCS' ? 'PCS' : 'KG',
                estimatedHours: estimatedHours ? Number(estimatedHours) : 24,
            },
        });

        res.status(201).json({
            status: 'OK',
            message: 'Layanan berhasil ditambahkan.',
            data: service,
        });
    } catch (error) {
        res.status(500).json({
            status: 'ERROR',
            message: 'Gagal menambahkan layanan.',
            error: error.message,
        });
    }
};

// Ubah layanan (Khusus OWNER, terisolasi per tenantId)
const updateService = async (req, res) => {
    try {
        const { id } = req.params;
        const { name, price, unit, estimatedHours, isActive } = req.body;

        // Pastikan layanan benar-benar milik outlet ini
        const existing = await prisma.service.findFirst({
            where: { id, tenantId: req.user.tenantId },
        });

        if (!existing) {
            return res.status(404).json({
                status: 'ERROR',
                message: 'Layanan tidak ditemukan di outlet Anda.',
            });
        }

        const updated = await prisma.service.update({
            where: { id },
            data: {
                name: name ?? existing.name,
                price: price !== undefined ? Number(price) : existing.price,
                unit: unit ?? existing.unit,
                estimatedHours: estimatedHours !== undefined ? Number(estimatedHours) : existing.estimatedHours,
                isActive: isActive !== undefined ? Boolean(isActive) : existing.isActive,
            },
        });

        res.json({
            status: 'OK',
            message: 'Layanan berhasil diperbarui.',
            data: updated,
        });
    } catch (error) {
        res.status(500).json({
            status: 'ERROR',
            message: 'Gagal memperbarui layanan.',
            error: error.message,
        });
    }
};

module.exports = {
    getMyServices,
    getPublicServicesByTenant,
    createService,
    updateService,
};