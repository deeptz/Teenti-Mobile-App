package com.teenti.app.data.repository

import com.teenti.app.core.network.ApiResult
import com.teenti.app.data.model.DashboardMetrics
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flow

class DashboardRepository {
    fun getDashboardMetrics(): Flow<ApiResult<DashboardMetrics>> = flow {
        emit(ApiResult.Loading)
        val mockData = DashboardMetrics(
            totalRevenue = 24850.75,
            totalOrders = 342,
            pendingShipments = 18,
            lowStockAlerts = 5,
            activeCustomers = 1290
        )
        emit(ApiResult.Success(mockData))
    }
}
