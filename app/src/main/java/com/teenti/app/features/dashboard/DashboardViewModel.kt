package com.teenti.app.features.dashboard

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.teenti.app.core.network.ApiResult
import com.teenti.app.data.model.DashboardMetrics
import com.teenti.app.data.repository.DashboardRepository
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch

class DashboardViewModel(
    private val repository: DashboardRepository = DashboardRepository()
) : ViewModel() {

    private val _uiState = MutableStateFlow<ApiResult<DashboardMetrics>>(ApiResult.Loading)
    val uiState: StateFlow<ApiResult<DashboardMetrics>> = _uiState

    init {
        loadMetrics()
    }

    fun loadMetrics() {
        viewModelScope.launch {
            repository.getDashboardMetrics().collect { result ->
                _uiState.value = result
            }
        }
    }
}
