package com.example.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Campaign
import androidx.compose.material.icons.filled.RemoveShoppingCart
import androidx.compose.material.icons.filled.Security
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.model.StoreIncidentType
import com.example.ui.theme.RetailBlueDark
import com.example.ui.theme.RetailGreen
import com.example.ui.theme.RetailOrange
import com.example.ui.theme.RetailRed
import com.example.ui.theme.RetailYellow

@Composable
fun StoreIncidentTile(
    incident: StoreIncidentType,
    timeRemainingSec: Float,
    onResolve: () -> Unit,
    modifier: Modifier = Modifier
) {
    val (icon, color) = when (incident) {
        StoreIncidentType.AP_CAMERA_SWEEP -> Icons.Filled.Security to RetailRed
        StoreIncidentType.ROGUE_SHOPPING_CARTS -> Icons.Filled.RemoveShoppingCart to RetailOrange
        StoreIncidentType.OVERHEAD_PA_PROMO -> Icons.Filled.Campaign to RetailYellow
    }

    Box(
        modifier = modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(10.dp))
            .background(Color(0xFF0F172A))
            .border(2.dp, color, RoundedCornerShape(10.dp))
            .padding(10.dp)
            .testTag("store_incident_tile_${incident.incidentId}")
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                modifier = Modifier.weight(1f)
            ) {
                Box(
                    modifier = Modifier
                        .size(36.dp)
                        .clip(CircleShape)
                        .background(color.copy(alpha = 0.2f))
                        .border(1.dp, color, CircleShape),
                    contentAlignment = Alignment.Center
                ) {
                    Icon(
                        imageVector = icon,
                        contentDescription = null,
                        tint = color,
                        modifier = Modifier.size(20.dp)
                    )
                }

                Spacer(modifier = Modifier.width(10.dp))

                Column {
                    Text(
                        text = incident.title,
                        fontSize = 11.sp,
                        fontWeight = FontWeight.Black,
                        fontFamily = FontFamily.Monospace,
                        color = color
                    )
                    Text(
                        text = incident.promptText,
                        fontSize = 10.sp,
                        color = Color(0xFFF1F5F9),
                        lineHeight = 14.sp
                    )
                }
            }

            Spacer(modifier = Modifier.width(8.dp))

            // Action Tap Button
            Box(
                modifier = Modifier
                    .clip(RoundedCornerShape(8.dp))
                    .background(color)
                    .clickable { onResolve() }
                    .padding(horizontal = 12.dp, vertical = 8.dp)
                    .testTag("resolve_incident_btn"),
                contentAlignment = Alignment.Center
            ) {
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(
                        text = incident.actionButtonText,
                        fontSize = 10.sp,
                        fontWeight = FontWeight.Black,
                        color = RetailBlueDark
                    )
                    Text(
                        text = "+$${incident.rewardRevenue} TIPS",
                        fontSize = 8.sp,
                        fontWeight = FontWeight.Bold,
                        color = RetailBlueDark
                    )
                }
            }
        }
    }
}
