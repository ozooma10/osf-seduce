Scriptname Fragments:TopicInfos:TIF_SeduceMainQuest_01001177 Extends TopicInfo Hidden Const

Function Fragment_End(ObjectReference akSpeakerRef)
    Actor partner = akSpeakerRef as Actor
    if partner
        OSFSeduce.ChooseInstalled(partner, Game.GetPlayer(), OSFSeduceManager.OptsFromQuest(GetOwningQuest()))
    endif
EndFunction
