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
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Build
import androidx.compose.material.icons.filled.Headphones
import androidx.compose.material.icons.filled.Inventory
import androidx.compose.material.icons.filled.Kitchen
import androidx.compose.material.icons.filled.Laptop
import androidx.compose.material.icons.filled.PhotoCamera
import androidx.compose.material.icons.filled.Smartphone
import androidx.compose.material.icons.filled.Tv
import androidx.compose.material.icons.filled.Wc
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.model.StoreDepartmentType
import com.example.ui.theme.RetailBlueDark
import com.example.ui.theme.RetailYellow

@Composable
fun DepartmentPad(
    onDirectDept: (StoreDepartmentType) -> Unit,
    modifier: Modifier = Modifier
) {
    val row1 = listOf(
        StoreDepartmentType.HOME_THEATER,
        StoreDepartmentType.COMPUTERS,
        StoreDepartmentType.DIGITAL_IMAGING,
        StoreDepartmentType.PORTABLE_AUDIO
    )
    val row2 = listOf(
        StoreDepartmentType.SMART_HOME,
        StoreDepartmentType.APPLIANCES,
        StoreDepartmentType.STORE_PICKUP,
        StoreDepartmentType.GEEK_TECH_SUPPORT
    )

    Column(
        modifier = modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(12.dp))
            .background(Color(0xFF0F172A))
            .border(1.dp, Color(0xFF334155), RoundedCornerShape(12.dp))
            .padding(8.dp)
            .testTag("department_thumb_pad")
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text(
                text = "STORE DEPARTMENTS (TAP TO DIRECT):",
                fontSize = 10.sp,
                fontWeight = FontWeight.Black,
                fontFamily = FontFamily.Monospace,
                color = RetailYellow
            )
            // Restroom quick shortcut
            Box(
                modifier = Modifier
                    .clip(RoundedCornerShape(4.dp))
                    .background(Color(0xFF334155))
                    .clickable { onDirectDept(StoreDepartmentType.RESTROOMS) }
                    .padding(horizontal = 6.dp, vertical = 2.dp)
                    .testTag("direct_dept_restrooms")
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(
                        imageVector = Icons.Filled.Wc,
                        contentDescription = null,
                        tint = Color.White,
                        modifier = Modifier.size(12.dp)
                    )
                    Spacer(modifier = Modifier.width(3.dp))
                    Text(
                        text = "Restroom",
                        fontSize = 9.sp,
                        fontWeight = FontWeight.Bold,
                        color = Color.White
                    )
                }
            }
        }

        Spacer(modifier = Modifier.height(6.dp))

        // Row 1
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            row1.forEach { dept ->
                DepartmentPadButton(
                    dept = dept,
                    onClick = { onDirectDept(dept) },
                    modifier = Modifier.weight(1f)
                )
            }
        }

        Spacer(modifier = Modifier.height(6.dp))

        // Row 2
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            row2.forEach { dept ->
                DepartmentPadButton(
                    dept = dept,
                    onClick = { onDirectDept(dept) },
                    modifier = Modifier.weight(1f)
                )
            }
        }
    }
}

@Composable
private fun DepartmentPadButton(
    dept: StoreDepartmentType,
    onClick: () -> Unit,
    modifier: Modifier = Modifier
) {
    val icon = when (dept) {
        StoreDepartmentType.HOME_THEATER -> Icons.Filled.Tv
        StoreDepartmentType.COMPUTERS -> Icons.Filled.Laptop
        StoreDepartmentType.DIGITAL_IMAGING -> Icons.Filled.PhotoCamera
        StoreDepartmentType.PORTABLE_AUDIO -> Icons.Filled.Headphones
        StoreDepartmentType.SMART_HOME -> Icons.Filled.Smartphone
        StoreDepartmentType.APPLIANCES -> Icons.Filled.Kitchen
        StoreDepartmentType.STORE_PICKUP -> Icons.Filled.Inventory
        StoreDepartmentType.GEEK_TECH_SUPPORT -> Icons.Filled.Build
        StoreDepartmentType.RESTROOMS -> Icons.Filled.Wc
    }

    Box(
        modifier = modifier
            .height(52.dp)
            .clip(RoundedCornerShape(8.dp))
            .background(Color(0xFF1E293B))
            .border(1.dp, Color(dept.primaryColor).copy(alpha = 0.6f), RoundedCornerShape(8.dp))
            .clickable { onClick() }
            .padding(4.dp)
            .testTag("pad_direct_${dept.id}"),
        contentAlignment = Alignment.Center
    ) {
        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center
        ) {
            Icon(
                imageVector = icon,
                contentDescription = dept.shortName,
                tint = Color(dept.primaryColor),
                modifier = Modifier.size(18.dp)
            )
            Spacer(modifier = Modifier.height(2.dp))
            Text(
                text = dept.shortName,
                fontSize = 9.sp,
                fontWeight = FontWeight.Bold,
                color = Color.White,
                textAlign = TextAlign.Center,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )
        }
    }
}
