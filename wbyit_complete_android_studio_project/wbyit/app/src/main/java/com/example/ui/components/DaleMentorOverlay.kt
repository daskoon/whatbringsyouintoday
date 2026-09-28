package com.example.ui.components

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.foundation.background
import androidx.compose.foundation.border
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
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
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
import com.example.model.DaleTutorialStep
import com.example.ui.theme.RetailBlueDark
import com.example.ui.theme.RetailCyan
import com.example.ui.theme.RetailYellow

@Composable
fun DaleMentorOverlay(
    step: DaleTutorialStep,
    onDismissOrNext: () -> Unit,
    modifier: Modifier = Modifier
) {
    if (step == DaleTutorialStep.COMPLETED) return

    Card(
        modifier = modifier
            .fillMaxWidth()
            .padding(8.dp)
            .testTag("dale_mentor_card"),
        shape = RoundedCornerShape(14.dp),
        colors = CardDefaults.cardColors(containerColor = Color(0xFF0F172A)),
        border = androidx.compose.foundation.BorderStroke(2.dp, RetailCyan)
    ) {
        Column(modifier = Modifier.padding(12.dp)) {
            // Mentor Header
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(
                        modifier = Modifier
                            .size(34.dp)
                            .clip(CircleShape)
                            .background(RetailCyan),
                        contentAlignment = Alignment.Center
                    ) {
                        Text(text = "👨‍🦳", fontSize = 18.sp)
                    }
                    Spacer(modifier = Modifier.width(8.dp))
                    Column {
                        Text(
                            text = "SENIOR HOST DALE (14-YR VET)",
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Black,
                            fontFamily = FontFamily.Monospace,
                            color = RetailCyan
                        )
                        Text(
                            text = step.title,
                            fontSize = 10.sp,
                            color = Color(0xFF94A3B8)
                        )
                    }
                }

                Box(
                    modifier = Modifier
                        .clip(RoundedCornerShape(4.dp))
                        .background(Color(0xFF1E293B))
                        .padding(horizontal = 6.dp, vertical = 2.dp)
                ) {
                    Text(
                        text = "CLOCK PAUSED",
                        fontSize = 9.sp,
                        fontWeight = FontWeight.Bold,
                        fontFamily = FontFamily.Monospace,
                        color = RetailYellow
                    )
                }
            }

            Spacer(modifier = Modifier.height(8.dp))

            // Dale's Dialogue Bubble
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(8.dp))
                    .background(Color(0xFF1E293B))
                    .border(1.dp, Color(0xFF334155), RoundedCornerShape(8.dp))
                    .padding(10.dp)
            ) {
                Text(
                    text = "“${step.mentorDialogue}”",
                    fontSize = 12.sp,
                    fontWeight = FontWeight.Medium,
                    color = Color(0xFFF1F5F9),
                    lineHeight = 17.sp
                )
            }

            Spacer(modifier = Modifier.height(8.dp))

            // Action Instruction & Continue Button
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    text = "👉 ${step.requiredAction}",
                    fontSize = 10.sp,
                    fontWeight = FontWeight.Bold,
                    color = RetailYellow,
                    modifier = Modifier.weight(1f)
                )

                if (step == DaleTutorialStep.WELCOME_TO_HOST_DESK || step == DaleTutorialStep.SOLO_TRIAL) {
                    Button(
                        onClick = onDismissOrNext,
                        colors = ButtonDefaults.buttonColors(containerColor = RetailCyan),
                        shape = RoundedCornerShape(8.dp),
                        contentPadding = androidx.compose.foundation.layout.PaddingValues(horizontal = 12.dp, vertical = 6.dp),
                        modifier = Modifier.testTag("dale_continue_btn")
                    ) {
                        Text(
                            text = if (step == DaleTutorialStep.WELCOME_TO_HOST_DESK) "LET'S WORK" else "I GOT THIS",
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Black,
                            color = RetailBlueDark
                        )
                    }
                }
            }
        }
    }
}
