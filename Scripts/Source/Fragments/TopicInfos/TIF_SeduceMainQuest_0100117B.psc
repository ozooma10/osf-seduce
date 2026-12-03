Scriptname Fragments:TopicInfos:TIF_SeduceMainQuest_0100117B Extends TopicInfo Hidden Const

Function Fragment_End(ObjectReference akSpeakerRef)
    Actor partner = akSpeakerRef as Actor
    if partner
        OSFSeduce.ChooseInstalled(Game.GetPlayer(), partner, OSFSeduceManager.OptsFromQuest(GetOwningQuest()))
    endif
EndFunction
