package com.teenti.app.features.dashboard

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.lifecycle.viewmodel.compose.viewModel
import com.teenti.app.core.network.ApiResult
import com.teenti.app.core.ui.components.MetricCard
import com.teenti.app.core.util.Formatters

@Composable
fun DashboardScreen(
    viewModel: DashboardViewModel = viewModel()
) {
    val uiState by viewModel.uiState.collectAsState()

    Column(
        modifier = Modifier
            .fillMaxSize()
            .padding(16.dp)
    ) {
        Text(
            text = "Business Overview",
            style = MaterialTheme.typography.titleLarge
        )
        Spacer(modifier = Modifier.height(16.dp))

        when (val state = uiState) {
            is ApiResult.Loading -> {
                Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    CircularProgressIndicator()
                }
            }
            is ApiResult.Success -> {
                val metrics = state.data
                LazyColumn(
                    verticalArrangement = Arrangement.spacedBy(12.dp)
                ) {
                    item {
                        MetricCard(
                            title = "Total Revenue",
                            value = Formatters.formatCurrency(metrics.totalRevenue),
                            subtitle = "+14.2% from last month"
                        )
                    }
                    item {
                        Row(
                            horizontalArrangement = Arrangement.spacedBy(12.dp),
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            MetricCard(
                                title = "Total Orders",
                                value = Formatters.formatNumber(metrics.totalOrders),
                                modifier = Modifier.weight(1f)
                            )
                            MetricCard(
                                title = "Pending Shipments",
                                value = Formatters.formatNumber(metrics.pendingShipments),
                                modifier = Modifier.weight(1f)
                            )
                        }
                    }
                    item {
                        Row(
                            horizontalArrangement = Arrangement.spacedBy(12.dp),
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            MetricCard(
                                title = "Active Customers",
                                value = Formatters.formatNumber(metrics.activeCustomers),
                                modifier = Modifier.weight(1f)
                            )
                            MetricCard(
                                title = "Low Stock Alerts",
                                value = Formatters.formatNumber(metrics.lowStockAlerts),
                                subtitle = "Needs restock",
                                modifier = Modifier.weight(1f)
                            )
                        }
                    }
                }
            }
            is ApiResult.Error -> {
                Text(
                    text = "Error: ${state.message}",
                    color = MaterialTheme.colorScheme.error
                )
            }
        }
    }
}
