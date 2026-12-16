"
I build the step of Stop agent: the live agent run stops through its launch mode. A later launch continues the conversation or starts a new one.
"
Class {
	#name : 'GtLAgentStopStepBuilder',
	#superclass : 'GtLOperationStepBuilder',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'building' }
GtLAgentStopStepBuilder >> addStopAgentIfAliveStepTo: anOperation [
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
GtLAgentStopStepBuilder >> addStopAgentStepTo: anOperation [
	(anOperation
		addStep: 'Stop agent'
		do: [ :aStep | 
			workSession isAgentRunAlive ifFalse: [ self error: 'no agent run is alive' ].
			self stopCurrentRunIn: aStep ])
		beCommitPoint: 'stops the live agent run through its run mode; a later launch continues or starts a conversation'
]

{ #category : 'accessing' }
GtLAgentStopStepBuilder >> label [
	^ 'Agent stop'
]

{ #category : 'building' }
GtLAgentStopStepBuilder >> stopCurrentRunIn: aStep [
	aStep
		message: (workSession spec launchMode stop: workSession currentRun in: workSession)
				asString
]
