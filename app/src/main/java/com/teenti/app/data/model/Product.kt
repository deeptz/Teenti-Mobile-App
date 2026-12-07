package com.teenti.app.data.model

data class Product(
    val id: String,
    val name: String,
    val sku: String,
    val price: Double,
    val stockQuantity: Int,
    val category: String
)
