package com.teenti.app.data.repository

import com.teenti.app.core.network.ApiResult
import com.teenti.app.data.model.Product
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flow

class InventoryRepository {
    fun getProducts(): Flow<ApiResult<List<Product>>> = flow {
        emit(ApiResult.Loading)
        val mockProducts = listOf(
            Product("PROD-001", "Wireless Barcode Scanner", "SKU-9901", 129.99, 42, "Hardware"),
            Product("PROD-002", "Thermal Receipt Printer", "SKU-9902", 249.50, 15, "Hardware"),
            Product("PROD-003", "POS Terminal Stand", "SKU-9903", 89.00, 3, "Accessories"),
            Product("PROD-004", "Receipt Paper Roll 50pk", "SKU-9904", 45.00, 120, "Supplies"),
            Product("PROD-005", "NFC Card Reader", "SKU-9905", 79.99, 2, "Hardware")
        )
        emit(ApiResult.Success(mockProducts))
    }
}
