Scriptname OSFSeduceManager extends Quest

; --- OSF Intimacy callback token (so we can cleanly re-register on load) ---------
int iEncounterToken = 0

; --- config: runtime-editable via the companion terminal ----------------------
; Defaults mirror SAF Seduce's shipped values. Set the GlobalVariable record defaults in CK to match (affinity 25.0, anger 5.0).
GlobalVariable Property SeduceChangeAffinityGlobal Auto      ; 0/1 -- apply affinity reward?
GlobalVariable Property SeduceAffinityIncreaseGlobal Auto    ; affinity added per partner climax
GlobalVariable Property SeduceChangeAngerLevelGlobal Auto    ; 0/1 -- apply anger reduction?
GlobalVariable Property SeduceAngerLevelDecreaseGlobal Auto  ; anger subtracted per partner climax

; --- per-start scene overrides (fed to OSFIntimacyTypes:EncounterRequest at scene start) ----
; Tri-states store the OSF convention: -1 inherit the pack default, 0 force OFF, 1 force ON.
; Set the GlobalVariable record defaults in CK to -1 / -1 / -1 / 1.0 so an un-touched config = no override.
GlobalVariable Property SeduceStripMode Auto         ; strip actors:  -1 inherit / 0 off / 1 on
GlobalVariable Property SeduceLoopScale Auto         ; scene length multiplier (1.0 = unchanged)

; --- the relationship ActorValues ------------
ActorValue Property COM_Affinity Auto
ActorValue Property COM_AngerLevel Auto

; --- invite (PARTNER_PREFERENCES.md, slice 2) ----------------------------------
; The perk adds a "Seduce" activation choice on partners whose COM_Affinity reaches SeduceWillingAffinity.
; Its fragment calls Invite, which starts the greeting scene the pheromone otherwise gates.
Perk Property SeduceInvitePerk Auto
Scene Property SeduceGreetScene Auto
GlobalVariable Property SeduceInvited Auto           ; 1 only while Invite starts the scene
GlobalVariable Property SeduceWillingAffinity Auto   ; affinity needed before the choice is offered

; --- partner preferences (PARTNER_PREFERENCES.md) ------------------------------
; Saved with this quest. Arrays are created once with 128 slots, Papyrus's array limit.
; Speeds: 0 slow, 1 steady, 2 fast. Positions: 0 bridge, 1 down_dog.
Actor[] Partners          ; partner per slot; None = free
int[] PartnerSpeed
int[] PartnerPose
bool[] PartnerKnowsSpeed  ; the player has learned this partner's speed
bool[] PartnerKnowsPose
int[] PartnerMet          ; finished interactive encounters
int PartnerCount = 0
bool PreferencesEnabled = true  ; OSF Settings "preferences"; off = the original flat reward
bool InviteEnabled = true       ; OSF Settings "invite"; off = the pheromone is the only way in
float PreferenceAffinityMultiplier = 1.0
float FlatAffinityMultiplier = 1.0
float[] PartnerDeclineUntil     ; game time (days) until which this partner turns an invite down

; --- the one tracked encounter (the player's current Seduce encounter) --------
int CurrentEncounter = 0
bool CurrentInteractive = false  ; set at encounter start if preferences are on and the owner channel accepts our actions
Actor CurrentPartner
float CurrentSpeed = 1.0
string CurrentPose = ""
string CurrentNode = ""           ; global motion node as of the latest event
bool PartnerOnTop = false         ; the partner holds the "top" role, so lines are phrased from above
bool HaveEvaluated = false        ; a first evaluation happened, so a fix can be confirmed
bool LastSpeedOk = true           ; the previous evaluation's results, to notice a fix
bool LastPoseMissed = false
float LastEvalTime = 0.0
bool LastMatchedAll = false
float MatchedSeconds = 0.0       ; unpaused seconds with every preference matched
float CountedSeconds = 0.0       ; unpaused seconds before the finish began
float LastPartnerBar = 0.0       ; excitement, 0-100, as of the latest event
float LastPlayerBar = 0.0
bool FinishCaptured = false      ; the finish has begun and the bars below are final
float FinishPartner = 0.0        ; the partner's bar when the finish began: what the result is judged on
float FinishPlayer = 0.0
float LastHintTime = -100.0
int LastPartnerBucket = 0        ; partner excitement / 25, for rising crossings
int PositiveLine = 0
bool AskUsed = false
bool HoldingBack = false

; ---------------------------------------------------------------------------
; Lifecycle
; ---------------------------------------------------------------------------

; First load of a new/updated save: register once.
Event OnInit()
    Debug.Trace("OSFSeduce: onInit")
    RegisterCallbacks()
    RegisterForRemoteEvent(Game.GetPlayer(), "OnPlayerLoadGame")
EndEvent

; Every subsequent game load: the DLL forgot our callbacks, so re-register.
Event Actor.OnPlayerLoadGame(Actor akSender)
    Debug.Trace("OSFSeduce: OnPlayerLoadGame")
    CurrentEncounter = 0  ; encounters never survive a load, and no END is sent
    if SeduceInvited
        SeduceInvited.SetValue(0.0)  ; a save made inside Invite's window must not leave the gate open
    endif
    RegisterCallbacks()
EndEvent

; Register THIS instance (not the global library) so the handler can hold state.
; Only Seduce's own encounters are delivered (OSF Intimacy filters by owner). Release any prior
; token first so a re-register doesn't stack duplicate relays.
Function RegisterCallbacks()
    if iEncounterToken
        OSFIntimacy.UnregisterEncounterCallback(iEncounterToken)
    endif
    int mask = OSFIntimacy.EVENT_BEGIN() + OSFIntimacy.EVENT_STAGE() + OSFIntimacy.EVENT_CHANGE() + OSFIntimacy.EVENT_CLIMAX() \
        + OSFIntimacy.EVENT_END() + OSFIntimacy.EVENT_EXCITEMENT() + OSFIntimacy.EVENT_CONTROL() + OSFIntimacy.EVENT_ACTION()
    iEncounterToken = OSFIntimacy.RegisterEncounterCallback(self, "OnEncounterEvent", OSFSeduce.Owner(), mask)
    if !iEncounterToken
        Debug.Trace("OSFSeduce: could not register for OSF Intimacy events; is OSF Intimacy installed?")
    endif
    InitializeSettings()
EndFunction

; ---------------------------------------------------------------------------
; OSF Settings page (SFSE/Plugins/OSF/Settings/schemas/osf.seduce.json). Registrations are cleared on
; load, so this runs from RegisterCallbacks on init and after every load. Without OSF Settings the
; defaults stay: preferences on.
; ---------------------------------------------------------------------------

string Function SettingsId()
    return "osf.seduce"
EndFunction

Function InitializeSettings()
    ApplyInvitePerk()
    ; Quest variables survive a load even when the player has since removed OSF Settings.
    PreferenceAffinityMultiplier = 1.0
    FlatAffinityMultiplier = 1.0
    if !OSFSettings.IsReady()
        return
    endif
    if OSFSettings.RegisterForChanges(self, SettingsId())
        ReadSettings()
    endif
    OSFSettings.RegisterAction(self, SettingsId(), "forget")
EndFunction

Function ReadSettings()
    PreferencesEnabled = OSFSettings.GetBool(SettingsId(), "preferences", true)
    InviteEnabled = OSFSettings.GetBool(SettingsId(), "invite", true)
    PreferenceAffinityMultiplier = OSFSettings.GetInt(SettingsId(), "preferenceAffinityPercent", 100) / 100.0
    FlatAffinityMultiplier = OSFSettings.GetInt(SettingsId(), "flatAffinityPercent", 100) / 100.0
    if SeduceWillingAffinity
        SeduceWillingAffinity.SetValue(OSFSettings.GetInt(SettingsId(), "willingAffinity", 300) as float)
    endif
    ApplyInvitePerk()
EndFunction

Function OnOSFSettingChanged(String modId, String key)
    ReadSettings()
EndFunction

Function OnOSFAction(String modId, String actionId, String invocation)
    if actionId != "forget"
        OSFSettings.CompleteAction(invocation, false, "Unknown action.")
        return
    endif
    int forgotten = 0
    int i = 0
    while Partners && i < PartnerCount
        if PartnerKnowsSpeed[i] || PartnerKnowsPose[i]
            forgotten += 1
        endif
        PartnerKnowsSpeed[i] = false
        PartnerKnowsPose[i] = false
        i += 1
    endwhile
    string resultText = "No learned preferences to clear."
    if forgotten == 1
        resultText = "Cleared learned preferences for one partner."
    elseif forgotten > 1
        resultText = "Cleared learned preferences for " + forgotten + " partners."
    endif
    OSFSettings.CompleteAction(invocation, true, resultText)
EndFunction

; ---------------------------------------------------------------------------
; Policy layer (instance methods -- can read Properties / GlobalVariables)
; ---------------------------------------------------------------------------

; Interactive player encounters run the preference loop and are rewarded once, at END, on how far along the
; partner was when the finish began. Every other Seduce encounter, and every encounter with the loop
; switched off, keeps the original rule: a flat reward per partner climax.
Function OnEncounterEvent(OSFIntimacyTypes:EncounterEvent akEvent)
    int type = akEvent.Type
    if type == OSFIntimacy.EVENT_BEGIN()
        BeginTracking(akEvent)
        return
    endif
    if akEvent.Encounter == CurrentEncounter && CurrentInteractive
        OnTrackedEvent(akEvent)
        return
    endif
    if akEvent.Encounter == CurrentEncounter && type == OSFIntimacy.EVENT_END()
        CurrentEncounter = 0
    endif
    if type == OSFIntimacy.EVENT_CLIMAX()
        RewardClimax(akEvent)
    endif
EndFunction

; A partner climaxed. Content names the role on its climax cue, so ActorRef is that participant;
; content without one rewards every non-player participant once per climax.
Function RewardClimax(OSFIntimacyTypes:EncounterEvent akEvent)
    Actor player = Game.GetPlayer()
    if akEvent.ActorRef
        if akEvent.ActorRef != player
            ApplyRelationshipReward(akEvent.ActorRef)
        endif
        return
    endif
    Actor[] cast = OSFIntimacy.GetEncounterCast(akEvent.Encounter)
    int i = 0
    while i < cast.Length
        if cast[i] && cast[i] != player
            ApplyRelationshipReward(cast[i])
        endif
        i += 1
    endwhile
EndFunction

Function ApplyRelationshipReward(Actor akNPC, float afScale = 1.0)
    ApplyRelationshipChanges(akNPC, afScale * FlatAffinityMultiplier, afScale)
EndFunction

Function ApplyRelationshipChanges(Actor akNPC, float afAffinityScale, float afAngerScale)
    if afAffinityScale > 0.0 && SeduceChangeAffinityGlobal.GetValue() == 1.0 && COM_Affinity
        float gain = SeduceAffinityIncreaseGlobal.GetValue() * afAffinityScale
        akNPC.SetValue(COM_Affinity, akNPC.GetValue(COM_Affinity) + gain)
        Debug.Trace("OSFSeduce: +" + gain + " affinity on " + akNPC)
    endif
    if afAngerScale > 0.0 && SeduceChangeAngerLevelGlobal.GetValue() == 1.0 && COM_AngerLevel
        float relief = SeduceAngerLevelDecreaseGlobal.GetValue() * afAngerScale
        akNPC.SetValue(COM_AngerLevel, akNPC.GetValue(COM_AngerLevel) - relief)
        Debug.Trace("OSFSeduce: -" + relief + " anger on " + akNPC)
    endif
EndFunction

; ---------------------------------------------------------------------------
; Invite: the player-initiated way in for willing partners
; ---------------------------------------------------------------------------

; Gives or removes the perk that offers the "Seduce" activation choice.
Function ApplyInvitePerk()
    Actor player = Game.GetPlayer()
    if !SeduceInvitePerk
        return
    endif
    if InviteEnabled && !player.HasPerk(SeduceInvitePerk)
        player.AddPerk(SeduceInvitePerk)
    elseif !InviteEnabled && player.HasPerk(SeduceInvitePerk)
        player.RemovePerk(SeduceInvitePerk)
    endif
EndFunction

; Called by the perk's fragment when the player picks "Seduce" on a partner. The perk's conditions already
; require a living adult of a playable race, out of combat and scenes, with enough affinity; this adds the
; checks conditions cannot make and starts the greeting scene with that partner.
Function Invite(Actor akPartner)
    Actor player = Game.GetPlayer()
    if !InviteEnabled || !akPartner || akPartner == player || !SeduceGreetScene
        return
    endif
    if !OSFSeduce.AreAdultActors(akPartner, player)
        return
    endif
    if OSFIntimacy.GetEncounterForActor(player) > 0 || OSFIntimacy.GetEncounterForActor(akPartner) > 0 || SeduceGreetScene.IsPlaying()
        return
    endif
    int slot = PartnerSlot(akPartner)
    if slot >= 0 && PartnerDeclineUntil[slot] > Utility.GetCurrentGameTime()
        Debug.Notification("They're not in the mood right now.")
        return
    endif
    ReferenceAlias speaker = GetAlias(0) as ReferenceAlias  ; SeduceSpeakerAlias, the scene's partner actor
    if speaker
        speaker.ForceRefTo(akPartner)
    endif
    ; The scene's conditions accept the pheromone or this flag. It is raised only around Start so that
    ; talking to anyone else never opens the scene.
    SeduceInvited.SetValue(1.0)
    SeduceGreetScene.Start()
    Utility.Wait(1.0)
    SeduceInvited.SetValue(0.0)
    if !SeduceGreetScene.IsPlaying()
        Debug.Trace("OSFSeduce: invite scene did not start for " + akPartner)
    endif
EndFunction

; ---------------------------------------------------------------------------
; Partner preference loop (PARTNER_PREFERENCES.md)
; ---------------------------------------------------------------------------

; A new Seduce encounter. It is tracked when the player and one partner are in it; it runs the loop
; when the owner channel accepts our actions, which Intimacy allows only for interactive encounters.
Function BeginTracking(OSFIntimacyTypes:EncounterEvent akEvent)
    Actor player = Game.GetPlayer()
    Actor[] cast = OSFIntimacy.GetEncounterCast(akEvent.Encounter)
    Actor partner = None
    bool hasPlayer = false
    int i = 0
    while i < cast.Length
        if cast[i] == player
            hasPlayer = true
        elseif cast[i] && !partner
            partner = cast[i]
        endif
        i += 1
    endwhile
    if !hasPlayer || !partner
        return  ; an NPC-only encounter uses flat rewards alongside the player's tracked encounter
    endif
    CurrentInteractive = false
    CurrentEncounter = akEvent.Encounter
    CurrentPartner = partner
    CurrentSpeed = akEvent.Speed
    CurrentPose = akEvent.EntryPose
    CurrentNode = akEvent.Node
    HaveEvaluated = false
    LastSpeedOk = true
    LastPoseMissed = false
    LastEvalTime = Utility.GetCurrentRealTime()
    LastMatchedAll = false
    MatchedSeconds = 0.0
    CountedSeconds = 0.0
    LastPartnerBar = 0.0
    LastPlayerBar = 0.0
    FinishCaptured = false
    FinishPartner = 0.0
    FinishPlayer = 0.0
    LastHintTime = -100.0
    LastPartnerBucket = 0
    AskUsed = false
    HoldingBack = false
    string owner = OSFSeduce.Owner()
    CurrentInteractive = PreferencesEnabled && OSFIntimacy.SetEncounterAction(CurrentEncounter, owner, "ask", "Ask what they like", true)
    if !CurrentInteractive
        return
    endif
    OSFIntimacy.SetEncounterAction(CurrentEncounter, owner, "hold", "Hold back", true)
    PartnerOnTop = PartnerRole() == "top"
    Evaluate(false)
    StartTimer(5.0, 1)
EndFunction

; The partner's role in the current encounter, "" when it cannot be read.
string Function PartnerRole()
    Actor[] cast = OSFIntimacy.GetEncounterCast(CurrentEncounter)
    string[] roles = OSFIntimacy.GetEncounterRoles(CurrentEncounter)
    int i = cast.Find(CurrentPartner)
    if i >= 0 && i < roles.Length
        return roles[i]
    endif
    return ""
EndFunction

; Every five seconds while the player's encounter runs: re-read the bars and evaluate, so the partner reacts
; between Intimacy's events, which arrive only on stage changes, controls and 25-point bar crossings.
Event OnTimer(int aiTimerID)
    if aiTimerID != 1 || CurrentEncounter == 0 || !CurrentInteractive || FinishCaptured
        return
    endif
    Accumulate()
    LastPartnerBar = Math.Max(OSFIntimacy.GetExcitement(CurrentEncounter, CurrentPartner), 0.0)
    LastPlayerBar = Math.Max(OSFIntimacy.GetExcitement(CurrentEncounter, Game.GetPlayer()), 0.0)
    if IsFinishingNode(CurrentNode)
        CaptureFinish(LastPartnerBar, LastPlayerBar)
        return
    endif
    Evaluate(false)
    StartTimer(5.0, 1)
EndEvent

Function OnTrackedEvent(OSFIntimacyTypes:EncounterEvent akEvent)
    int type = akEvent.Type
    Accumulate()
    if type == OSFIntimacy.EVENT_END()
        FinishEncounter(akEvent)
        return
    endif
    if type == OSFIntimacy.EVENT_ACTION()
        OnAction(akEvent.ActionId)
        return
    endif
    if type == OSFIntimacy.EVENT_CLIMAX()
        ; A climax resets that bar, so it is too late to read. Content that never entered a known finishing
        ; node is judged on the bars as of the event before this one.
        CaptureFinish(LastPartnerBar, LastPlayerBar)
        return
    endif
    if akEvent.Node != ""
        CurrentNode = akEvent.Node
    endif
    if type == OSFIntimacy.EVENT_CHANGE()
        PartnerOnTop = PartnerRole() == "top"  ; roles can rebind when the activity changes
    endif
    LastPartnerBar = Math.Max(OSFIntimacy.GetExcitement(CurrentEncounter, CurrentPartner), 0.0)
    LastPlayerBar = Math.Max(OSFIntimacy.GetExcitement(CurrentEncounter, Game.GetPlayer()), 0.0)
    if !FinishCaptured && IsFinishingNode(akEvent.Node)
        CaptureFinish(LastPartnerBar, LastPlayerBar)
    endif
    if FinishCaptured
        return  ; the finish is under way: nothing more to judge, and no hints over it
    endif
    CurrentSpeed = akEvent.Speed
    CurrentPose = akEvent.EntryPose
    bool rising = false
    if type == OSFIntimacy.EVENT_EXCITEMENT()
        int bucket = (LastPartnerBar / 25.0) as int
        rising = bucket > LastPartnerBucket && bucket >= 2
        LastPartnerBucket = bucket
    endif
    Evaluate(rising)
EndFunction

; Seduce's own finishing clips. Papyrus has no substring test, so they are listed.
bool Function IsFinishingNode(string asNode)
    return asNode == "osf_seduce_bridge/climax" || asNode == "osf_seduce_downdog/climax" || asNode == "osf_seduce_eagle/climax"
EndFunction

; Seduce's introductions. The partner stays quiet in them: nothing has happened yet to react to.
bool Function IsIntroNode(string asNode)
    return asNode == "osf_seduce_bridge" || asNode == "osf_seduce_downdog" || asNode == "osf_seduce_eagle"
EndFunction

; Fixes the bars the result is judged on, once, and stops shaping the partner's bar.
Function CaptureFinish(float afPartner, float afPlayer)
    if FinishCaptured
        return
    endif
    FinishCaptured = true
    FinishPartner = afPartner
    FinishPlayer = afPlayer
    CancelTimer(1)
    LastMatchedAll = false
    OSFIntimacy.SetExcitementModifier(CurrentEncounter, CurrentPartner, OSFSeduce.Owner(), 1.0)
    Debug.Trace("OSFSeduce: finish began with partner " + afPartner + ", player " + afPlayer)
EndFunction

; Adds the time since the previous event to the counters, using the state that held during it.
Function Accumulate()
    float now = Utility.GetCurrentRealTime()
    float elapsed = now - LastEvalTime
    LastEvalTime = now
    if elapsed <= 0.0 || CurrentSpeed <= 0.0 || FinishCaptured
        return
    endif
    CountedSeconds += elapsed
    if LastMatchedAll
        MatchedSeconds += elapsed
    endif
EndFunction

; Sets the partner's modifier from the current speed and position, and gives at most one hint. Runs in
; Manual and Auto alike: in Auto the scene finishes when either bar fills, so the partner's rate decides
; who gets there first.
Function Evaluate(bool abRising)
    string owner = OSFSeduce.Owner()
    if CurrentSpeed <= 0.0
        OSFIntimacy.SetExcitementModifier(CurrentEncounter, CurrentPartner, owner, 1.0)
        LastMatchedAll = false
        return
    endif
    int slot = PartnerSlot(CurrentPartner)
    int wantSpeed = PreferredSpeed(slot)
    int wantPose = PreferredPose(slot)
    int pose = PoseCode(CurrentPose)
    int band = SpeedBand(CurrentSpeed)
    bool speedOk = band == wantSpeed
    bool poseOk = pose == wantPose
    bool poseMissed = pose >= 0 && !poseOk
    bool allMatched = speedOk && !poseMissed
    ; The player's own bar fills at 1.0. Matched, the partner gains on the player; with one preference missed
    ; they fall behind; with both missed their bar barely moves, so waiting alone does not get them there.
    float rate = 0.25
    if allMatched
        rate = 1.3
    elseif speedOk || poseOk
        rate = 0.7
    endif
    OSFIntimacy.SetExcitementModifier(CurrentEncounter, CurrentPartner, owner, rate)
    LastMatchedAll = allMatched

    ; A preference that was missed at the previous evaluation and is matched now: the player just fixed it.
    bool fixed = HaveEvaluated && ((!LastSpeedOk && speedOk) || (LastPoseMissed && !poseMissed))
    HaveEvaluated = true
    LastSpeedOk = speedOk
    LastPoseMissed = poseMissed
    if IsIntroNode(CurrentNode) || IsFinishingNode(CurrentNode)
        return
    endif

    float now = Utility.GetCurrentRealTime()
    if fixed
        if now - LastHintTime >= 2.0
            Say(PositiveLineText(), 1, now)
        endif
        return
    endif
    if now - LastHintTime < 10.0
        return
    endif
    if !speedOk
        string hint = "\"Faster.\""
        if band > wantSpeed
            hint = "\"Slower...\""
        endif
        if KnowsSpeed(slot)
            hint += " (they like it " + SpeedWord(wantSpeed) + ")"
        endif
        Say(hint, 2, now)
    elseif poseMissed
        string hint = PoseHint(wantPose)
        if KnowsPose(slot)
            hint += " (" + PoseWord(wantPose) + ")"
        endif
        Say(hint, 2, now)
    elseif abRising && allMatched
        Say(PositiveLineText(), 1, now)
    endif
EndFunction

; What the partner says to ask for the other position, phrased for whether they are on top or below.
string Function PoseHint(int aiWantPose)
    if aiWantPose == 1
        if PartnerOnTop
            return "\"Turn around for me.\""
        endif
        return "\"Turn me around.\""
    endif
    if PartnerOnTop
        return "\"Lie back. I want to see you.\""
    endif
    return "\"I want to see you.\""
EndFunction

; Encouragement, rotating so it does not repeat back to back.
string Function PositiveLineText()
    PositiveLine += 1
    int pick = PositiveLine % 4
    if pick == 0
        return "\"Just like that.\""
    elseif pick == 1
        return "\"Yes... better.\""
    elseif pick == 2
        return "\"Don't stop.\""
    endif
    return "\"Mm, that's it.\""
EndFunction

Function Say(string asText, int aiTone, float afNow)
    OSFIntimacy.SetEncounterPrompt(CurrentEncounter, OSFSeduce.Owner(), asText, 6.0, aiTone)
    LastHintTime = afNow
EndFunction

Function OnAction(string asId)
    string owner = OSFSeduce.Owner()
    if asId == "ask" && !AskUsed
        AskUsed = true
        OSFIntimacy.SetEncounterAction(CurrentEncounter, owner, "ask", "Ask what they like", false)
        int slot = PartnerSlot(CurrentPartner)
        string answer = "You already know what they like."
        if !KnowsSpeed(slot)
            answer = "\"I like it " + SpeedWord(PreferredSpeed(slot)) + ".\""
            Learn(slot, true, false)
        elseif !KnowsPose(slot)
            answer = "\"" + PoseAnswer(PreferredPose(slot)) + "\""
            Learn(slot, false, true)
        endif
        Say(answer, 0, Utility.GetCurrentRealTime())
    elseif asId == "hold"
        HoldingBack = !HoldingBack
        float rate = 1.0
        string label = "Hold back"
        if HoldingBack
            rate = 0.3
            label = "Let go"
        endif
        OSFIntimacy.SetExcitementModifier(CurrentEncounter, Game.GetPlayer(), owner, rate)
        OSFIntimacy.SetEncounterAction(CurrentEncounter, owner, "hold", label, true)
    endif
EndFunction

; Judges the encounter once, on the partner's bar at the moment the finish began, and pays the reward.
; An encounter that was stopped or interrupted before its finish pays nothing.
;   score = 0.3 + 1.2 x partner bar / 100, plus 0.5 when both bars were at 85 or more ("together")
; With the default amount of 25 that is 7.5 affinity for finishing with the partner's bar empty, about 33
; with it at 85, and 50 for finishing together.
Function FinishEncounter(OSFIntimacyTypes:EncounterEvent akEvent)
    int handle = CurrentEncounter
    Actor partner = CurrentPartner
    CurrentEncounter = 0
    CancelTimer(1)
    if akEvent.Outcome == OSFIntimacy.OUTCOME_INTERRUPTED()
        Debug.Notification(InterruptionMessage(akEvent.Reason))
        Debug.Trace("OSFSeduce: encounter " + handle + " interrupted (" + akEvent.Reason + "); no reward")
        return
    endif
    if !FinishCaptured
        Debug.Trace("OSFSeduce: encounter " + handle + " ended before its finish; no reward")
        return
    endif
    bool satisfied = FinishPartner >= 85.0
    bool together = satisfied && FinishPlayer >= 85.0
    float score = 0.3 + 1.2 * Math.Min(FinishPartner, 100.0) / 100.0
    if together
        score += 0.5
    endif
    ApplyRelationshipChanges(partner, score * PreferenceAffinityMultiplier, score)
    int slot = PartnerSlot(partner)
    if slot >= 0
        PartnerMet[slot] = PartnerMet[slot] + 1
    endif
    if together
        Debug.Notification("Your partner is deeply satisfied. You finished together.")
    elseif satisfied
        Debug.Notification("Your partner is satisfied.")
    elseif FinishPartner >= 50.0
        Debug.Notification("Your partner is content, but wasn't there yet.")
    else
        Debug.Notification("Your partner was left wanting. You finished too soon.")
        if slot >= 0
            PartnerDeclineUntil[slot] = Utility.GetCurrentGameTime() + 1.0  ; they decline for a game day
        endif
    endif
    float fraction = 0.0
    if CountedSeconds > 0.0
        fraction = MatchedSeconds / CountedSeconds
    endif
    if CountedSeconds >= 20.0 && fraction >= 0.6 && !(KnowsSpeed(slot) && KnowsPose(slot))
        Learn(slot, true, true)
        Debug.Notification("You've learned what they like.")
    endif
    Debug.Trace("OSFSeduce: encounter " + handle + " score " + score + ", partner " + FinishPartner + ", player " + FinishPlayer + ", matched " + fraction)
EndFunction

; Why OSF Intimacy ended the encounter early, in the player's words (EncounterEvent.Reason on END).
string Function InterruptionMessage(string asReason)
    if asReason == "combat"
        return "Interrupted: someone started a fight."
    elseif asReason == "death"
        return "Interrupted: someone involved died."
    elseif asReason == "unloaded"
        return "Interrupted: your partner is out of reach."
    elseif asReason == "finisher-unavailable"
        return "The scene couldn't reach its finish and stopped."
    endif
    return "The scene stopped unexpectedly."
EndFunction

; --- partner records ----------------------------------------------------------

; The partner's slot, creating it on first meeting. -1 when all 128 slots are taken: preferences
; then come straight from the form ID and nothing learned is kept.
int Function PartnerSlot(Actor akPartner)
    if !Partners
        Partners = new Actor[128]
        PartnerSpeed = new int[128]
        PartnerPose = new int[128]
        PartnerKnowsSpeed = new bool[128]
        PartnerKnowsPose = new bool[128]
        PartnerMet = new int[128]
        PartnerCount = 0
    endif
    if !PartnerDeclineUntil
        PartnerDeclineUntil = new float[128]
    endif
    int slot = Partners.Find(akPartner)
    if slot >= 0 || PartnerCount >= 128
        return slot
    endif
    slot = PartnerCount
    PartnerCount += 1
    Partners[slot] = akPartner
    PartnerSpeed[slot] = DerivedSpeed(akPartner)
    PartnerPose[slot] = DerivedPose(akPartner)
    return slot
EndFunction

; Stable per actor without any setup: derived from the form ID.
int Function FormSeed(Actor akPartner)
    int id = akPartner.GetFormID()
    if id < 0
        id = -(id + 1)
    endif
    return id
EndFunction

int Function DerivedSpeed(Actor akPartner)
    return (FormSeed(akPartner) / 7) % 3
EndFunction

int Function DerivedPose(Actor akPartner)
    return (FormSeed(akPartner) / 5) % 2
EndFunction

int Function PreferredSpeed(int aiSlot)
    if aiSlot >= 0
        return PartnerSpeed[aiSlot]
    endif
    return DerivedSpeed(CurrentPartner)
EndFunction

int Function PreferredPose(int aiSlot)
    if aiSlot >= 0
        return PartnerPose[aiSlot]
    endif
    return DerivedPose(CurrentPartner)
EndFunction

bool Function KnowsSpeed(int aiSlot)
    return aiSlot >= 0 && PartnerKnowsSpeed[aiSlot]
EndFunction

bool Function KnowsPose(int aiSlot)
    return aiSlot >= 0 && PartnerKnowsPose[aiSlot]
EndFunction

Function Learn(int aiSlot, bool abSpeed, bool abPose)
    if aiSlot < 0
        return
    endif
    if abSpeed
        PartnerKnowsSpeed[aiSlot] = true
    endif
    if abPose
        PartnerKnowsPose[aiSlot] = true
    endif
EndFunction

; 0 slow below 0.85x, 2 fast from 1.25x, otherwise 1 steady.
int Function SpeedBand(float afSpeed)
    if afSpeed < 0.85
        return 0
    elseif afSpeed >= 1.25
        return 2
    endif
    return 1
EndFunction

; 0 bridge, 1 down_dog, -1 any other pack's position (neither matched nor missed).
int Function PoseCode(string asPose)
    if asPose == "bridge"
        return 0
    elseif asPose == "down_dog"
        return 1
    endif
    return -1
EndFunction

string Function SpeedWord(int aiSpeed)
    if aiSpeed == 0
        return "slow"
    elseif aiSpeed == 2
        return "fast"
    endif
    return "steady"
EndFunction

string Function PoseWord(int aiPose)
    if aiPose == 1
        return "they like it from behind"
    endif
    return "they like to see you"
EndFunction

string Function PoseAnswer(int aiPose)
    if aiPose == 1
        return "From behind."
    endif
    return "Face to face. I want to see you."
EndFunction

; ---------------------------------------------------------------------------
; Config mutators -- called by the companion terminal fragments so the actual
; logic stays in version control (the fragments are one-liners). Defaults match
; SAF Seduce's terminal (affinity steps by 25, anger by 5).
; ---------------------------------------------------------------------------

Function SetAffinityEnabled(bool abEnabled)
    float v = 0.0
    if abEnabled
        v = 1.0
    endif
    SeduceChangeAffinityGlobal.SetValue(v)
EndFunction

Function NudgeAffinityAmount(float afDelta)
    float v = SeduceAffinityIncreaseGlobal.GetValue() + afDelta
    if v < 0.0
        v = 0.0
    endif
    SeduceAffinityIncreaseGlobal.SetValue(v)
EndFunction

Function SetAngerEnabled(bool abEnabled)
    float v = 0.0
    if abEnabled
        v = 1.0
    endif
    SeduceChangeAngerLevelGlobal.SetValue(v)
EndFunction

Function NudgeAngerAmount(float afDelta)
    float v = SeduceAngerLevelDecreaseGlobal.GetValue() + afDelta
    if v < 0.0
        v = 0.0
    endif
    SeduceAngerLevelDecreaseGlobal.SetValue(v)
EndFunction

; Restore shipped defaults in one button (affinity/anger AND the scene overrides).
Function ResetConfigDefaults()
    SeduceChangeAffinityGlobal.SetValue(1.0)
    SeduceAffinityIncreaseGlobal.SetValue(25.0)
    SeduceChangeAngerLevelGlobal.SetValue(1.0)
    SeduceAngerLevelDecreaseGlobal.SetValue(5.0)
    SeduceStripMode.SetValue(-1.0)       ; inherit
    SeduceLoopScale.SetValue(1.0)        ; no scaling
EndFunction

; Read current settings to the HUD (terminal "show settings" button).
Function ShowConfig()
    Debug.Notification("Affinity reward: " + (SeduceChangeAffinityGlobal.GetValue() as int) + " (amount " + (SeduceAffinityIncreaseGlobal.GetValue() as int) + ")")
    Debug.Notification("Anger reduction: " + (SeduceChangeAngerLevelGlobal.GetValue() as int) + " (amount " + (SeduceAngerLevelDecreaseGlobal.GetValue() as int) + ")")
    Debug.Notification("Strip: " + TriStateLabel(SeduceStripMode))
    Debug.Notification("Scene length: " + SeduceLoopScale.GetValue() + "x")
EndFunction

; ---------------------------------------------------------------------------
; Scene-override config -- read by BuildSceneOptions at scene start, mutated by
; the companion terminal. Tri-states use the OSF convention (-1/0/1).
; ---------------------------------------------------------------------------

; Build the per-start SceneOptions from the current config. Each field is only
; written when its GlobalVariable property is filled; an unfilled one leaves the
; struct default (StripMode/.. = -1 inherit, LoopScale = 1.0 no-op), so a missing
; record can never accidentally force a policy off.
OSFIntimacyTypes:EncounterRequest Function BuildSceneOptions()
    OSFIntimacyTypes:EncounterRequest opts = new OSFIntimacyTypes:EncounterRequest
    if SeduceStripMode
        opts.StripMode = SeduceStripMode.GetValue() as int
    endif
    if SeduceLoopScale
        opts.LengthScale = SeduceLoopScale.GetValue()
    endif
    return opts
EndFunction

; Stateless bridge for the dialogue fragments: cast a passed-in quest (the topic's
; GetOwningQuest()) to this manager and return its configured SceneOptions, or None
; if the cast fails (manager not on that quest) so the scene still plays with pack
; defaults. Global so a TIF fragment can call it without holding a property:
;   OSFSeduce.BridgePlayerTop(akSpeaker, OSFSeduceManager.OptsFromQuest(GetOwningQuest()))
OSFIntimacyTypes:EncounterRequest Function OptsFromQuest(Quest akQuest) global
    OSFSeduceManager mgr = akQuest as OSFSeduceManager
    if mgr
        return mgr.BuildSceneOptions()
    endif
    return None
EndFunction

; Terminal mutators -- cycle the tri-states INHERIT -> OFF -> ON -> INHERIT.
Function CycleStripMode()
    SeduceStripMode.SetValue(NextTriState(SeduceStripMode.GetValue()))
EndFunction

; Scene length: set the multiplier directly (terminal presets), clamped to a sane
; 0.25 .. 5.0 (the Director hard-caps at 20x; this terminal range is the practical one).
Function SetLoopScale(float afValue)
    float v = afValue
    if v < 0.25
        v = 0.25
    elseif v > 5.0
        v = 5.0
    endif
    SeduceLoopScale.SetValue(v)
EndFunction

; Step the multiplier by afDelta (fine +/- buttons); shares SetLoopScale's clamp.
Function NudgeLoopScale(float afDelta)
    SetLoopScale(SeduceLoopScale.GetValue() + afDelta)
EndFunction

; -1 -> 0 -> 1 -> -1
float Function NextTriState(float afValue)
    int v = afValue as int
    if v == -1
        return 0.0
    elseif v == 0
        return 1.0
    endif
    return -1.0
EndFunction

string Function TriStateLabel(GlobalVariable akMode)
    if !akMode
        return "inherit"
    endif
    int v = akMode.GetValue() as int
    if v == 0
        return "off"
    elseif v == 1
        return "on"
    endif
    return "inherit"
EndFunction

; ---------------------------------------------------------------------------
; Debug helpers -- the OSF analog of SAF's version/force-update terminal. OSF
; has no save-version migration; the useful dev actions are rescanning packs
; (after editing pack JSON) and reporting the framework version.
; ---------------------------------------------------------------------------

; Rescan Data/OSF packs (picks up edited *.osf.json without a game restart).
Function ReloadPacks()
    OSFSeduce.Reload()
EndFunction

Function ShowVersion()
    Debug.Notification("OSF framework v" + OSF.GetVersion())
EndFunction
