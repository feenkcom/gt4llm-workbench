"
I am the launch mode of worker images and image-only work sessions: no agent, the null object every agent call of the workbench asks (GtLWorkSessionSpec>>#launchModeOrNoAgent, GtLWorkSession>>#launchMode). I add no launch steps, stopping or abandoning a run has nothing to do, and the gates of the agent operations refuse with ""this work session has no agent"" (GtLOperationCondition class>>#needsAgent).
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
GtLNoAgentLaunchMode >> addStartStepsTo: anOperation for: aWorkSession run: aRun [
	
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
