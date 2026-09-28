package com.example.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.DirectionsCar
import androidx.compose.material.icons.filled.Inventory
import androidx.compose.material.icons.filled.QrCodeScanner
import androidx.compose.material.icons.filled.Store
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.model.PickupOrder
import com.example.ui.theme.RetailBlueDark
import com.example.ui.theme.RetailCyan
import com.example.ui.theme.RetailGreen
import com.example.ui.theme.RetailOrange
import com.example.ui.theme.RetailRed
import com.example.ui.theme.RetailYellow

@Composable
fun OrderPickupStation(
    orders: List<PickupOrder>,
    onScanBarcode: (PickupOrder) -> Unit,
    onFindBin: (PickupOrder) -> Unit,
    onCompleteOrder: (PickupOrder) -> Unit,
    onCloseStation: () -> Unit,
    modifier: Modifier = Modifier
) {
    Card(
        modifier = modifier
            .fillMaxWidth()
            .padding(8.dp)
            .testTag("order_pickup_station_card"),
        shape = RoundedCornerShape(16.dp),
        colors = CardDefaults.cardColors(containerColor = Color(0xFF0F172A)),
        border = androidx.compose.foundation.BorderStroke(2.dp, RetailYellow)
    ) {
        Column(modifier = Modifier.padding(12.dp)) {
            // Header Bar
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(
                        modifier = Modifier
                            .size(32.dp)
                            .clip(CircleShape)
                            .background(RetailYellow),
                        contentAlignment = Alignment.Center
                    ) {
                        Icon(
                            imageVector = Icons.Filled.Inventory,
                            contentDescription = null,
                            tint = RetailBlueDark,
                            modifier = Modifier.size(18.dp)
                        )
                    }
                    Spacer(modifier = Modifier.width(8.dp))
                    Column {
                        Text(
                            text = "ORDER PICKUP & RETURNS TERMINAL",
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Black,
                            fontFamily = FontFamily.Monospace,
                            color = RetailYellow
                        )
                        Text(
                            text = "Active Orders in Queue: ${orders.size}",
                            fontSize = 10.sp,
                            color = Color(0xFF94A3B8)
                        )
                    }
                }

                IconButton(
                    onClick = onCloseStation,
                    modifier = Modifier.size(28.dp)
                ) {
                    Icon(
                        imageVector = Icons.Filled.Close,
                        contentDescription = "Return to Host Desk",
                        tint = Color.White
                    )
                }
            }

            Spacer(modifier = Modifier.height(10.dp))

            if (orders.isEmpty()) {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(120.dp)
                        .clip(RoundedCornerShape(8.dp))
                        .background(Color(0xFF1E293B)),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = "Pickup shelves organized! No waiting customers.",
                        fontSize = 12.sp,
                        color = Color(0xFF64748B)
                    )
                }
            } else {
                LazyColumn(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(260.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    items(orders) { order ->
                        PickupOrderCard(
                            order = order,
                            onScan = { onScanBarcode(order) },
                            onFindBin = { onFindBin(order) },
                            onComplete = { onCompleteOrder(order) }
                        )
                    }
                }
            }

            Spacer(modifier = Modifier.height(8.dp))

            Button(
                onClick = onCloseStation,
                modifier = Modifier
                    .fillMaxWidth()
                    .height(38.dp),
                colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF334155)),
                shape = RoundedCornerShape(8.dp)
            ) {
                Text(
                    text = "BACK TO HOST DESK PODIUM",
                    fontSize = 11.sp,
                    fontWeight = FontWeight.Bold,
                    color = Color.White
                )
            }
        }
    }
}

@Composable
private fun PickupOrderCard(
    order: PickupOrder,
    onScan: () -> Unit,
    onFindBin: () -> Unit,
    onComplete: () -> Unit
) {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(10.dp))
            .background(Color(0xFF1E293B))
            .border(
                1.dp,
                if (order.isUrgent) RetailRed else Color(0xFF334155),
                RoundedCornerShape(10.dp)
            )
            .padding(10.dp)
            .testTag("order_card_${order.orderId}")
    ) {
        Column {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(
                        imageVector = if (order.isCurbside) Icons.Filled.DirectionsCar else Icons.Filled.Store,
                        contentDescription = null,
                        tint = if (order.isCurbside) RetailCyan else RetailYellow,
                        modifier = Modifier.size(14.dp)
                    )
                    Spacer(modifier = Modifier.width(4.dp))
                    Text(
                        text = "${order.customerName} (${order.orderId})",
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Bold,
                        color = Color.White
                    )
                }

                Text(
                    text = if (order.isCurbside) "CURBSIDE HAZARDS" else "FRONT COUNTER",
                    fontSize = 9.sp,
                    fontWeight = FontWeight.Black,
                    fontFamily = FontFamily.Monospace,
                    color = if (order.isCurbside) RetailCyan else RetailYellow
                )
            }

            Spacer(modifier = Modifier.height(4.dp))

            Text(
                text = "Item: ${order.itemDescription}",
                fontSize = 11.sp,
                color = Color(0xFFE2E8F0),
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )

            Spacer(modifier = Modifier.height(4.dp))

            // Wait timer progress bar
            LinearProgressIndicator(
                progress = { 1.0f - order.waitProgress },
                modifier = Modifier
                    .fillMaxWidth()
                    .height(4.dp)
                    .clip(RoundedCornerShape(2.dp)),
                color = if (order.isUrgent) RetailRed else RetailGreen,
                trackColor = Color(0xFF334155)
            )

            Spacer(modifier = Modifier.height(8.dp))

            // 3-Step Interactive Workflow (Scan Barcode -> Find Shelf Bin -> Complete Hand-off)
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                // Step 1: Scan Barcode
                Box(
                    modifier = Modifier
                        .weight(1f)
                        .clip(RoundedCornerShape(6.dp))
                        .background(if (order.isScanned) RetailGreen.copy(alpha = 0.2f) else RetailCyan)
                        .clickable(enabled = !order.isScanned) { onScan() }
                        .padding(vertical = 6.dp),
                    contentAlignment = Alignment.Center
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(
                            imageVector = if (order.isScanned) Icons.Filled.CheckCircle else Icons.Filled.QrCodeScanner,
                            contentDescription = null,
                            tint = if (order.isScanned) RetailGreen else RetailBlueDark,
                            modifier = Modifier.size(12.dp)
                        )
                        Spacer(modifier = Modifier.width(3.dp))
                        Text(
                            text = if (order.isScanned) "SCANNED" else "1. SCAN ID",
                            fontSize = 9.sp,
                            fontWeight = FontWeight.Black,
                            color = if (order.isScanned) RetailGreen else RetailBlueDark
                        )
                    }
                }

                // Step 2: Match Staging Bin
                Box(
                    modifier = Modifier
                        .weight(1f)
                        .clip(RoundedCornerShape(6.dp))
                        .background(
                            if (order.isBinFound) RetailGreen.copy(alpha = 0.2f)
                            else if (order.isScanned) RetailYellow
                            else Color(0xFF334155)
                        )
                        .clickable(enabled = order.isScanned && !order.isBinFound) { onFindBin() }
                        .padding(vertical = 6.dp),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = if (order.isBinFound) "PULLED: ${order.stagingBin}" else "2. ${order.stagingBin}",
                        fontSize = 9.sp,
                        fontWeight = FontWeight.Black,
                        color = if (order.isBinFound) RetailGreen else if (order.isScanned) RetailBlueDark else Color(0xFF94A3B8)
                    )
                }

                // Step 3: Complete Hand-off
                Box(
                    modifier = Modifier
                        .weight(1f)
                        .clip(RoundedCornerShape(6.dp))
                        .background(if (order.isBinFound) RetailGreen else Color(0xFF334155))
                        .clickable(enabled = order.isBinFound) { onComplete() }
                        .padding(vertical = 6.dp),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = "3. HAND-OFF",
                        fontSize = 9.sp,
                        fontWeight = FontWeight.Black,
                        color = if (order.isBinFound) RetailBlueDark else Color(0xFF94A3B8)
                    )
                }
            }
        }
    }
}
