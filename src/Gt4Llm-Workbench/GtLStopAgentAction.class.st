"
I am the step that stops the live run of a work session's agent, through its run mode ({{gtMethod:GtLAgentLaunchMode>>#stop:in:}}).

- {{gtMethod:GtLStopAgentAction class>>#liveRun}} is the step of Stop agent, its commit point ({{gtMethod:GtLPlanStep>>#beCommitPoint}}, the step past which the operation goes forward, not back): my check is impossible when no run is alive.
- {{gtMethod:GtLStopAgentAction class>>#ifAlive}} is the first step of Shut down: a run that is not alive is nothing to stop, and my step says so instead of failing.

Whether a run is alive is asked when I run (and by Check now), not when the plan is made, so my plan does not go stale. A later launch continues the conversation or starts a new one.
"
Class {
	#name : 'GtLStopAgentAction',
	#superclass : 'GtLAgentAction',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLStopAgentAction class >> ifAlive [
	"Shut down's step: an agent that is not alive is nothing to stop, not a failure."

	^ self with: {'ifAlive' -> true} asDictionary
]

{ #category : 'declaring' }
GtLStopAgentAction class >> jsonType [
	^ 'agent.stop'
]

{ #category : 'instance creation' }
GtLStopAgentAction class >> liveRun [
	^ self with: {'ifAlive' -> false} asDictionary
]

{ #category : 'declaring' }
GtLStopAgentAction class >> parameters [
	^ {GtLParameter named: #ifAlive kind: #boolean}
]

{ #category : 'running' }
GtLStopAgentAction >> checkIn: aStep [
	"Whether a run is alive is asked again when the step runs (and by Check now): Stop agent cannot stop a run that is not alive; for Shut down that is nothing to stop, which the step notes."

	(self workSessionIn: aStep) isAgentRunAlive
		ifTrue: [ ^ GtLCheck needed: 'an agent run is alive' ].
	^ (self at: #ifAlive) = true
		ifTrue: [ GtLCheck needed: 'no agent run is alive: the step notes that there is nothing to stop' ]
		ifFalse: [ GtLCheck impossible: 'no agent run is alive' ]
]

{ #category : 'accessing' }
GtLStopAgentAction >> intent [
	^ (self at: #ifAlive) = true
		ifTrue: [ 'stops the live agent run, if there is one' ]
		ifFalse: [ 'stops the live agent run through its run mode; a later launch continues or starts a conversation' ]
]

{ #category : 'accessing' }
GtLStopAgentAction >> label [
	^ 'Stop agent'
]

{ #category : 'running' }
GtLStopAgentAction >> performIn: aStep [
	| aWorkSession |
	aWorkSession := self workSessionIn: aStep.
	aWorkSession isAgentRunAlive
		ifFalse: [ (self at: #ifAlive) = true
				ifFalse: [ ^ self error: 'no agent run is alive' ].
			^ aStep decided: 'no agent run is alive: nothing to stop' ].
	aStep
		message: (aWorkSession spec launchMode stop: aWorkSession currentRun in: aWorkSession)
				asString
]
