package com.example.ui.screens

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Campaign
import androidx.compose.material.icons.filled.ConfirmationNumber
import androidx.compose.material.icons.filled.Inventory
import androidx.compose.material.icons.filled.LockClock
import androidx.compose.material.icons.filled.Pause
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.filled.QuestionAnswer
import androidx.compose.material.icons.filled.Radio
import androidx.compose.material.icons.filled.Security
import androidx.compose.material.icons.filled.SupervisorAccount
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.model.CustomerInstance
import com.example.model.CustomerStatus
import com.example.model.DaleTutorialStep
import com.example.model.PickupOrder
import com.example.model.StoreDepartmentType
import com.example.ui.components.DaleMentorOverlay
import com.example.ui.components.DepartmentPad
import com.example.ui.components.OrderPickupStation
import com.example.ui.components.PatienceBar
import com.example.ui.components.PixelAvatar
import com.example.ui.components.StoreIncidentTile
import com.example.ui.components.WalkieTalkieSheet
import com.example.ui.theme.RetailBlue
import com.example.ui.theme.RetailBlueDark
import com.example.ui.theme.RetailCyan
import com.example.ui.theme.RetailGreen
import com.example.ui.theme.RetailOrange
import com.example.ui.theme.RetailRed
import com.example.ui.theme.RetailYellow
import com.example.viewmodel.GameplayUiState

@Composable
fun GameplayScreen(
    state: GameplayUiState,
    onGreet: () -> Unit,
    onDirectDept: (StoreDepartmentType) -> Unit,
    onRadioDispatch: (StoreDepartmentType) -> Unit,
    onIntercom: () -> Unit,
    onCoupon: () -> Unit,
    onManager: () -> Unit,
    onSecurity: () -> Unit,
    onTogglePause: () -> Unit,
    onToggleSpeed: () -> Unit,
    onToggleWalkie: (Boolean) -> Unit,
    onTogglePickupStation: (Boolean) -> Unit = {},
    onScanPickupOrder: (PickupOrder) -> Unit = {},
    onFindPickupBin: (PickupOrder) -> Unit = {},
    onCompletePickupOrder: (PickupOrder) -> Unit = {},
    onAdvanceTutorial: () -> Unit = {},
    onResolveIncident: () -> Unit = {},
    modifier: Modifier = Modifier
) {
    Box(
        modifier = modifier
            .fillMaxSize()
            .background(RetailBlueDark)
    ) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(bottom = if (state.isWalkieSheetOpen) 220.dp else 0.dp)
        ) {
            // 1. TOP HUD BAR
            TopHudBar(
                state = state,
                onTogglePause = onTogglePause,
                onToggleSpeed = onToggleSpeed,
                onIntercom = onIntercom,
                onOpenWalkie = { onToggleWalkie(true) },
                onTogglePickupStation = onTogglePickupStation
            )

            // 2. MAIN CENTER STAGE
            Box(
                modifier = Modifier
                    .weight(1f)
                    .fillMaxWidth()
                    .padding(horizontal = 10.dp, vertical = 6.dp)
            ) {
                if (state.isPickupStationOpen) {
                    // Secondary Terminal View: Order Pickup Counter
                    OrderPickupStation(
                        orders = state.pickupOrders,
                        onScanBarcode = onScanPickupOrder,
                        onFindBin = onFindPickupBin,
                        onCompleteOrder = onCompletePickupOrder,
                        onCloseStation = { onTogglePickupStation(false) }
                    )
                } else {
                    // Primary Host Desk View
                    Column(
                        modifier = Modifier.fillMaxSize(),
                        verticalArrangement = Arrangement.SpaceBetween
                    ) {
                        // Tutorial / Incident Prompt Bar
                        if (state.tutorialStep != DaleTutorialStep.COMPLETED) {
                            DaleMentorOverlay(
                                step = state.tutorialStep,
                                onDismissOrNext = onAdvanceTutorial
                            )
                        } else if (state.activeIncident != null) {
                            StoreIncidentTile(
                                incident = state.activeIncident,
                                timeRemainingSec = state.incidentTimerRemaining,
                                onResolve = onResolveIncident
                            )
                        }

                        // Active Customer at Host Podium
                        ActiveHostDeskSection(
                            customer = state.activeDeskCustomer,
                            couponCount = state.couponChargesRemaining,
                            managerCooldown = state.managerCallCooldownRemaining,
                            securityCooldown = state.securityAlertCooldownRemaining,
                            onGreet = onGreet,
                            onRadioQuickDispatch = {
                                state.activeDeskCustomer?.let { c ->
                                    onRadioDispatch(c.targetDepartment)
                                }
                            },
                            onCoupon = onCoupon,
                            onManager = onManager,
                            onSecurity = onSecurity,
                            modifier = Modifier.weight(1f)
                        )

                        Spacer(modifier = Modifier.height(4.dp))

                        // Compact Entrance Queue peek
                        EntranceQueueMiniRow(queue = state.queue)
                    }
                }
            }

            // 3. FIXED 2x4 DEPARTMENT PAD (THUMB ZONE)
            if (!state.isPickupStationOpen) {
                DepartmentPad(
                    onDirectDept = onDirectDept,
                    modifier = Modifier.padding(horizontal = 10.dp, vertical = 4.dp)
                )
            }
        }

        // Floating Notification Toast
        AnimatedVisibility(
            visible = state.floatingNotification != null,
            enter = fadeIn() + slideInVertically { -40 },
            exit = fadeOut() + slideOutVertically { -40 },
            modifier = Modifier
                .align(Alignment.TopCenter)
                .padding(top = 62.dp, start = 16.dp, end = 16.dp)
        ) {
            Box(
                modifier = Modifier
                    .clip(RoundedCornerShape(8.dp))
                    .background(Color(0xFF0F172A).copy(alpha = 0.95f))
                    .border(1.dp, RetailYellow, RoundedCornerShape(8.dp))
                    .padding(horizontal = 14.dp, vertical = 8.dp)
            ) {
                Text(
                    text = state.floatingNotification ?: "",
                    fontSize = 11.sp,
                    fontWeight = FontWeight.Bold,
                    color = RetailYellow,
                    textAlign = TextAlign.Center
                )
            }
        }

        // Walkie Talkie Bottom Sheet Overlay
        AnimatedVisibility(
            visible = state.isWalkieSheetOpen,
            enter = slideInVertically { it },
            exit = slideOutVertically { it },
            modifier = Modifier.align(Alignment.BottomCenter)
        ) {
            WalkieTalkieSheet(
                radioFeed = state.radioFeed,
                onDispatchDept = { dept ->
                    onRadioDispatch(dept)
                    onToggleWalkie(false)
                },
                onClose = { onToggleWalkie(false) }
            )
        }

        // Pause Modal Overlay
        if (state.isPaused && state.tutorialStep == DaleTutorialStep.COMPLETED) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .background(Color.Black.copy(alpha = 0.75f)),
                contentAlignment = Alignment.Center
            ) {
                Card(
                    shape = RoundedCornerShape(16.dp),
                    colors = CardDefaults.cardColors(containerColor = Color(0xFF1E293B)),
                    border = androidx.compose.foundation.BorderStroke(2.dp, RetailYellow)
                ) {
                    Column(
                        modifier = Modifier.padding(24.dp),
                        horizontalAlignment = Alignment.CenterHorizontally
                    ) {
                        Text(
                            text = "SHIFT PAUSED",
                            fontSize = 20.sp,
                            fontWeight = FontWeight.Black,
                            color = RetailYellow
                        )
                        Spacer(modifier = Modifier.height(8.dp))
                        Text(
                            text = "Store clock stopped. Take a breather!",
                            fontSize = 12.sp,
                            color = Color(0xFF94A3B8)
                        )
                        Spacer(modifier = Modifier.height(16.dp))
                        Button(
                            onClick = onTogglePause,
                            colors = ButtonDefaults.buttonColors(containerColor = RetailYellow),
                            shape = RoundedCornerShape(8.dp)
                        ) {
                            Text("RESUME SHIFT", fontWeight = FontWeight.Bold, color = RetailBlueDark)
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun TopHudBar(
    state: GameplayUiState,
    onTogglePause: () -> Unit,
    onToggleSpeed: () -> Unit,
    onIntercom: () -> Unit,
    onOpenWalkie: () -> Unit,
    onTogglePickupStation: (Boolean) -> Unit
) {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .background(Color(0xFF0F172A))
            .border(1.dp, Color(0xFF334155))
            .padding(horizontal = 10.dp, vertical = 6.dp)
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            // Shift Clock Timer
            Row(verticalAlignment = Alignment.CenterVertically) {
                Icon(
                    imageVector = Icons.Filled.LockClock,
                    contentDescription = null,
                    tint = RetailYellow,
                    modifier = Modifier.size(16.dp)
                )
                Spacer(modifier = Modifier.width(3.dp))
                val minutes = (state.remainingTimeSeconds.toInt() / 60)
                val seconds = (state.remainingTimeSeconds.toInt() % 60)
                Text(
                    text = String.format("%02d:%02d", minutes, seconds),
                    fontFamily = FontFamily.Monospace,
                    fontSize = 13.sp,
                    fontWeight = FontWeight.Black,
                    color = if (state.remainingTimeSeconds <= 20f) RetailRed else Color.White
                )
            }

            // Revenue Meter
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Text(
                    text = "$${state.revenue}",
                    fontFamily = FontFamily.Monospace,
                    fontSize = 15.sp,
                    fontWeight = FontWeight.Black,
                    color = RetailGreen
                )
                Text(
                    text = "TARGET: $${state.currentShift.targetRevenue}",
                    fontSize = 8.sp,
                    color = Color(0xFF94A3B8)
                )
            }

            // CSAT % Meter
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Text(
                    text = "${state.csatPercent}%",
                    fontFamily = FontFamily.Monospace,
                    fontSize = 14.sp,
                    fontWeight = FontWeight.Bold,
                    color = if (state.csatPercent >= 75) RetailCyan else RetailOrange
                )
                Text(
                    text = "CSAT",
                    fontSize = 8.sp,
                    color = Color(0xFF94A3B8)
                )
            }

            // Station Switches & Actions
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                // Secondary Station Toggle Button (Flashing Yellow when orders exist)
                if (state.currentShift.shiftNumber >= 2) {
                    val orderCount = state.pickupOrders.size
                    Box(
                        modifier = Modifier
                            .clip(RoundedCornerShape(6.dp))
                            .background(if (orderCount >= 3) RetailRed else if (state.isPickupStationOpen) RetailYellow else Color(0xFF1E293B))
                            .border(1.dp, if (orderCount >= 3) RetailRed else RetailYellow, RoundedCornerShape(6.dp))
                            .clickable { onTogglePickupStation(!state.isPickupStationOpen) }
                            .padding(horizontal = 6.dp, vertical = 4.dp)
                            .testTag("pickup_terminal_btn"),
                        contentAlignment = Alignment.Center
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(
                                imageVector = Icons.Filled.Inventory,
                                contentDescription = "Order Pickup",
                                tint = if (state.isPickupStationOpen) RetailBlueDark else if (orderCount >= 3) Color.White else RetailYellow,
                                modifier = Modifier.size(13.dp)
                            )
                            Spacer(modifier = Modifier.width(2.dp))
                            Text(
                                text = "PICKUP ($orderCount)",
                                fontSize = 9.sp,
                                fontWeight = FontWeight.Black,
                                color = if (state.isPickupStationOpen) RetailBlueDark else Color.White
                            )
                        }
                    }
                }

                // Intercom PA Button
                Box(
                    modifier = Modifier
                        .size(30.dp)
                        .clip(CircleShape)
                        .background(if (state.intercomCooldownRemaining > 0f) Color(0xFF334155) else RetailOrange)
                        .clickable(enabled = state.intercomCooldownRemaining <= 0f) { onIntercom() }
                        .testTag("intercom_hud_button"),
                    contentAlignment = Alignment.Center
                ) {
                    Icon(
                        imageVector = Icons.Filled.Campaign,
                        contentDescription = "Overhead PA",
                        tint = Color.White,
                        modifier = Modifier.size(16.dp)
                    )
                }

                // Walkie Talkie Button
                Box(
                    modifier = Modifier
                        .size(30.dp)
                        .clip(CircleShape)
                        .background(RetailYellow)
                        .clickable { onOpenWalkie() }
                        .testTag("walkie_hud_button"),
                    contentAlignment = Alignment.Center
                ) {
                    Icon(
                        imageVector = Icons.Filled.Radio,
                        contentDescription = "Walkie Talkie",
                        tint = RetailBlueDark,
                        modifier = Modifier.size(16.dp)
                    )
                }

                // Pause Button
                IconButton(
                    onClick = onTogglePause,
                    modifier = Modifier
                        .size(30.dp)
                        .testTag("pause_button")
                ) {
                    Icon(
                        imageVector = if (state.isPaused) Icons.Filled.PlayArrow else Icons.Filled.Pause,
                        contentDescription = "Pause",
                        tint = Color.White,
                        modifier = Modifier.size(18.dp)
                    )
                }
            }
        }
    }
}

@Composable
private fun ActiveHostDeskSection(
    customer: CustomerInstance?,
    couponCount: Int,
    managerCooldown: Float,
    securityCooldown: Float,
    onGreet: () -> Unit,
    onRadioQuickDispatch: () -> Unit,
    onCoupon: () -> Unit,
    onManager: () -> Unit,
    onSecurity: () -> Unit,
    modifier: Modifier = Modifier
) {
    Card(
        modifier = modifier
            .fillMaxWidth()
            .testTag("host_podium_card"),
        shape = RoundedCornerShape(14.dp),
        colors = CardDefaults.cardColors(containerColor = Color(0xFF1E293B)),
        border = androidx.compose.foundation.BorderStroke(
            2.dp,
            if (customer?.archetype?.isShoplifter == true) RetailRed else RetailBlue
        )
    ) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(10.dp),
            verticalArrangement = Arrangement.SpaceBetween
        ) {
            // Header Row
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(
                        text = "HOST DESK PODIUM",
                        fontSize = 11.sp,
                        fontWeight = FontWeight.Black,
                        fontFamily = FontFamily.Monospace,
                        color = RetailYellow
                    )
                    if (customer?.archetype?.isVIP == true) {
                        Spacer(modifier = Modifier.width(6.dp))
                        Box(
                            modifier = Modifier
                                .clip(RoundedCornerShape(4.dp))
                                .background(RetailYellow)
                                .padding(horizontal = 6.dp, vertical = 2.dp)
                        ) {
                            Text(
                                text = "VIP",
                                fontSize = 9.sp,
                                fontWeight = FontWeight.Black,
                                color = RetailBlueDark
                            )
                        }
                    }
                }

                if (customer != null) {
                    Text(
                        text = "Potential: $${customer.potentialSpending}",
                        fontSize = 11.sp,
                        fontWeight = FontWeight.Bold,
                        color = RetailGreen
                    )
                }
            }

            if (customer != null) {
                // Customer Identity & Patience
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    PixelAvatar(
                        archetype = customer.archetype,
                        size = 54.dp,
                        isAngry = customer.currentPatience < 25f,
                        isHappy = customer.isCouponApplied || customer.isGreeted
                    )

                    Spacer(modifier = Modifier.width(10.dp))

                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            text = customer.archetype.title,
                            fontSize = 13.sp,
                            fontWeight = FontWeight.Bold,
                            color = Color.White
                        )

                        Spacer(modifier = Modifier.height(4.dp))

                        // Patience Meter
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Text(
                                text = "Patience:",
                                fontSize = 10.sp,
                                color = Color(0xFF94A3B8)
                            )
                            Spacer(modifier = Modifier.width(4.dp))
                            PatienceBar(
                                current = customer.currentPatience,
                                max = customer.maxPatience,
                                modifier = Modifier.weight(1f)
                            )
                        }
                    }
                }

                // Comic Speech Bubble with Dialogue & Clue
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(10.dp))
                        .background(Color(0xFF0F172A))
                        .border(1.dp, Color(0xFF334155), RoundedCornerShape(10.dp))
                        .padding(10.dp)
                ) {
                    Column {
                        Text(
                            text = customer.currentDialogue,
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Medium,
                            color = Color(0xFFF1F5F9),
                            lineHeight = 17.sp
                        )
                        if (customer.isGreeted) {
                            Spacer(modifier = Modifier.height(4.dp))
                            Text(
                                text = "💡 Clue received! Deduce their department below.",
                                fontSize = 10.sp,
                                fontWeight = FontWeight.Bold,
                                color = RetailYellow
                            )
                        }
                    }
                }

                // PRIMARY GREET BUTTON ("WHAT BRINGS YOU IN TODAY?")
                if (!customer.isGreeted) {
                    Button(
                        onClick = onGreet,
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(44.dp)
                            .testTag("greet_customer_button"),
                        shape = RoundedCornerShape(10.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = RetailYellow)
                    ) {
                        Icon(
                            imageVector = Icons.Filled.QuestionAnswer,
                            contentDescription = null,
                            tint = RetailBlueDark
                        )
                        Spacer(modifier = Modifier.width(8.dp))
                        Text(
                            text = "“WHAT BRINGS YOU IN TODAY?” (GREET)",
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Black,
                            color = RetailBlueDark
                        )
                    }
                }

                // Quick Interventions (Coupon, Call MOD, AP Security, Walkie Backup)
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    // Coupon button
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(6.dp))
                            .background(if (couponCount > 0) RetailCyan.copy(alpha = 0.2f) else Color(0xFF334155))
                            .border(1.dp, if (couponCount > 0) RetailCyan else Color.Transparent, RoundedCornerShape(6.dp))
                            .clickable(enabled = couponCount > 0) { onCoupon() }
                            .padding(vertical = 6.dp)
                            .testTag("coupon_action_btn"),
                        contentAlignment = Alignment.Center
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(imageVector = Icons.Filled.ConfirmationNumber, contentDescription = null, tint = RetailCyan, modifier = Modifier.size(12.dp))
                            Spacer(modifier = Modifier.width(3.dp))
                            Text(text = "Coupon ($couponCount)", fontSize = 9.sp, fontWeight = FontWeight.Bold, color = RetailCyan)
                        }
                    }

                    // Call Manager button
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(6.dp))
                            .background(if (managerCooldown <= 0f) RetailOrange.copy(alpha = 0.2f) else Color(0xFF334155))
                            .border(1.dp, if (managerCooldown <= 0f) RetailOrange else Color.Transparent, RoundedCornerShape(6.dp))
                            .clickable(enabled = managerCooldown <= 0f) { onManager() }
                            .padding(vertical = 6.dp)
                            .testTag("manager_action_btn"),
                        contentAlignment = Alignment.Center
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(imageVector = Icons.Filled.SupervisorAccount, contentDescription = null, tint = RetailOrange, modifier = Modifier.size(12.dp))
                            Spacer(modifier = Modifier.width(3.dp))
                            Text(
                                text = if (managerCooldown > 0f) "${managerCooldown.toInt()}s" else "Call MOD",
                                fontSize = 9.sp,
                                fontWeight = FontWeight.Bold,
                                color = RetailOrange
                            )
                        }
                    }

                    // Security alert button
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(6.dp))
                            .background(if (securityCooldown <= 0f) RetailRed.copy(alpha = 0.2f) else Color(0xFF334155))
                            .border(1.dp, if (securityCooldown <= 0f) RetailRed else Color.Transparent, RoundedCornerShape(6.dp))
                            .clickable(enabled = securityCooldown <= 0f) { onSecurity() }
                            .padding(vertical = 6.dp)
                            .testTag("security_action_btn"),
                        contentAlignment = Alignment.Center
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(imageVector = Icons.Filled.Security, contentDescription = null, tint = RetailRed, modifier = Modifier.size(12.dp))
                            Spacer(modifier = Modifier.width(3.dp))
                            Text(
                                text = if (securityCooldown > 0f) "${securityCooldown.toInt()}s" else "AP Cam",
                                fontSize = 9.sp,
                                fontWeight = FontWeight.Bold,
                                color = RetailRed
                            )
                        }
                    }

                    // Quick Walkie Rep Dispatch
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(6.dp))
                            .background(RetailYellow.copy(alpha = 0.2f))
                            .border(1.dp, RetailYellow, RoundedCornerShape(6.dp))
                            .clickable { onRadioQuickDispatch() }
                            .padding(vertical = 6.dp)
                            .testTag("quick_walkie_dispatch_btn"),
                        contentAlignment = Alignment.Center
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(imageVector = Icons.Filled.Radio, contentDescription = null, tint = RetailYellow, modifier = Modifier.size(12.dp))
                            Spacer(modifier = Modifier.width(3.dp))
                            Text(text = "Walkie", fontSize = 9.sp, fontWeight = FontWeight.Bold, color = RetailYellow)
                        }
                    }
                }
            } else {
                // Empty Desk state
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .weight(1f)
                        .clip(RoundedCornerShape(8.dp))
                        .background(Color(0xFF0F172A)),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = "Podium clear! Next customer approaching front door...",
                        fontSize = 12.sp,
                        color = Color(0xFF64748B),
                        textAlign = TextAlign.Center
                    )
                }
            }
        }
    }
}

@Composable
private fun EntranceQueueMiniRow(queue: List<CustomerInstance>) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(8.dp))
            .background(Color(0xFF0F172A))
            .padding(horizontal = 8.dp, vertical = 4.dp),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(
            text = "STORE ENTRANCE QUEUE (${queue.size}/5):",
            fontSize = 9.sp,
            fontWeight = FontWeight.Black,
            fontFamily = FontFamily.Monospace,
            color = RetailYellow
        )

        if (queue.isEmpty()) {
            Text(
                text = "Doors Quiet",
                fontSize = 9.sp,
                color = Color(0xFF64748B)
            )
        } else {
            LazyRow(
                horizontalArrangement = Arrangement.spacedBy(6.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                items(queue) { cust ->
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        modifier = Modifier
                            .clip(RoundedCornerShape(4.dp))
                            .background(Color(0xFF1E293B))
                            .padding(horizontal = 4.dp, vertical = 2.dp)
                    ) {
                        Text(text = cust.archetype.avatarEmoji, fontSize = 12.sp)
                        Spacer(modifier = Modifier.width(2.dp))
                        Text(
                            text = cust.archetype.title,
                            fontSize = 8.sp,
                            color = Color(0xFFE2E8F0),
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                    }
                }
            }
        }
    }
}
