package com.teenti.app.data.repository

import com.teenti.app.core.network.ApiResult
import com.teenti.app.data.model.Order
import com.teenti.app.data.model.OrderStatus
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flow

class OrdersRepository {
    fun getOrders(): Flow<ApiResult<List<Order>>> = flow {
        emit(ApiResult.Loading)
        val mockOrders = listOf(
            Order("ORD-9021", "Acme Logistics", 1250.00, OrderStatus.PROCESSING, "2026-03-30", 12),
            Order("ORD-9020", "Global Retail Inc", 840.50, OrderStatus.COMPLETED, "2026-03-29", 5),
            Order("ORD-9019", "Tech Solutions", 3100.00, OrderStatus.PENDING, "2026-03-29", 25),
            Order("ORD-9018", "Nexus Corp", 450.00, OrderStatus.COMPLETED, "2026-03-28", 2),
            Order("ORD-9017", "Apex Systems", 920.00, OrderStatus.CANCELLED, "2026-03-27", 8)
        )
        emit(ApiResult.Success(mockOrders))
    }
}
