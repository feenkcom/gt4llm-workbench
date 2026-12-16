"
I am what the manager's MCP tools answer about one work session, read from cached facts only: ids, title, status, agent state, workspace, ports, and the agent's last answer (the completion signal: agentState waitingForYou with lastAnswer).
"
Class {
	#name : 'GtLWorkSessionSummary',
	#superclass : 'Object',
	#instVars : [
		'workSessionId',
		'agentSessionId',
		'title',
		'status',
		'agentState',
		'agentRunning',
		'workspace',
		'agentFolder',
		'ports',
		'mcpUrl',
		'lastAnswer',
		'lastOutcome',
		'state',
		'now',
		'agent',
		'runMode'
	],
	#category : 'Gt4Llm-Workbench-Manager',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Manager'
}

{ #category : 'instance creation' }
GtLWorkSessionSummary class >> of: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'accessing' }
GtLWorkSessionSummary >> agent [
	^ agent
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> agentDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Agent';
		accessor: #agent;
		comment: 'claude (Claude Code) or codex (Codex), as launchWorkSession''s agent takes it; none: an image only, which launchWorkSession starts with noAgent true.'
]

{ #category : 'accessing' }
GtLWorkSessionSummary >> agentFolder [
	^ agentFolder
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> agentFolderDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Agent folder';
		accessor: #agentFolder
]

{ #category : 'accessing' }
GtLWorkSessionSummary >> agentRunning [
	^ agentRunning
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> agentRunningDescription [
	<magritteDescription>
	^ MABooleanDescription new
		label: 'Agent running';
		accessor: #agentRunning;
		beRequired
]

{ #category : 'accessing' }
GtLWorkSessionSummary >> agentSessionId [
	^ agentSessionId
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> agentSessionIdDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Agent session id';
		accessor: #agentSessionId
]

{ #category : 'accessing' }
GtLWorkSessionSummary >> agentState [
	^ agentState
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> agentStateDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Agent state';
		accessor: #agentState;
		beRequired
]

{ #category : 'accessing' }
GtLWorkSessionSummary >> lastAnswer [
	^ lastAnswer
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> lastAnswerDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Last answer';
		accessor: #lastAnswer
]

{ #category : 'accessing' }
GtLWorkSessionSummary >> lastOutcome [
	^ lastOutcome
]

{ #category : 'accessing' }
GtLWorkSessionSummary >> lastOutcome: aString [
	lastOutcome := aString
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> lastOutcomeDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Last outcome';
		accessor: #lastOutcome
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> llmRawDataViewFor: aDataView [
	<gtLlmDataView>
	^ aDataView magritteObject: [ self ]
]

{ #category : 'accessing' }
GtLWorkSessionSummary >> mcpUrl [
	^ mcpUrl
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> mcpUrlDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'MCP url';
		accessor: #mcpUrl
]

{ #category : 'accessing' }
GtLWorkSessionSummary >> now [
	^ now
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> nowDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Now';
		accessor: #now;
		comment: 'What the agent does now: its current tool, or its last answer after a turn.'
]

{ #category : 'accessing' }
GtLWorkSessionSummary >> ports [
	^ ports
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> portsDescription [
	<magritteDescription>
	^ MAToManyScalarRelationDescription new
		label: 'Ports';
		accessor: #ports;
		classes: {String};
		beRequired
]

{ #category : 'printing' }
GtLWorkSessionSummary >> printOn: aStream [
	aStream
		nextPutAll: (title ifNil: [ workSessionId ]);
		nextPutAll: ' · ';
		nextPutAll: status
]

{ #category : 'accessing' }
GtLWorkSessionSummary >> runMode [
	^ runMode
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> runModeDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Run mode';
		accessor: #runMode;
		comment: 'terminal or acp, as launchWorkSession takes it, or detached for an agent the workbench did not launch; absent without an agent.'
]

{ #category : 'initialization' }
GtLWorkSessionSummary >> setWorkSession: aWorkSession [
	| aStatus |
	aStatus := aWorkSession status.
	workSessionId := aWorkSession id.
	agentSessionId := aWorkSession currentConversation
			ifNotNil: [ :aConversation | aConversation conversationId ].
	title := aWorkSession title.
	agent := aWorkSession spec agentKind
			ifNil: [ 'none' ]
			ifNotNil: [ :aKind | aKind class toolName ].
	runMode := aWorkSession launchMode hasAgent
			ifTrue: [ aWorkSession launchMode formChoice asString ].
	status := aStatus label.
	state := aStatus state key asString.
	agentState := aStatus agentState asString.
	now := aWorkSession nowText.
	agentRunning := aWorkSession facts notNil
			and: [ aWorkSession facts agentRunAlive = true ].
	workspace := aWorkSession directory
			ifNotNil: [ :aDirectory | aDirectory fullName ].
	agentFolder := aWorkSession agentFolder
			ifNotNil: [ :aFolder | aFolder directory fullName ].
	ports := (aWorkSession services
			collect: [ :each | each name , ':' , each port printString ]) asArray.
	mcpUrl := aWorkSession currentMcpService ifNotNil: [ :aService | aService url ].
	lastAnswer := aWorkSession lastAnswer
			ifNotNil: [ :anAnswer | anAnswer text ifEmpty: [ nil ] ].
	lastOutcome := aWorkSession lastOutcome
]

{ #category : 'accessing' }
GtLWorkSessionSummary >> state [
	^ state
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> stateDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'State';
		accessor: #state;
		comment: 'The state key, as waitUntilWorkSession takes it (running, stopped, incomplete, busy, ...).';
		beRequired
]

{ #category : 'accessing' }
GtLWorkSessionSummary >> status [
	^ status
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> statusDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Status';
		accessor: #status;
		beRequired
]

{ #category : 'accessing' }
GtLWorkSessionSummary >> title [
	^ title
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> titleDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Title';
		accessor: #title
]

{ #category : 'accessing' }
GtLWorkSessionSummary >> workSessionId [
	^ workSessionId
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> workSessionIdDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Work session id';
		accessor: #workSessionId;
		beRequired
]

{ #category : 'accessing' }
GtLWorkSessionSummary >> workspace [
	^ workspace
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> workspaceDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Workspace';
		accessor: #workspace
]
