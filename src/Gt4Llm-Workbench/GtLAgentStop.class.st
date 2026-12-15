"
I build the step of Stop agent: the live agent run stops through its launch mode. A later launch resumes the conversation or starts a new one.
"
Class {
	#name : 'GtLAgentStop',
	#superclass : 'GtLWorkSessionPlan',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'building' }
GtLAgentStop >> addStopAgentIfAliveStepTo: anOperation [
	"Shut down's first step: an agent that is not alive is nothing to stop, not a failure."

	(anOperation
		addStep: 'Stop agent'
		do: [ :aStep | 
			workSession isAgentRunAlive
				ifTrue: [ self stopCurrentRunIn: aStep ]
				ifFalse: [ aStep decided: 'no agent run is alive: nothing to stop' ] ])
		intent: 'stops the live agent run, if there is one'
]

{ #category : 'building' }
GtLAgentStop >> addStopAgentStepTo: anOperation [
	(anOperation
		addStep: 'Stop agent'
		do: [ :aStep | 
			workSession isAgentRunAlive ifFalse: [ self error: 'no agent run is alive' ].
			self stopCurrentRunIn: aStep ])
		beCommitPoint: 'stops the live agent run through its launch mode; a later launch resumes or starts a conversation'
]

{ #category : 'accessing' }
GtLAgentStop >> label [
	^ 'Agent stop'
]

{ #category : 'building' }
GtLAgentStop >> stopCurrentRunIn: aStep [
	aStep
		message: (workSession spec launchMode stop: workSession currentRun in: workSession)
				asString
]
