"
I am the run mode of a work session without an agent: a worker image, or an image-only work session.

I am the null object that every agent call of the workbench asks; {{gtMethod:GtLWorkSession>>#runMode}} answers me also for a spec that names no run mode. I add no launch steps, stopping or abandoning a run has nothing to do, and my capabilities have no agent, so the gates of the agent operations refuse with ""this work session has no agent"" ({{gtMethod:GtLOperationCondition class>>#needsAgent}}).
"
Class {
	#name : 'GtLNoAgentRunMode',
	#superclass : 'GtLAgentRunMode',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'form' }
GtLNoAgentRunMode class >> formLabel [
	<gtLWorkbenchFormChoice: 3>
	^ 'No agent'
]

{ #category : 'persistence' }
GtLNoAgentRunMode class >> jsonType [
	^ 'none'
]

{ #category : 'form' }
GtLNoAgentRunMode class >> useFormChoiceIn: aRequest [
	aRequest useNoAgent
]

{ #category : 'launching' }
GtLNoAgentRunMode >> abandon: aRun in: aWorkSession after: anOperation [
	^ nil
]

{ #category : 'launching' }
GtLNoAgentRunMode >> addStartActionsTo: aPlan launchStep: anIndex host: aHost [
]

{ #category : 'accessing' }
GtLNoAgentRunMode >> formChoice [
	^ #noAgent
]

{ #category : 'testing' }
GtLNoAgentRunMode >> hasAgent [
	^ false
]

{ #category : 'controlling' }
GtLNoAgentRunMode >> isRunning: aRun in: aWorkSession [
	^ false
]

{ #category : 'accessing' }
GtLNoAgentRunMode >> label [
	^ 'no agent'
]

{ #category : 'reading' }
GtLNoAgentRunMode >> readPendingRequestsIn: aWorkSession then: aBlock [
	aBlock value: #() value: aWorkSession noAgentReason
]

{ #category : 'launching' }
GtLNoAgentRunMode >> resumeLineFor: aConversation in: aWorkSession [
	^ nil
]

{ #category : 'accessing' }
GtLNoAgentRunMode >> runsInPhrase [
	^ 'without an agent'
]

{ #category : 'launching' }
GtLNoAgentRunMode >> startStepLabel [
	^ 'No agent'
]

{ #category : 'controlling' }
GtLNoAgentRunMode >> stop: aRun in: aWorkSession [
	^ #notRunning
]
