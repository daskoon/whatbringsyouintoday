package com.example.viewmodel

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.example.audio.SoundEngine
import com.example.data.AppDatabase
import com.example.data.GameProgressEntity
import com.example.data.GameRepository
import com.example.model.CustomerArchetype
import com.example.model.CustomerInstance
import com.example.model.CustomerStatus
import com.example.model.DaleTutorialStep
import com.example.model.DepartmentState
import com.example.model.GameShiftConfigs
import com.example.model.HostUpgradeType
import com.example.model.OrderPickupBinGenerator
import com.example.model.PickupOrder
import com.example.model.RadioMessage
import com.example.model.ShiftConfig
import com.example.model.StoreDepartmentType
import com.example.model.StoreIncidentType
import com.example.model.WrongDeptReactionType
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import java.util.UUID
import kotlin.random.Random

sealed interface GameScreen {
    data object Intro : GameScreen
    data object Title : GameScreen
    data object ShiftSelect : GameScreen
    data class Gameplay(val shiftNumber: Int) : GameScreen
    data class ShiftSummary(
        val shiftNumber: Int,
        val revenue: Int,
        val stars: Int,
        val customersServed: Int,
        val angryWalkouts: Int,
        val shopliftersCaught: Int,
        val csatPercent: Int,
        val isPassed: Boolean,
        val wageEarned: Int
    ) : GameScreen
    data object BreakroomUpgrades : GameScreen
    data object CustomerCodex : GameScreen
}

data class GameplayUiState(
    val currentShift: ShiftConfig = GameShiftConfigs.SHIFTS.first(),
    val remainingTimeSeconds: Float = 180f,
    val isPaused: Boolean = false,
    val gameSpeed: Float = 1.0f,
    val revenue: Int = 0,
    val customersServedCount: Int = 0,
    val angryWalkoutCount: Int = 0,
    val shopliftersCaughtCount: Int = 0,
    val queue: List<CustomerInstance> = emptyList(),
    val activeDeskCustomer: CustomerInstance? = null,
    val departments: Map<StoreDepartmentType, DepartmentState> = emptyMap(),
    val radioFeed: List<RadioMessage> = emptyList(),
    val isWalkieSheetOpen: Boolean = false,
    val isIntercomActive: Boolean = false,
    val intercomCooldownRemaining: Float = 0f,
    val couponChargesRemaining: Int = 3,
    val managerCallCooldownRemaining: Float = 0f,
    val securityAlertCooldownRemaining: Float = 0f,
    val floatingNotification: String? = null,
    val isShiftEnded: Boolean = false,
    val tutorialStep: DaleTutorialStep = DaleTutorialStep.COMPLETED,
    val activeIncident: StoreIncidentType? = null,
    val incidentTimerRemaining: Float = 0f,
    val pickupOrders: List<PickupOrder> = emptyList(),
    val isPickupStationOpen: Boolean = false,
    val isSurgeActive: Boolean = false
) {
    val totalProcessed: Int get() = customersServedCount + angryWalkoutCount
    val csatPercent: Int get() {
        if (totalProcessed == 0) return 100
        return ((customersServedCount.toFloat() / totalProcessed) * 100f).toInt().coerceIn(0, 100)
    }
}

class GameViewModel(application: Application) : AndroidViewModel(application) {

    private val repository = GameRepository(AppDatabase.getInstance(application).gameDao())
    val soundEngine = SoundEngine(application.applicationContext)

    val gameProgress: StateFlow<GameProgressEntity> = repository.gameProgress.stateIn(
        scope = viewModelScope,
        started = SharingStarted.WhileSubscribed(5000),
        initialValue = GameProgressEntity()
    )

    private val _currentScreen = MutableStateFlow<GameScreen>(GameScreen.Intro)
    val currentScreen: StateFlow<GameScreen> = _currentScreen.asStateFlow()

    private val _gameplayState = MutableStateFlow(GameplayUiState())
    val gameplayState: StateFlow<GameplayUiState> = _gameplayState.asStateFlow()

    private var gameLoopJob: Job? = null
    private var customerSpawnTimer = 0f
    private var incidentSpawnTimer = 0f
    private var pickupSpawnTimer = 0f
    private var lastRadioRepIndex = 0

    init {
        viewModelScope.launch {
            repository.gameProgress.collect { progress ->
                soundEngine.isEnabled = progress.soundEnabled
            }
        }
    }

    fun navigateTo(screen: GameScreen) {
        if (screen !is GameScreen.Gameplay) {
            stopGameLoop()
        }
        _currentScreen.value = screen
    }

    fun startShift(shiftNumber: Int) {
        val config = GameShiftConfigs.SHIFTS.find { it.shiftNumber == shiftNumber }
            ?: GameShiftConfigs.SHIFTS.first()

        val initialDepts = StoreDepartmentType.entries.associateWith { dept ->
            DepartmentState(
                departmentType = dept,
                staffCount = 1,
                maxCapacity = dept.defaultCapacity,
                staffServiceMultiplier = 1.0f
            )
        }

        val upgrades = gameProgress.value.purchasedUpgrades.split(",")
        val hasLanyard = upgrades.contains(HostUpgradeType.VIP_LANYARD.upgradeId)
        val initialCouponCount = if (hasLanyard) 5 else 3

        val initialTutorial = if (config.hasTutorialMentor) DaleTutorialStep.WELCOME_TO_HOST_DESK else DaleTutorialStep.COMPLETED

        _gameplayState.value = GameplayUiState(
            currentShift = config,
            remainingTimeSeconds = config.shiftDurationSeconds.toFloat(),
            isPaused = config.hasTutorialMentor, // Pause clock for Dale's welcome
            gameSpeed = 1.0f,
            revenue = 0,
            customersServedCount = 0,
            angryWalkoutCount = 0,
            shopliftersCaughtCount = 0,
            queue = emptyList(),
            activeDeskCustomer = null,
            departments = initialDepts,
            radioFeed = listOf(
                RadioMessage(
                    senderName = "Senior Host Dale",
                    department = StoreDepartmentType.STORE_PICKUP,
                    text = "Welcome to Shift #${config.shiftNumber} (${config.title}). Stay alert and ask what brings 'em in!"
                )
            ),
            couponChargesRemaining = initialCouponCount,
            floatingNotification = "Shift Started: Welcome shoppers at the Host Desk!",
            tutorialStep = initialTutorial,
            pickupOrders = if (shiftNumber >= 2) listOf(OrderPickupBinGenerator.generateOrder()) else emptyList()
        )

        _currentScreen.value = GameScreen.Gameplay(shiftNumber)
        soundEngine.playDoorChime()
        startGameLoop()
    }

    private fun startGameLoop() {
        gameLoopJob?.cancel()
        gameLoopJob = viewModelScope.launch {
            val tickIntervalMs = 50L
            while (isActive) {
                delay(tickIntervalMs)
                val state = _gameplayState.value
                if (state.isPaused || state.isShiftEnded) continue

                val dt = (tickIntervalMs / 1000f) * state.gameSpeed
                updateGameTick(dt)
            }
        }
    }

    private fun stopGameLoop() {
        gameLoopJob?.cancel()
        gameLoopJob = null
    }

    private fun updateGameTick(dt: Float) {
        _gameplayState.update { state ->
            val newTime = (state.remainingTimeSeconds - dt).coerceAtLeast(0f)
            val isIntercom = state.isIntercomActive
            val newIntercomCooldown = (state.intercomCooldownRemaining - dt).coerceAtLeast(0f)
            val newManagerCooldown = (state.managerCallCooldownRemaining - dt).coerceAtLeast(0f)
            val newSecurityCooldown = (state.securityAlertCooldownRemaining - dt).coerceAtLeast(0f)

            // 1. Check Shift Time Over
            if (newTime <= 0f && !state.isShiftEnded) {
                onShiftComplete(state)
                return@update state.copy(
                    remainingTimeSeconds = 0f,
                    isShiftEnded = true
                )
            }

            // 2. Dynamic Surge & Customer Spawning
            customerSpawnTimer += dt
            var newQueue = state.queue.toMutableList()
            var activeCustomer = state.activeDeskCustomer

            val spawnIntervalSec = (state.currentShift.spawnIntervalMs / 1000f) / state.gameSpeed
            if (customerSpawnTimer >= spawnIntervalSec && (newQueue.size + (if (activeCustomer != null) 1 else 0)) < 6) {
                customerSpawnTimer = 0f
                val spawned = generateNewCustomer(state.currentShift)
                newQueue.add(spawned)
                soundEngine.playDoorChime()
            }

            // 3. Move queue to Active Desk if empty
            if (activeCustomer == null && newQueue.isNotEmpty()) {
                activeCustomer = newQueue.removeAt(0).copy(status = CustomerStatus.AT_HOST_DESK)

                // Tutorial hook for Step 2
                if (state.tutorialStep == DaleTutorialStep.WELCOME_TO_HOST_DESK) {
                    // Waiting for player to hit Let's work
                } else if (state.tutorialStep == DaleTutorialStep.FIRST_GREETING_LESSON) {
                    // Active customer arrived
                }
            }

            // 4. Relaxed Patience Decay (1.4f / s at desk, 0.8f / s in queue)
            var angryWalkouts = state.angryWalkoutCount
            val upgrades = gameProgress.value.purchasedUpgrades.split(",")
            val hasPodium = upgrades.contains(HostUpgradeType.GREETER_PODIUM.upgradeId)
            val patienceDecayMod = if (hasPodium) 0.75f else 1.0f

            if (activeCustomer != null && state.tutorialStep == DaleTutorialStep.COMPLETED) {
                val decay = (dt * 1.4f * activeCustomer.patienceDecayRate * patienceDecayMod)
                val updatedPatience = (activeCustomer.currentPatience - decay).coerceAtLeast(0f)
                activeCustomer.currentPatience = updatedPatience

                if (updatedPatience <= 0f) {
                    soundEngine.playCustomerAngry()
                    angryWalkouts++
                    activeCustomer = null
                }
            }

            // Decay queue patience gently
            val updatedQueue = mutableListOf<CustomerInstance>()
            for (c in newQueue) {
                if (state.tutorialStep != DaleTutorialStep.COMPLETED) {
                    updatedQueue.add(c)
                    continue
                }
                val decay = (dt * 0.8f * patienceDecayMod)
                val newP = (c.currentPatience - decay).coerceAtLeast(0f)
                if (newP > 0f) {
                    updatedQueue.add(c.copy(currentPatience = newP))
                } else {
                    soundEngine.playCustomerAngry()
                    angryWalkouts++
                }
            }

            // 5. Update Order Pickup Secondary Station Queue
            var updatedOrders = state.pickupOrders.toMutableList()
            if (state.currentShift.shiftNumber >= 2) {
                pickupSpawnTimer += dt
                if (pickupSpawnTimer >= 24f && updatedOrders.size < 5) {
                    pickupSpawnTimer = 0f
                    val newOrder = OrderPickupBinGenerator.generateOrder(isCurbside = Random.nextBoolean())
                    updatedOrders.add(newOrder)
                    if (updatedOrders.size >= 3) {
                        soundEngine.playWalkieSquelch()
                    }
                }

                // Tick order wait timers
                val survivingOrders = mutableListOf<PickupOrder>()
                for (ord in updatedOrders) {
                    ord.currentWaitSeconds += dt
                    if (ord.currentWaitSeconds < ord.maxWaitSeconds) {
                        survivingOrders.add(ord)
                    } else {
                        // Curbside rage quit!
                        soundEngine.playCustomerAngry()
                        angryWalkouts++
                    }
                }
                updatedOrders = survivingOrders
            }

            // 6. Downtime Store Incidents
            var activeIncident = state.activeIncident
            var incidentTimer = (state.incidentTimerRemaining - dt).coerceAtLeast(0f)
            if (activeIncident == null && state.tutorialStep == DaleTutorialStep.COMPLETED) {
                incidentSpawnTimer += dt
                if (incidentSpawnTimer >= 35f) {
                    incidentSpawnTimer = 0f
                    activeIncident = StoreIncidentType.entries.random()
                    incidentTimer = activeIncident.durationSeconds
                    soundEngine.playWalkieSquelch()
                }
            } else if (activeIncident != null && incidentTimer <= 0f) {
                activeIncident = null
            }

            // 7. Update Departments Progress
            var newRevenue = state.revenue
            var newServed = state.customersServedCount
            val updatedDepts = state.departments.mapValues { (_, deptState) ->
                val deptCopy = deptState.copy(
                    currentCustomers = deptState.currentCustomers.toMutableList()
                )
                val speedMultiplier = (deptState.staffServiceMultiplier) * (if (isIntercom) 1.4f else 1.0f)

                val finishedList = mutableListOf<CustomerInstance>()
                for (cust in deptCopy.currentCustomers) {
                    val boost = if (cust.isRadioAssisted) 2.2f else 1.0f
                    val couponMult = if (cust.isCouponApplied) 1.25f else 1.0f
                    cust.progressSeconds += dt * speedMultiplier * boost

                    if (cust.progressSeconds >= cust.totalServiceRequiredSeconds) {
                        finishedList.add(cust)
                        if (cust.archetype.isShoplifter && !cust.isSecurityAlerted) {
                            soundEngine.playCustomerAngry()
                        } else {
                            soundEngine.playCashRegister()
                            val earned = (cust.potentialSpending * couponMult).toInt()
                            newRevenue += earned
                            newServed++
                        }
                    }
                }
                deptCopy.currentCustomers.removeAll(finishedList)
                deptCopy
            }

            state.copy(
                remainingTimeSeconds = newTime,
                revenue = newRevenue,
                customersServedCount = newServed,
                angryWalkoutCount = angryWalkouts,
                activeDeskCustomer = activeCustomer,
                queue = updatedQueue,
                departments = updatedDepts,
                pickupOrders = updatedOrders,
                activeIncident = activeIncident,
                incidentTimerRemaining = incidentTimer,
                intercomCooldownRemaining = newIntercomCooldown,
                managerCallCooldownRemaining = newManagerCooldown,
                securityAlertCooldownRemaining = newSecurityCooldown
            )
        }
    }

    private fun generateNewCustomer(shift: ShiftConfig): CustomerInstance {
        val archetypes = shift.allowedArchetypes
        val selectedArchetype = archetypes.random()
        val quote = selectedArchetype.initialQuotes.random()
        val clue = selectedArchetype.crypticClues.random()
        val spend = (selectedArchetype.avgSpending * (0.8f + Random.nextFloat() * 0.4f)).toInt()

        return CustomerInstance(
            id = UUID.randomUUID().toString(),
            archetype = selectedArchetype,
            currentDialogue = quote,
            crypticClue = clue,
            targetDepartment = selectedArchetype.preferredDepartment,
            currentPatience = selectedArchetype.defaultPatience,
            maxPatience = selectedArchetype.defaultPatience,
            totalServiceRequiredSeconds = selectedArchetype.preferredDepartment.baseServiceSeconds,
            potentialSpending = spend
        )
    }

    // --- Host Interactive Player Actions ---

    fun greetActiveCustomer() {
        val current = _gameplayState.value.activeDeskCustomer ?: return
        if (current.isGreeted) return

        soundEngine.playScannerBeep()
        val upgrades = gameProgress.value.purchasedUpgrades.split(",")
        val hasCoffee = upgrades.contains(HostUpgradeType.EXPRESS_COFFEE_MAKER.upgradeId)
        val patienceBoost = if (hasCoffee) 40f else 25f

        _gameplayState.update { state ->
            val updated = current.copy(
                isGreeted = true,
                currentDialogue = current.crypticClue, // Revealed authentic clue!
                currentPatience = (current.currentPatience + patienceBoost).coerceAtMost(current.maxPatience + 25f)
            )

            // Tutorial progression
            var nextTutorial = state.tutorialStep
            if (state.tutorialStep == DaleTutorialStep.FIRST_GREETING_LESSON) {
                nextTutorial = DaleTutorialStep.PARSE_THE_CLUE
            }

            state.copy(
                activeDeskCustomer = updated,
                tutorialStep = nextTutorial,
                floatingNotification = "“What brings you in today?” Asked! Listen closely to the clue."
            )
        }
    }

    fun directCustomerToDepartment(targetDept: StoreDepartmentType) {
        val current = _gameplayState.value.activeDeskCustomer ?: return
        val correctDept = current.targetDepartment

        if (targetDept == correctDept) {
            // Correct Department Direct!
            val deptState = _gameplayState.value.departments[targetDept]
            if (deptState != null && deptState.isFull) {
                _gameplayState.update { it.copy(floatingNotification = "${targetDept.displayName} is full! Call Walkie for backup!") }
                soundEngine.playCustomerAngry()
                return
            }

            soundEngine.playCustomerHappy()
            _gameplayState.update { state ->
                val depts = state.departments.toMutableMap()
                val targetDeptState = depts[targetDept]
                if (targetDeptState != null) {
                    val updatedCust = current.copy(status = CustomerStatus.WALKING_TO_DEPT)
                    targetDeptState.currentCustomers.add(updatedCust)
                }

                var nextTutorial = state.tutorialStep
                if (state.tutorialStep == DaleTutorialStep.PARSE_THE_CLUE) {
                    nextTutorial = DaleTutorialStep.RADIO_BACKUP_LESSON
                }

                state.copy(
                    activeDeskCustomer = null,
                    departments = depts,
                    tutorialStep = nextTutorial,
                    floatingNotification = "Nice deduction! Directed to ${targetDept.shortName}."
                )
            }
        } else {
            // Wrong Department Direct!
            handleWrongDepartmentReaction(current, targetDept, correctDept)
        }
    }

    private fun handleWrongDepartmentReaction(
        customer: CustomerInstance,
        targetDept: StoreDepartmentType,
        correctDept: StoreDepartmentType
    ) {
        soundEngine.playCustomerAngry()
        val reaction = customer.archetype.defaultReaction
        val wrongQuote = customer.archetype.wrongDeptQuotes.randomOrNull()
            ?: "I don't want ${targetDept.shortName}! I asked for something completely different!"

        _gameplayState.update { state ->
            when (reaction) {
                WrongDeptReactionType.COMEDIC_REBOUND -> {
                    val updatedPatience = (customer.currentPatience - 25f).coerceAtLeast(0f)
                    if (updatedPatience <= 0f) {
                        state.copy(
                            activeDeskCustomer = null,
                            angryWalkoutCount = state.angryWalkoutCount + 1,
                            floatingNotification = "Customer stormed out after being sent to the wrong department!"
                        )
                    } else {
                        val updatedCust = customer.copy(
                            currentDialogue = wrongQuote,
                            currentPatience = updatedPatience,
                            wrongDeptCount = customer.wrongDeptCount + 1
                        )
                        state.copy(
                            activeDeskCustomer = updatedCust,
                            floatingNotification = "Wrong department! Customer lost patience."
                        )
                    }
                }
                WrongDeptReactionType.WALKIE_ROAST -> {
                    val roastMsg = RadioMessage(
                        senderName = "Dale (Host Vet)",
                        department = targetDept,
                        text = "Host desk... why did you send ${customer.archetype.title} to ${targetDept.shortName}? Rerouting them to ${correctDept.shortName}."
                    )
                    val updatedFeed = (listOf(roastMsg) + state.radioFeed).take(8)
                    val updatedPatience = (customer.currentPatience - 15f).coerceAtLeast(0f)
                    val updatedCust = customer.copy(
                        currentDialogue = wrongQuote,
                        currentPatience = updatedPatience
                    )
                    state.copy(
                        activeDeskCustomer = updatedCust,
                        radioFeed = updatedFeed,
                        floatingNotification = "Walkie Roast: Blue shirt redirected customer!"
                    )
                }
                WrongDeptReactionType.ANGRY_WALKOUT -> {
                    state.copy(
                        activeDeskCustomer = null,
                        angryWalkoutCount = state.angryWalkoutCount + 1,
                        floatingNotification = "${customer.archetype.title} was outraged by bad directions and stormed out!"
                    )
                }
            }
        }
    }

    fun advanceTutorialStep() {
        _gameplayState.update { state ->
            when (state.tutorialStep) {
                DaleTutorialStep.WELCOME_TO_HOST_DESK -> {
                    state.copy(
                        tutorialStep = DaleTutorialStep.FIRST_GREETING_LESSON,
                        isPaused = false
                    )
                }
                DaleTutorialStep.RADIO_BACKUP_LESSON -> {
                    state.copy(
                        tutorialStep = DaleTutorialStep.SOLO_TRIAL,
                        isPaused = false
                    )
                }
                DaleTutorialStep.SOLO_TRIAL -> {
                    state.copy(
                        tutorialStep = DaleTutorialStep.COMPLETED,
                        isPaused = false
                    )
                }
                else -> state
            }
        }
    }

    fun dispatchRadioCall(targetDept: StoreDepartmentType) {
        soundEngine.playWalkieSquelch()

        val reps = listOf("Marcus", "Sarah", "Tyler", "Chloe", "Alex", "Zack")
        val repName = reps[(lastRadioRepIndex++) % reps.size]

        val radioMsg = RadioMessage(
            senderName = "Rep $repName",
            department = targetDept,
            text = "Copy Host Desk! Standing by at ${targetDept.shortName} entrance with keys ready!"
        )

        _gameplayState.update { state ->
            val updatedFeed = (listOf(radioMsg) + state.radioFeed).take(8)
            var updatedCustomer = state.activeDeskCustomer
            if (updatedCustomer != null && updatedCustomer.targetDepartment == targetDept) {
                updatedCustomer = updatedCustomer.copy(
                    isRadioAssisted = true,
                    currentPatience = (updatedCustomer.currentPatience + 30f).coerceAtMost(updatedCustomer.maxPatience + 25f)
                )
            }
            state.copy(
                activeDeskCustomer = updatedCustomer,
                radioFeed = updatedFeed,
                floatingNotification = "Walkie: Rep $repName dispatched to ${targetDept.shortName}!"
            )
        }
    }

    fun resolveActiveIncident() {
        val incident = _gameplayState.value.activeIncident ?: return
        soundEngine.playCashRegister()

        _gameplayState.update { state ->
            state.copy(
                revenue = state.revenue + incident.rewardRevenue,
                activeIncident = null,
                floatingNotification = "Incident Resolved! Earned +$${incident.rewardRevenue} store bonus!"
            )
        }
    }

    // --- Order Pickup Secondary Station Actions ---

    fun togglePickupStation(open: Boolean) {
        _gameplayState.update { it.copy(isPickupStationOpen = open) }
    }

    fun scanPickupOrder(order: PickupOrder) {
        soundEngine.playScannerBeep()
        _gameplayState.update { state ->
            val updated = state.pickupOrders.map {
                if (it.orderId == order.orderId) it.copy(isScanned = true) else it
            }
            state.copy(pickupOrders = updated)
        }
    }

    fun findPickupBin(order: PickupOrder) {
        soundEngine.playScannerBeep()
        _gameplayState.update { state ->
            val updated = state.pickupOrders.map {
                if (it.orderId == order.orderId) it.copy(isBinFound = true) else it
            }
            state.copy(pickupOrders = updated)
        }
    }

    fun completePickupOrder(order: PickupOrder) {
        soundEngine.playCashRegister()
        val orderReward = 350
        _gameplayState.update { state ->
            val remaining = state.pickupOrders.filterNot { it.orderId == order.orderId }
            state.copy(
                pickupOrders = remaining,
                revenue = state.revenue + orderReward,
                customersServedCount = state.customersServedCount + 1,
                floatingNotification = "Order ${order.orderId} Handed Off! +$$orderReward!"
            )
        }
    }

    fun triggerIntercomAnnouncement() {
        val state = _gameplayState.value
        if (state.intercomCooldownRemaining > 0f) return

        soundEngine.playIntercom()
        val upgrades = gameProgress.value.purchasedUpgrades.split(",")
        val hasPA = upgrades.contains(HostUpgradeType.INTERCOM_MEGAPHONE.upgradeId)
        val cooldown = if (hasPA) 15f else 30f

        _gameplayState.update {
            it.copy(
                isIntercomActive = true,
                intercomCooldownRemaining = cooldown,
                floatingNotification = "📢 PA Promo: All store service speeds boosted +40%!"
            )
        }

        viewModelScope.launch {
            delay(12000L)
            _gameplayState.update { it.copy(isIntercomActive = false) }
        }
    }

    fun applyCoupon() {
        val current = _gameplayState.value.activeDeskCustomer ?: return
        val state = _gameplayState.value
        if (state.couponChargesRemaining <= 0 || current.isCouponApplied) return

        soundEngine.playCustomerHappy()
        _gameplayState.update {
            val updated = current.copy(
                isCouponApplied = true,
                currentPatience = (current.currentPatience + 35f).coerceAtMost(current.maxPatience + 25f),
                potentialSpending = (current.potentialSpending * 1.25f).toInt()
            )
            it.copy(
                activeDeskCustomer = updated,
                couponChargesRemaining = it.couponChargesRemaining - 1,
                floatingNotification = "🎟️ VIP Coupon applied! Customer patience & spend boosted!"
            )
        }
    }

    fun callManagerToDesk() {
        val current = _gameplayState.value.activeDeskCustomer ?: return
        val state = _gameplayState.value
        if (state.managerCallCooldownRemaining > 0f) return

        soundEngine.playWalkieSquelch()
        _gameplayState.update {
            val updated = current.copy(
                isManagerAssisted = true,
                currentPatience = current.maxPatience,
                currentDialogue = "Manager Dave: 'I apologize for the wait! Let me authorize that price match right away.'"
            )
            it.copy(
                activeDeskCustomer = updated,
                managerCallCooldownRemaining = 20f,
                floatingNotification = "👔 Manager Dave stepped in to resolve escalation!"
            )
        }
    }

    fun triggerSecurityAlert() {
        val current = _gameplayState.value.activeDeskCustomer ?: return
        val state = _gameplayState.value
        if (state.securityAlertCooldownRemaining > 0f) return

        if (current.archetype.isShoplifter) {
            soundEngine.playSecurityAlarm()
            val recoveredValue = 1500
            _gameplayState.update {
                it.copy(
                    activeDeskCustomer = null,
                    revenue = it.revenue + recoveredValue,
                    shopliftersCaughtCount = it.shopliftersCaughtCount + 1,
                    securityAlertCooldownRemaining = 15f,
                    floatingNotification = "🚨 AP Loss Prevention stopped shoplifter! +$$recoveredValue saved!"
                )
            }
        } else {
            soundEngine.playCustomerAngry()
            _gameplayState.update {
                val updated = current.copy(
                    currentPatience = (current.currentPatience - 35f).coerceAtLeast(0f),
                    currentDialogue = "Excuse me?! Why is security looking inside my coat?!"
                )
                it.copy(
                    activeDeskCustomer = updated,
                    securityAlertCooldownRemaining = 15f,
                    floatingNotification = "⚠️ False Alarm! Customer was offended."
                )
            }
        }
    }

    fun togglePause() {
        _gameplayState.update { it.copy(isPaused = !it.isPaused) }
    }

    fun toggleGameSpeed() {
        _gameplayState.update {
            val nextSpeed = when (it.gameSpeed) {
                1.0f -> 1.5f
                1.5f -> 2.0f
                else -> 1.0f
            }
            it.copy(gameSpeed = nextSpeed)
        }
    }

    fun toggleWalkieSheet(open: Boolean) {
        _gameplayState.update { it.copy(isWalkieSheetOpen = open) }
    }

    private fun onShiftComplete(state: GameplayUiState) {
        stopGameLoop()
        soundEngine.playVictoryFanfare()

        val shift = state.currentShift
        val rev = state.revenue
        val stars = when {
            rev >= shift.starThresholds[2] -> 3
            rev >= shift.starThresholds[1] -> 2
            rev >= shift.starThresholds[0] -> 1
            else -> 0
        }
        val isPassed = stars >= 1
        val wageEarned = (rev * 0.10f).toInt() + (stars * 150)

        val discovered = shift.allowedArchetypes.map { it.archetypeId }

        viewModelScope.launch {
            repository.recordShiftResult(
                shiftNumber = shift.shiftNumber,
                starsEarned = stars,
                revenueEarned = wageEarned,
                customersServed = state.customersServedCount,
                shopliftersCaught = state.shopliftersCaughtCount,
                shiftCsat = state.csatPercent,
                newDiscoveredArchetypes = discovered
            )
        }

        _currentScreen.value = GameScreen.ShiftSummary(
            shiftNumber = shift.shiftNumber,
            revenue = rev,
            stars = stars,
            customersServed = state.customersServedCount,
            angryWalkouts = state.angryWalkoutCount,
            shopliftersCaught = state.shopliftersCaughtCount,
            csatPercent = state.csatPercent,
            isPassed = isPassed,
            wageEarned = wageEarned
        )
    }

    fun purchaseUpgrade(upgrade: HostUpgradeType) {
        viewModelScope.launch {
            val success = repository.purchaseUpgrade(upgrade.upgradeId, upgrade.costDollars)
            if (success) {
                soundEngine.playCashRegister()
            } else {
                soundEngine.playCustomerAngry()
            }
        }
    }

    fun toggleSound(enabled: Boolean) {
        viewModelScope.launch {
            val current = repository.getProgress()
            repository.saveProgress(current.copy(soundEnabled = enabled))
        }
    }
}
