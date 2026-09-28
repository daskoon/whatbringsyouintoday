package com.example.model

data class ShiftConfig(
    val shiftNumber: Int,
    val title: String,
    val subtitle: String,
    val shiftDurationSeconds: Int,
    val targetRevenue: Int,
    val minCsatPercent: Int,
    val spawnIntervalMs: Long,
    val allowedArchetypes: List<CustomerArchetype>,
    val specialNotes: String,
    val starThresholds: List<Int>, // 1-star, 2-star, 3-star revenue
    val hasTutorialMentor: Boolean = false,
    val hasSurgeEvent: Boolean = false,
    val surgeArchetype: CustomerArchetype? = null,
    val surgeTimeSeconds: Float = 0f
)

object GameShiftConfigs {
    val SHIFTS = listOf(
        // Shift 1: Orientation with Senior Host Dale (Tutorial & Shadowing)
        ShiftConfig(
            shiftNumber = 1,
            title = "Tuesday Morning Orientation",
            subtitle = "Shadow Senior Host Dale at the Front Doors",
            shiftDurationSeconds = 180,
            targetRevenue = 2000,
            minCsatPercent = 60,
            spawnIntervalMs = 8000L,
            allowedArchetypes = listOf(
                CustomerArchetype.SPEC_SHEET_DAD,
                CustomerArchetype.CONFUSED_SENIOR,
                CustomerArchetype.LOST_WANDERER
            ),
            specialNotes = "Senior Host Dale will freeze time on the first 3 customers to show you the ropes!",
            starThresholds = listOf(2000, 3500, 5500),
            hasTutorialMentor = true
        ),

        // Shift 2: Tuesday Card Drop Rush
        ShiftConfig(
            shiftNumber = 2,
            title = "Tuesday 8:00 AM Pokémon Drop",
            subtitle = "Calm morning shattered by trading card fiends",
            shiftDurationSeconds = 240,
            targetRevenue = 4500,
            minCsatPercent = 70,
            spawnIntervalMs = 7000L,
            allowedArchetypes = listOf(
                CustomerArchetype.POKEMON_CARD_SCALPER,
                CustomerArchetype.PC_GAMER_ENTHUSIAST,
                CustomerArchetype.CONFUSED_SENIOR,
                CustomerArchetype.SPEC_SHEET_DAD,
                CustomerArchetype.LOST_WANDERER
            ),
            specialNotes = "Watch out for a surprise line of Pokémon card fiends rushing Order Pickup!",
            starThresholds = listOf(4500, 7500, 11000),
            hasSurgeEvent = true,
            surgeArchetype = CustomerArchetype.POKEMON_CARD_SCALPER,
            surgeTimeSeconds = 180f
        ),

        // Shift 3: Thursday Evening Rush
        ShiftConfig(
            shiftNumber = 3,
            title = "Thursday Evening Floor Rush",
            subtitle = "Smart home builders, audiophiles & curbside panic",
            shiftDurationSeconds = 300,
            targetRevenue = 8500,
            minCsatPercent = 75,
            spawnIntervalMs = 6500L,
            allowedArchetypes = listOf(
                CustomerArchetype.SMART_HOME_DIYER,
                CustomerArchetype.AUDIOPHILE_PURIST,
                CustomerArchetype.APPLIANCE_HOMEOWNER,
                CustomerArchetype.PRO_PHOTOGRAPHER,
                CustomerArchetype.PC_GAMER_ENTHUSIAST
            ),
            specialNotes = "Pickup desk line will overflow! Switch stations to clear the queue.",
            starThresholds = listOf(8500, 14000, 20000)
        ),

        // Shift 4: Saturday Super-Sale & Loss Prevention
        ShiftConfig(
            shiftNumber = 4,
            title = "Saturday Afternoon Super-Sale",
            subtitle = "Shoplifters, Karens & high-ticket remodelers",
            shiftDurationSeconds = 360,
            targetRevenue = 14000,
            minCsatPercent = 75,
            spawnIntervalMs = 5500L,
            allowedArchetypes = listOf(
                CustomerArchetype.IMPATIENT_KAREN,
                CustomerArchetype.SHADY_SHOPLIFTER,
                CustomerArchetype.APPLIANCE_HOMEOWNER,
                CustomerArchetype.PRO_PHOTOGRAPHER,
                CustomerArchetype.CONFUSED_SENIOR,
                CustomerArchetype.SPEC_SHEET_DAD
            ),
            specialNotes = "Keep Loss Prevention alert for trench-coat browsers near Portable Audio!",
            starThresholds = listOf(14000, 22000, 32000)
        ),

        // Shift 5: Black Friday Midnight Frenzy
        ShiftConfig(
            shiftNumber = 5,
            title = "Black Friday Midnight Frenzy",
            subtitle = "The ultimate retail endurance test",
            shiftDurationSeconds = 480,
            targetRevenue = 28000,
            minCsatPercent = 70,
            spawnIntervalMs = 4500L,
            allowedArchetypes = CustomerArchetype.entries,
            specialNotes = "Continuous waves, rogue carts, and non-stop radio dispatches!",
            starThresholds = listOf(28000, 42000, 60000)
        ),

        // Shift 6: Endless Retail Career Mode
        ShiftConfig(
            shiftNumber = 6,
            title = "Endless Retail Career",
            subtitle = "Real-time shifts with clock-in/out save points",
            shiftDurationSeconds = 1800, // 30 minutes continuous
            targetRevenue = 75000,
            minCsatPercent = 75,
            spawnIntervalMs = 6000L,
            allowedArchetypes = CustomerArchetype.entries,
            specialNotes = "Full 30-minute retail simulation. Clock out and save whenever you need a break.",
            starThresholds = listOf(75000, 120000, 200000)
        )
    )
}

enum class HostUpgradeType(
    val upgradeId: String,
    val title: String,
    val description: String,
    val costDollars: Int,
    val iconEmoji: String,
    val tierLevels: Int = 3
) {
    GREETER_PODIUM(
        upgradeId = "up_podium",
        title = "Deluxe Host Podium",
        description = "Gives all arriving customers +20% base patience and faster greeting speed.",
        costDollars = 500,
        iconEmoji = "🎙️"
    ),
    WALKIE_RADIO_PRO(
        upgradeId = "up_radio",
        title = "Dual-Channel Walkie Talkie",
        description = "Radio dispatches give 2.5x sales speed boost instead of 2.0x.",
        costDollars = 750,
        iconEmoji = "📻"
    ),
    SECURITY_CCTV(
        upgradeId = "up_cctv",
        title = "AP Loss Prevention Cam",
        description = "Automatically highlights suspicious shoplifters with a red warning badge.",
        costDollars = 1000,
        iconEmoji = "📹"
    ),
    VIP_LANYARD(
        upgradeId = "up_lanyard",
        title = "Golden Host Lanyard",
        description = "Store Reputation starts at +20% and customer spend modifier increases by 15%.",
        costDollars = 1200,
        iconEmoji = "🎗️"
    ),
    INTERCOM_MEGAPHONE(
        upgradeId = "up_intercom",
        title = "Overhead Store PA System",
        description = "Reduces Intercom cooldown by 50% and boosts all departments +30% service rate.",
        costDollars = 1500,
        iconEmoji = "📢"
    ),
    EXPRESS_COFFEE_MAKER(
        upgradeId = "up_coffee",
        title = "Breakroom Espresso Machine",
        description = "Gives you +40 patience boost whenever you greet a customer with 'What Brings You In Today?'.",
        costDollars = 900,
        iconEmoji = "☕"
    )
}
