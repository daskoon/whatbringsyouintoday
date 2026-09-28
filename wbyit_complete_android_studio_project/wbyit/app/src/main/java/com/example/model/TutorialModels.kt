package com.example.model

enum class DaleTutorialStep(
    val stepIndex: Int,
    val title: String,
    val mentorDialogue: String,
    val requiredAction: String
) {
    WELCOME_TO_HOST_DESK(
        stepIndex = 1,
        title = "Meet Senior Host Dale (14-Year Vet)",
        mentorDialogue = "Welcome to the thunderdome, rookie. I'm Dale. I've stood at this front door through 14 Black Fridays and 3 corporate restructures. Our job is simple: greet 'em, figure out what they actually need, and route 'em before they wander into the breakroom looking for the bathroom.",
        requiredAction = "Tap 'GOT IT, DALE' to meet your first customer."
    ),
    FIRST_GREETING_LESSON(
        stepIndex = 2,
        title = "Lesson 1: The Sacred Question",
        mentorDialogue = "Here comes customer #1. Look at him — he looks confused and clutching a printed internet screenshot. Don't guess yet! Hit 'WHAT BRINGS YOU IN TODAY?' to get his story.",
        requiredAction = "Tap 'WHAT BRINGS YOU IN TODAY?' to listen to the clue."
    ),
    PARSE_THE_CLUE(
        stepIndex = 3,
        title = "Lesson 2: Decoding Retail Riddles",
        mentorDialogue = "Hear that? 'Braided HDMI cable with 120Hz for the game'. He didn't say the word 'TV', but 120Hz and HDMI means HOME THEATER. Tap the 'Home Theater' button on your bottom pad to send him over.",
        requiredAction = "Tap 'Home Theater' on the bottom pad."
    ),
    RADIO_BACKUP_LESSON(
        stepIndex = 4,
        title = "Lesson 3: The Blue Shirt Lifeline",
        mentorDialogue = "Nice routing! Now see customer #2? When a customer is asking about complex tech or seems impatient, you can tap the Walkie button on their card to dispatch a Blue Shirt rep directly to meet them. It doubles their service speed!",
        requiredAction = "Listen to customer #2 and route them when ready."
    ),
    SOLO_TRIAL(
        stepIndex = 5,
        title = "You're On Your Own, Kid",
        mentorDialogue = "Alright, you got the basics. I'm gonna lean against this pillar with my lukewarm coffee. Handle the rest of the morning. Watch out for people in trench coats or anyone asking for the general manager.",
        requiredAction = "Complete the rest of your shift!"
    ),
    COMPLETED(
        stepIndex = 6,
        title = "Orientation Passed",
        mentorDialogue = "Not bad, rookie! You survived day one without security tackling anyone. Clock out and hit the breakroom.",
        requiredAction = "Shift Complete."
    )
}
