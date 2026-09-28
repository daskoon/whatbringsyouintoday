package com.example.model

import java.util.UUID

data class PickupOrder(
    val orderId: String = "WBY-${(1000..9999).random()}",
    val customerName: String,
    val itemDescription: String,
    val stagingBin: String, // e.g. "Bin A-04", "Bin B-12", "Cage C-01"
    val isCurbside: Boolean = false,
    var currentWaitSeconds: Float = 0f,
    val maxWaitSeconds: Float = 45f,
    var isScanned: Boolean = false,
    var isBinFound: Boolean = false,
    var isCompleted: Boolean = false
) {
    val waitProgress: Float get() = (currentWaitSeconds / maxWaitSeconds).coerceIn(0f, 1f)
    val isUrgent: Boolean get() = currentWaitSeconds > (maxWaitSeconds * 0.65f)
}

object OrderPickupBinGenerator {
    private val AISLES = listOf("A", "B", "C", "D")
    private val ITEMS = listOf(
        "85-inch OLED Wall Mount",
        "Noise-Canceling Wireless Earbuds",
        "RTX 5080 Graphics Card (In Cage)",
        "Smart Video Doorbell + Chime",
        "Air Fryer & Toaster Combo",
        "USB-C to HDMI Braided Cable 6ft",
        "Curved 34-inch Ultrawide Monitor",
        "Pokemon Elite Trainer Box (3x)",
        "Mirrorless Camera Battery Grip",
        "14-inch M3 Pro Laptop (Space Black)"
    )
    private val NAMES = listOf(
        "Marcus T.", "Karen S.", "Grandpa Joe", "Brad from IT",
        "Sarah Jenkins", "Dave (DoorDash)", "Emily R.", "GamerChad_99",
        "Mrs. Higgins", "Tyler Durden", "Chloe K.", "Alex Chen"
    )

    fun generateOrder(isCurbside: Boolean = false): PickupOrder {
        val aisle = AISLES.random()
        val num = (1..20).random()
        val bin = "Bin $aisle-${String.format("%02d", num)}"
        return PickupOrder(
            orderId = "WBY-${(1000..9999).random()}",
            customerName = NAMES.random(),
            itemDescription = ITEMS.random(),
            stagingBin = bin,
            isCurbside = isCurbside,
            maxWaitSeconds = if (isCurbside) 35f else 50f
        )
    }
}
