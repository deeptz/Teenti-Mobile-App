package com.teenti.app.data.model

data class DashboardMetrics(
    val totalRevenue: Double,
    val totalOrders: Int,
    val pendingShipments: Int,
    val lowStockAlerts: Int,
    val activeCustomers: Int
)
