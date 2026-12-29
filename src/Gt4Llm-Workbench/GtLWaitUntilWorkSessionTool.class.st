"
I am the waitUntilWorkSession tool: I wait until a work session reaches a given state, and answer its summary.

I wait at most a timeout, for a state of the work session, an agentState of its agent, or both. This is how the workbench agent learns that a launched agent finished: agentState waitingForYou, with its lastAnswer. The wait first lets the operation in flight end, so it never answers from the state before an operation just submitted ({{gtMethod:GtLWorkSession>>#waitUntilState:agentState:within:}}). It answers an error at once when the target can no longer be reached (the operation it follows failed or was refused, the image stopped, the agent ended), and when the time is out, with the state the session is in and its last outcome. The state keys are enums in my schema, so an unknown one is an error, not a wait.
"
Class {
	#name : 'GtLWaitUntilWorkSessionTool',
	#superclass : 'GtLWorkbenchMcpTool',
	#category : 'Gt4Llm-Workbench-McpTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'McpTools'
}

{ #category : 'accessing' }
GtLWaitUntilWorkSessionTool class >> agentStateKeys [
	^ GtLWorkSessionStatus agentStateKeys collect: [ :each | each asString ]
]

{ #category : 'accessing' }
GtLWaitUntilWorkSessionTool class >> stateKeys [
	^ (GtLWorkSessionState all collect: [ :each | each key asString ]) asArray
]

{ #category : 'magritte' }
GtLWaitUntilWorkSessionTool >> agentStateDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Agent state';
		accessor: #agentState;
		comment: 'The agent state to wait for, as the agentState of a summary (waitingForYou, ended, ...).'
]

{ #category : 'accessing' }
GtLWaitUntilWorkSessionTool >> description [
	^ 'Waits, in real time, until a work session is in the given state (one of '
		, (', ' join: self class stateKeys)
		, '; running also matches a running adopted image) and/or its agent in the given agentState (one of '
		, (', ' join: self class agentStateKeys)
		, '), at most timeoutSeconds (by default the image start timeout of the workbench settings). It first waits for the operation in flight, or else the last one submitted if it has not ended yet, to end and its effect to be probed, so it never answers from the state before the operation you just started; an operation that ended before the wait, refused or failed, does not decide it. Answers the summary when reached: an agent that finished its task is waitingForYou with its lastAnswer. Answers an error at once when the target can no longer be reached (the operation it follows failed or was refused, the work session is stopped, incomplete, failed at startup or deleted, or its agent ended, or it has no agent), with the reason; and an error when the time is out, with the state it is in and the last outcome.'
]

{ #category : 'accessing' }
GtLWaitUntilWorkSessionTool >> name [
	^ 'waitUntilWorkSession'
]

{ #category : 'accessing' }
GtLWaitUntilWorkSessionTool >> parametersJsonSchemaDictionary [
	"The state keys are enums in the schema the workbench agent reads."

	| aSchema theProperties |
	aSchema := super parametersJsonSchemaDictionary.
	theProperties := aSchema at: 'properties'.
	(theProperties at: 'state') at: 'enum' put: self class stateKeys.
	(theProperties at: 'agentState') at: 'enum' put: self class agentStateKeys.
	^ aSchema
]

{ #category : 'executing' }
GtLWaitUntilWorkSessionTool >> privatePerformToolCall: aToolCall inContext: anExecutionContext [
	| theArguments aStateKey anAgentState aTimeout |
	theArguments := aToolCall arguments.
	aStateKey := theArguments at: 'state' ifAbsent: [ nil ].
	anAgentState := theArguments at: 'agentState' ifAbsent: [ nil ].
	aTimeout := self timeoutFrom: theArguments.
	^ self
		workSessionIn: aToolCall
		ifFound: [ :aWorkSession | 
			(self problemWithState: aStateKey agentState: anAgentState)
				ifNil: [ self
						wait: aWorkSession
						untilState: aStateKey
						agentState: anAgentState
						timeout: aTimeout ]
				ifNotNil: [ :aReason | GtLWorkbenchMcpToolProblem workSession: aWorkSession reason: aReason ] ]
]

{ #category : 'private' }
GtLWaitUntilWorkSessionTool >> problemWithState: aStateKey agentState: anAgentState [
	"Why these arguments name nothing to wait for, or nil."

	(aStateKey isNil and: [ anAgentState isNil ])
		ifTrue: [ ^ 'give a state or an agentState to wait for' ].
	(aStateKey notNil and: [ (self class stateKeys includes: aStateKey) not ])
		ifTrue: [ ^ 'unknown state ' , aStateKey printString , ': one of '
				, (', ' join: self class stateKeys) ].
	(anAgentState notNil
		and: [ (self class agentStateKeys includes: anAgentState) not ])
		ifTrue: [ ^ 'unknown agentState ' , anAgentState printString , ': one of '
				, (', ' join: self class agentStateKeys) ].
	^ nil
]

{ #category : 'magritte' }
GtLWaitUntilWorkSessionTool >> stateDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'State';
		accessor: #state;
		comment: 'The state key to wait for, as the state of a summary (running, stopped, ...).'
]

{ #category : 'executing' }
GtLWaitUntilWorkSessionTool >> timeoutFrom: theArguments [
	"Real time, the timeout from the call or from the settings."

	^ (theArguments at: 'timeoutSeconds' ifAbsent: [ nil ])
		ifNil: [ self workbench settings imageStartTimeout ]
		ifNotNil: [ :aNumber | aNumber asNumber seconds ]
]

{ #category : 'magritte' }
GtLWaitUntilWorkSessionTool >> timeoutSecondsDescription [
	<magritteDescription>
	^ MANumberDescription new
		label: 'Timeout seconds';
		accessor: #timeoutSeconds;
		comment: 'At most this many seconds; by default the image start timeout of the workbench settings.'
]

{ #category : 'private' }
GtLWaitUntilWorkSessionTool >> wait: aWorkSession untilState: aStateKey agentState: anAgentState timeout: aTimeout [
	^ [ aWorkSession
		waitUntilState: aStateKey
		agentState: anAgentState
		within: aTimeout.
	GtLWorkSessionSummary of: aWorkSession ]
		on: GtLWaitFailed
		do: [ :aFailure | GtLWorkbenchMcpToolProblem workSession: aWorkSession reason: aFailure messageText ]
]

{ #category : 'magritte' }
GtLWaitUntilWorkSessionTool >> workSessionIdDescription [
	<magritteDescription>
	^ self class workSessionIdDescription
]
