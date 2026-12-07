package com.teenti.app.data.model

data class Order(
    val id: String,
    val customerName: String,
    val amount: Double,
    val status: OrderStatus,
    val date: String,
    val itemsCount: Int
)

enum class OrderStatus {
    COMPLETED,
    PROCESSING,
    PENDING,
    CANCELLED
}
