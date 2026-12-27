"
I am the run mode of a work session without an agent: a worker image, or an image-only work session.

I am the null object that every agent call of the workbench asks; {{gtMethod:GtLWorkSession>>#launchMode}} answers me also for a spec that names no run mode. I add no launch steps, stopping or abandoning a run has nothing to do, and my capabilities have no agent, so the gates of the agent operations refuse with ""this work session has no agent"" ({{gtMethod:GtLOperationCondition class>>#needsAgent}}).
"
Class {
	#name : 'GtLNoAgentLaunchMode',
	#superclass : 'GtLAgentLaunchMode',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'form' }
GtLNoAgentLaunchMode class >> formLabel [
	<gtLWorkbenchFormChoice: 3>
	^ 'No agent'
]

{ #category : 'persistence' }
GtLNoAgentLaunchMode class >> jsonType [
	^ 'none'
]

{ #category : 'form' }
GtLNoAgentLaunchMode class >> useFormChoiceIn: aRequest [
	aRequest useNoAgent
]

{ #category : 'launching' }
GtLNoAgentLaunchMode >> abandon: aRun in: aWorkSession after: anOperation [
	^ nil
]

{ #category : 'launching' }
GtLNoAgentLaunchMode >> addStartActionsTo: aPlan launchStep: anIndex host: aHost [
]

{ #category : 'accessing' }
GtLNoAgentLaunchMode >> formChoice [
	^ #noAgent
]

{ #category : 'testing' }
GtLNoAgentLaunchMode >> hasAgent [
	^ false
]

{ #category : 'controlling' }
GtLNoAgentLaunchMode >> isRunning: aRun in: aWorkSession [
	^ false
]

{ #category : 'accessing' }
GtLNoAgentLaunchMode >> label [
	^ 'no agent'
]

{ #category : 'reading' }
GtLNoAgentLaunchMode >> readPendingRequestsIn: aWorkSession then: aBlock [
	aBlock value: #() value: aWorkSession noAgentReason
]

{ #category : 'launching' }
GtLNoAgentLaunchMode >> resumeLineFor: aConversation in: aWorkSession [
	^ nil
]

{ #category : 'launching' }
GtLNoAgentLaunchMode >> startStepLabel [
	^ 'No agent'
]

{ #category : 'controlling' }
GtLNoAgentLaunchMode >> stop: aRun in: aWorkSession [
	^ #notRunning
]
