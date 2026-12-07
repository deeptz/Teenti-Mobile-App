package com.teenti.app.features.inventory

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.teenti.app.core.network.ApiResult
import com.teenti.app.data.model.Product
import com.teenti.app.data.repository.InventoryRepository
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch

class InventoryViewModel(
    private val repository: InventoryRepository = InventoryRepository()
) : ViewModel() {

    private val _productsState = MutableStateFlow<ApiResult<List<Product>>>(ApiResult.Loading)
    val productsState: StateFlow<ApiResult<List<Product>>> = _productsState

    init {
        loadProducts()
    }

    fun loadProducts() {
        viewModelScope.launch {
            repository.getProducts().collect { result ->
                _productsState.value = result
            }
        }
    }
}
