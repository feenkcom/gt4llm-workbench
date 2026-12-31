"
I am a workbench activation in an image whose gt4llm has the session reading layer ({{gtPackage:Gt4Llm-AgentSessions}}) but not the chat protocol the workbench shows its Chat with: my {{gtMethod:GtLFakeOlderGt4LlmActivation>>#sessionLayerProtocol}} names a method no gt4llm has, in place of those of {{gtMethod:GtLWorkbenchActivation>>#sessionLayerProtocol}}, so the activation's check fails as on a gt4llm older than the one the workbench requires. Used by {{gtMethod:GtLWorkbenchActivationExamples>>#olderGt4LlmChatRefusesTheActivation}}.
"
Class {
	#name : 'GtLFakeOlderGt4LlmActivation',
	#superclass : 'GtLWorkbenchActivation',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLFakeOlderGt4LlmActivation >> sessionLayerProtocol [
	^ {#GtLSessionChatElement -> #aSelectorOfANewerGt4Llm}
]
