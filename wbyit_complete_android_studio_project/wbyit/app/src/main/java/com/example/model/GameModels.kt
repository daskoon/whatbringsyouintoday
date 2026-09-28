package com.example.model

import java.util.UUID

enum class StoreDepartmentType(
    val id: String,
    val displayName: String,
    val shortName: String,
    val iconName: String,
    val primaryColor: Long,
    val defaultCapacity: Int,
    val baseServiceSeconds: Float
) {
    HOME_THEATER(
        id = "dept_ht",
        displayName = "Home Theater & TVs",
        shortName = "Home Theater",
        iconName = "tv",
        primaryColor = 0xFF3D5AFE,
        defaultCapacity = 4,
        baseServiceSeconds = 6.0f
    ),
    COMPUTERS(
        id = "dept_comp",
        displayName = "Computers & Laptops",
        shortName = "Computers",
        iconName = "laptop",
        primaryColor = 0xFF00B0FF,
        defaultCapacity = 4,
        baseServiceSeconds = 6.5f
    ),
    DIGITAL_IMAGING(
        id = "dept_photo",
        displayName = "Cameras & Drones",
        shortName = "Cameras",
        iconName = "photo_camera",
        primaryColor = 0xFFFF9100,
        defaultCapacity = 3,
        baseServiceSeconds = 5.5f
    ),
    PORTABLE_AUDIO(
        id = "dept_audio",
        displayName = "Audio & Headphones",
        shortName = "Audio",
        iconName = "headphones",
        primaryColor = 0xFFE040FB,
        defaultCapacity = 3,
        baseServiceSeconds = 5.0f
    ),
    SMART_HOME(
        id = "dept_smart",
        displayName = "Smart Home & Mobile",
        shortName = "Smart Home",
        iconName = "smartphone",
        primaryColor = 0xFF00E676,
        defaultCapacity = 4,
        baseServiceSeconds = 5.5f
    ),
    APPLIANCES(
        id = "dept_app",
        displayName = "Major Appliances",
        shortName = "Appliances",
        iconName = "kitchen",
        primaryColor = 0xFFFF5252,
        defaultCapacity = 3,
        baseServiceSeconds = 8.0f
    ),
    STORE_PICKUP(
        id = "dept_pickup",
        displayName = "Order Pickup / Returns",
        shortName = "Order Pickup",
        iconName = "inventory",
        primaryColor = 0xFFFFD600,
        defaultCapacity = 5,
        baseServiceSeconds = 3.5f
    ),
    GEEK_TECH_SUPPORT(
        id = "dept_tech",
        displayName = "Tech Support & Repairs",
        shortName = "Tech Support",
        iconName = "build",
        primaryColor = 0xFFFF6D00,
        defaultCapacity = 3,
        baseServiceSeconds = 7.5f
    ),
    RESTROOMS(
        id = "dept_rest",
        displayName = "Restrooms / Just Looking",
        shortName = "Restroom",
        iconName = "wc",
        primaryColor = 0xFF78909C,
        defaultCapacity = 8,
        baseServiceSeconds = 2.0f
    )
}

enum class WrongDeptReactionType {
    COMEDIC_REBOUND, // Returns to desk with humorous complaint, loses some patience
    WALKIE_ROAST,    // Associate squawks over radio roasting the host, customer routed back
    ANGRY_WALKOUT    // Storms out immediately, costing CSAT
}

enum class CustomerArchetype(
    val archetypeId: String,
    val title: String,
    val defaultPatience: Float,
    val avgSpending: Int,
    val isShoplifter: Boolean = false,
    val isVIP: Boolean = false,
    val isScalper: Boolean = false,
    val requiresManager: Boolean = false,
    val preferredDepartment: StoreDepartmentType,
    val initialQuotes: List<String>,
    val crypticClues: List<String>,
    val wrongDeptQuotes: List<String>,
    val defaultReaction: WrongDeptReactionType,
    val avatarEmoji: String,
    val shirtColorHex: Long
) {
    SPEC_SHEET_DAD(
        archetypeId = "spec_dad",
        title = "The Spec-Sheet Dad",
        defaultPatience = 85f,
        avgSpending = 1800,
        preferredDepartment = StoreDepartmentType.HOME_THEATER,
        initialQuotes = listOf(
            "Morning chief. Big weekend coming up with the boys.",
            "I've got three printouts from RTINGS folded in my back pocket.",
            "Tell me your wall mounts are rated for dual drywall studs."
        ),
        crypticClues = listOf(
            "“I need an 85-inch panel with true 120Hz native refresh and eARC passthrough for Sunday's game.”",
            "“Which HDMI 2.1 cable has the thickest braided nylon? I'm hooking up a 7.1.4 Dolby Atmos receiver.”",
            "“Is your OLED inventory RGB subpixel or WRGB? My living room gets direct southern sunlight.”"
        ),
        wrongDeptQuotes = listOf(
            "“Chief, why did you send me to Appliances? A refrigerator doesn't do 120Hz Dolby Vision.”",
            "“Computers? I asked about HDMI eARC, not Microsoft Excel!”"
        ),
        defaultReaction = WrongDeptReactionType.COMEDIC_REBOUND,
        avatarEmoji = "👨‍🦳",
        shirtColorHex = 0xFF2E7D32
    ),

    CONFUSED_SENIOR(
        archetypeId = "confused_senior",
        title = "The Confused Senior",
        defaultPatience = 100f,
        avgSpending = 350,
        preferredDepartment = StoreDepartmentType.GEEK_TECH_SUPPORT,
        initialQuotes = listOf(
            "Excuse me young man, where is the Cloud physically located in the store?",
            "My grandson wrote something on a yellow Post-it note for me.",
            "My iPad screen is making a funny clicking noise whenever I tap Facebook."
        ),
        crypticClues = listOf(
            "“My tablet has 400 popups saying my Windows license expired, and I only use it for recipes.”",
            "“My grandson told me to ask for '32 Gigabytes of RAM in a bag' to make my computer start up.”",
            "“I dropped my flip phone in a cup of chamomile tea and now it only speaks German.”"
        ),
        wrongDeptQuotes = listOf(
            "“Dear, the nice man over in Audio told me they don't fix email passwords with headphones.”",
            "“Cameras? Oh no, I just wanted someone to get the blue screen off my laptop.”"
        ),
        defaultReaction = WrongDeptReactionType.COMEDIC_REBOUND,
        avatarEmoji = "👵",
        shirtColorHex = 0xFFBA68C8
    ),

    PC_GAMER_ENTHUSIAST(
        archetypeId = "pc_gamer",
        title = "The Hardcore PC Gamer",
        defaultPatience = 70f,
        avgSpending = 2600,
        preferredDepartment = StoreDepartmentType.COMPUTERS,
        initialQuotes = listOf(
            "Did the morning delivery truck drop any GPU cages today?",
            "I've been in line since 6:30 AM with an energy drink.",
            "I smell thermal paste. Point me in the right direction."
        ),
        crypticClues = listOf(
            "“I need an ultrawide QD-OLED monitor with 0.03ms response time and dual DisplayPort 2.1.”",
            "“Do you have high-airflow ATX cases in stock? My liquid loop pump is thermal throttling.”",
            "“Looking for DDR5 6000MHz CL30 memory sticks and a 1000W gold-rated power supply.”"
        ),
        wrongDeptQuotes = listOf(
            "“Bro, why did you send me to Smart Home? A smart light bulb won't render Cyberpunk at 144 FPS.”",
            "“Home Theater? Bro, TV input lag is terrible, I asked for 240Hz DisplayPort!”"
        ),
        defaultReaction = WrongDeptReactionType.WALKIE_ROAST,
        avatarEmoji = "🧑‍💻",
        shirtColorHex = 0xFF303F9F
    ),

    POKEMON_CARD_SCALPER(
        archetypeId = "pokemon_scalper",
        title = "The Trading Card Fiend",
        defaultPatience = 55f,
        avgSpending = 450,
        isScalper = true,
        preferredDepartment = StoreDepartmentType.STORE_PICKUP,
        initialQuotes = listOf(
            "DID THE VENDOR STOCK THE TRADING CARD TINS YET?!",
            "Is the limit strictly two boxes per customer? What if I wear a mustache?",
            "I saw the distribution van pull up behind the dumpster 10 minutes ago!"
        ),
        crypticClues = listOf(
            "“I have pre-order barcodes #48219 and #48220 for the prismatic booster bundles at the counter!”",
            "“Just give me the locked acrylic case items waiting under Order Pickup before the line forms!”"
        ),
        wrongDeptQuotes = listOf(
            "“Tech Support?! I'm missing the Charizard drop because of you! I'm leaving!”"
        ),
        defaultReaction = WrongDeptReactionType.ANGRY_WALKOUT,
        avatarEmoji = "🧢",
        shirtColorHex = 0xFFF57F17
    ),

    IMPATIENT_KAREN(
        archetypeId = "impatient_karen",
        title = "The 'Speak to Manager' Shopper",
        defaultPatience = 45f,
        avgSpending = 900,
        requiresManager = true,
        preferredDepartment = StoreDepartmentType.STORE_PICKUP,
        initialQuotes = listOf(
            "I've been standing in your entryway for forty-five whole seconds.",
            "Your online tracker said ready in 1 hour. It has been 61 minutes.",
            "I know your district vice president personally from our tennis club."
        ),
        crypticClues = listOf(
            "“I am here to return an opened air fryer from 2021 and pick up my online Dyson vacuum order immediately.”",
            "“I demand my in-store price match against an obscure liquidation website right at the checkout counter.”"
        ),
        wrongDeptQuotes = listOf(
            "“ARE YOU KIDDING ME?! You sent me to Cameras?! Call your General Manager RIGHT NOW!”"
        ),
        defaultReaction = WrongDeptReactionType.ANGRY_WALKOUT,
        avatarEmoji = "👱‍♀️",
        shirtColorHex = 0xFFD81B60
    ),

    SHADY_SHOPLIFTER(
        archetypeId = "shady_shoplifter",
        title = "Suspicious Trench-Coat Browser",
        defaultPatience = 60f,
        avgSpending = 0,
        isShoplifter = true,
        preferredDepartment = StoreDepartmentType.PORTABLE_AUDIO,
        initialQuotes = listOf(
            "Just checking out the displays... don't mind my heavy foil-lined duffel bag.",
            "Hey buddy, do your security cameras have blind spots behind the pillar?",
            "Where do you keep the expensive headphones without the alarm spiders?"
        ),
        crypticClues = listOf(
            "“Looking for where you guys stock the unlocked $400 wireless noise-canceling headsets.”",
            "“Just wandering over to the glass cases where the small high-value portable gear is.”"
        ),
        wrongDeptQuotes = listOf(
            "“Uh... why did you send me to Geek Squad? They have cameras pointed right at the counter. Nevermind.”"
        ),
        defaultReaction = WrongDeptReactionType.WALKIE_ROAST,
        avatarEmoji = "🕵️‍♂️",
        shirtColorHex = 0xFF212121
    ),

    PRO_PHOTOGRAPHER(
        archetypeId = "pro_photographer",
        title = "The Gearhead Photographer",
        defaultPatience = 80f,
        avgSpending = 3400,
        preferredDepartment = StoreDepartmentType.DIGITAL_IMAGING,
        initialQuotes = listOf(
            "I have a destination wedding shoot tomorrow morning and my shutter locked up.",
            "Do you guys carry fast V90 SD cards or just standard phone cards?",
            "Looking for prime glass with an f/1.2 aperture."
        ),
        crypticClues = listOf(
            "“I need a full-frame mirrorless body with dual UHS-II slots and a 70-200mm f/2.8 lens in the showcase.”",
            "“Looking for a 4K aerial camera drone with the multi-battery creator bundle.”"
        ),
        wrongDeptQuotes = listOf(
            "“Home Theater? A television doesn't take 50-megapixel RAW wedding portraits, friend.”"
        ),
        defaultReaction = WrongDeptReactionType.COMEDIC_REBOUND,
        avatarEmoji = "📷",
        shirtColorHex = 0xFFE65100
    ),

    SMART_HOME_DIYER(
        archetypeId = "smart_home_diy",
        title = "The Smart Home Automator",
        defaultPatience = 85f,
        avgSpending = 750,
        preferredDepartment = StoreDepartmentType.SMART_HOME,
        initialQuotes = listOf(
            "Do your smart light switches support Matter and Thread protocol over Wi-Fi?",
            "I want my porch floodlight to trigger my robot vacuum when the doorbell chimes.",
            "Looking for wireless door sensors that don't need a monthly subscription."
        ),
        crypticClues = listOf(
            "“I need 4 smart video doorbells, automated deadbolts, and a Wi-Fi 7 mesh node router system.”",
            "“Looking for motorized smart window blinds and outdoor weather-proof security cameras.”"
        ),
        wrongDeptQuotes = listOf(
            "“Appliances? I asked about Matter protocol Zigbee bridges, not a washing machine!”"
        ),
        defaultReaction = WrongDeptReactionType.WALKIE_ROAST,
        avatarEmoji = "🧑‍🔧",
        shirtColorHex = 0xFF00ACC1
    ),

    APPLIANCE_HOMEOWNER(
        archetypeId = "appliance_owner",
        title = "The Kitchen Remodeler",
        defaultPatience = 90f,
        avgSpending = 4200,
        isVIP = true,
        preferredDepartment = StoreDepartmentType.APPLIANCES,
        initialQuotes = listOf(
            "Our refrigerator compressor died this morning with $500 of steaks inside!",
            "We need a French-door stainless fridge with the craft spherical ice maker.",
            "Looking for an induction cooktop and whisper-quiet 39dB dishwasher."
        ),
        crypticClues = listOf(
            "“We need a full 4-piece stainless steel kitchen suite with home delivery and old haul-away.”",
            "“Looking for a front-load steam sanitation washer & dryer tower in matte black.”"
        ),
        wrongDeptQuotes = listOf(
            "“Computers? Does a MacBook keep my frozen groceries cold? Send us to Major Appliances!”"
        ),
        defaultReaction = WrongDeptReactionType.COMEDIC_REBOUND,
        avatarEmoji = "👫",
        shirtColorHex = 0xFFC2185B
    ),

    AUDIOPHILE_PURIST(
        archetypeId = "audiophile_purist",
        title = "The Golden-Ear Audiophile",
        defaultPatience = 75f,
        avgSpending = 1300,
        preferredDepartment = StoreDepartmentType.PORTABLE_AUDIO,
        initialQuotes = listOf(
            "Can I audition these planar magnetic headphones with uncompressed FLAC audio?",
            "Do your Bluetooth DACs support LDAC and aptX Lossless codecs?",
            "I can hear the harmonic jitter in standard audio streams."
        ),
        crypticClues = listOf(
            "“Looking for high-impedance open-back studio reference headphones and a desktop DAC amplifier.”",
            "“I need true wireless earbuds with custom EQ tuning and active noise cancellation.”"
        ),
        wrongDeptQuotes = listOf(
            "“Order Pickup? I didn't order online, I came to audition reference high-fidelity sound!”"
        ),
        defaultReaction = WrongDeptReactionType.WALKIE_ROAST,
        avatarEmoji = "🎧",
        shirtColorHex = 0xFF6A1B9A
    ),

    LOST_WANDERER(
        archetypeId = "lost_wanderer",
        title = "The Restroom Searcher",
        defaultPatience = 95f,
        avgSpending = 0,
        preferredDepartment = StoreDepartmentType.RESTROOMS,
        initialQuotes = listOf(
            "Hey buddy, is there a public bathroom around here somewhere?",
            "I'm just walking around for the air conditioning while waiting for the city bus.",
            "Do you guys sell cold soda bottles or mints up front?"
        ),
        crypticClues = listOf(
            "“Just point me towards the back hallway restrooms before my bladder explodes!”",
            "“I'm just browsing the clearance soda cooler and cooling off for 10 minutes.”"
        ),
        wrongDeptQuotes = listOf(
            "“Home Theater? Buddy, I don't want a 75-inch TV, I really need a restroom!”"
        ),
        defaultReaction = WrongDeptReactionType.COMEDIC_REBOUND,
        avatarEmoji = "🚶‍♂️",
        shirtColorHex = 0xFF757575
    )
}

data class CustomerInstance(
    val id: String,
    val archetype: CustomerArchetype,
    var currentDialogue: String,
    val crypticClue: String,
    val targetDepartment: StoreDepartmentType,
    var currentPatience: Float,
    val maxPatience: Float,
    var isGreeted: Boolean = false,
    var isRadioAssisted: Boolean = false,
    var isCouponApplied: Boolean = false,
    var isManagerAssisted: Boolean = false,
    var isSecurityAlerted: Boolean = false,
    var wrongDeptCount: Int = 0,
    var status: CustomerStatus = CustomerStatus.IN_QUEUE,
    var progressSeconds: Float = 0f,
    val totalServiceRequiredSeconds: Float = 5f,
    val potentialSpending: Int = 100,
    val patienceDecayRate: Float = 1.0f
)

enum class CustomerStatus {
    IN_QUEUE,
    AT_HOST_DESK,
    WALKING_TO_DEPT,
    BEING_SERVED,
    CHECKOUT_PURCHASED,
    LEFT_ANGRY,
    SECURITY_CAUGHT,
    DIRECTED_WRONG
}

data class DepartmentState(
    val departmentType: StoreDepartmentType,
    var staffCount: Int = 1,
    var maxCapacity: Int = 4,
    val currentCustomers: MutableList<CustomerInstance> = mutableListOf(),
    var isRadioRequested: Boolean = false,
    var staffServiceMultiplier: Float = 1.0f
) {
    val occupancy: Int get() = currentCustomers.size
    val isFull: Boolean get() = occupancy >= maxCapacity
}

data class RadioMessage(
    val id: Long = System.currentTimeMillis(),
    val senderName: String,
    val department: StoreDepartmentType,
    val text: String,
    val timestampMs: Long = System.currentTimeMillis(),
    val isUrgent: Boolean = false
)

enum class StoreIncidentType(
    val incidentId: String,
    val title: String,
    val promptText: String,
    val actionButtonText: String,
    val rewardRevenue: Int,
    val durationSeconds: Float = 15f
) {
    AP_CAMERA_SWEEP(
        incidentId = "inc_ap_cam",
        title = "AP Security: Camera Sweep",
        promptText = "Loss Prevention radios: 'Host, check Aisle 4 display cameras for suspicious loitering.'",
        actionButtonText = "SWEEP CAMERAS (TAP)",
        rewardRevenue = 150
    ),
    ROGUE_SHOPPING_CARTS(
        incidentId = "inc_carts",
        title = "Entrance Obstruction",
        promptText = "Three empty shopping carts are blocking the automated sliding entry doors!",
        actionButtonText = "WRANGLE CARTS (TAP)",
        rewardRevenue = 100
    ),
    OVERHEAD_PA_PROMO(
        incidentId = "inc_pa_promo",
        title = "Manager Promo Push",
        promptText = "MOD Dave: 'Host, do an overhead announcement for our 24-month interest-free financing!'",
        actionButtonText = "MAKE PA CALL (TAP)",
        rewardRevenue = 200
    )
}
