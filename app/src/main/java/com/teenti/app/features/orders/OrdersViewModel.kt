package com.teenti.app.features.orders

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.teenti.app.core.network.ApiResult
import com.teenti.app.data.model.Order
import com.teenti.app.data.repository.OrdersRepository
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch

class OrdersViewModel(
    private val repository: OrdersRepository = OrdersRepository()
) : ViewModel() {

    private val _ordersState = MutableStateFlow<ApiResult<List<Order>>>(ApiResult.Loading)
    val ordersState: StateFlow<ApiResult<List<Order>>> = _ordersState

    init {
        loadOrders()
    }

    fun loadOrders() {
        viewModelScope.launch {
            repository.getOrders().collect { result ->
                _ordersState.value = result
            }
        }
    }
}
