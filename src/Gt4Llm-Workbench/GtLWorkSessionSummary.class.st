"
I am what the workbench MCP tools say about one work session, as it is when I am made.

I am read from the facts the workbench already has (what the monitor last observed), never by calling the agent image: the ids, title, agent, run mode and memory, the agent folder with the name of a shared one and the other work sessions that use it, status, state and agentState, the folders, ports and MCP URL, what the agent does now, its last answer, and the last outcome: the work session's latest operation's, or the one a tool's own call ran ({{gtMethod:GtLWorkbenchMcpTool>>#outcomeOf:}}), and the notes a launch or a start tells without refusing it ({{gtMethod:GtLLaunchWorkSessionTool>>#privatePerformToolCall:inContext:}}, {{gtMethod:GtLSendPromptTool>>#withTheOnboardingNoteOf:in:}}). agentState waitingForYou with a lastAnswer is the signal that a launched agent finished its task. lastAnswer is the answer of the latest turn the agent ended, so after a stopped or interrupted turn it belongs to an earlier prompt.

I have no view of my own: {{gtClass:GtLWorkSessionSummaries}} shows summaries in a table, and the agent reads me as JSON, through my Magritte descriptions.
"
Class {
	#name : 'GtLWorkSessionSummary',
	#superclass : 'Object',
	#instVars : [
		'workSessionId',
		'conversationId',
		'title',
		'status',
		'agentState',
		'agentRunning',
		'workspace',
		'agentFolder',
		'sharedAgentFolder',
		'agentFolderSharedWith',
		'ports',
		'mcpUrl',
		'lastAnswer',
		'lastOutcome',
		'state',
		'now',
		'agent',
		'runMode',
		'memory',
		'notes'
	],
	#category : 'Gt4Llm-Workbench-McpTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'McpTools'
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
GtLWorkSessionSummary >> agentFolderSharedWith [
	^ agentFolderSharedWith
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> agentFolderSharedWithDescription [
	<magritteDescription>
	^ MAToManyScalarRelationDescription new
		label: 'Agent folder shared with';
		accessor: #agentFolderSharedWith;
		comment: 'The names of the other work sessions whose agent starts in the same agent folder; empty when no other one does.';
		classes: {String};
		yourself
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
GtLWorkSessionSummary >> conversationId [
	^ conversationId
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> conversationIdDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Conversation id';
		accessor: #conversationId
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
GtLWorkSessionSummary >> memory [
	^ memory
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> memoryDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Memory';
		accessor: #memory;
		comment: 'Where the agent''s next run keeps its memory, as launchWorkSession takes it: for Claude Code agentFolder (Claude''s default), off, the name of a memory folder of the workbench root or an absolute path; for Codex codexHome, on or off; absent without an agent.'
]

{ #category : 'accessing' }
GtLWorkSessionSummary >> notes [
	^ notes ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLWorkSessionSummary >> notes: aCollectionOfStrings [
	notes := aCollectionOfStrings asArray
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> notesDescription [
	<magritteDescription>
	^ MAToManyScalarRelationDescription new
		label: 'Notes';
		accessor: #notes;
		comment: 'What the start tells without refusing it, as the New session form says it: why the Default shared agent folder was not taken, or that Claude Code in a Terminal stops at its first-run onboarding; empty when there is nothing to tell.';
		classes: {String};
		yourself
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
		comment: 'Where the next start runs the agent, the run mode the work session was last started in or set to: terminal or acp, as launchWorkSession and sendPrompt take it, or detached for an agent the workbench did not launch; absent without an agent.'
]

{ #category : 'initialization' }
GtLWorkSessionSummary >> setWorkSession: aWorkSession [
	| aStatus |
	aStatus := aWorkSession status.
	workSessionId := aWorkSession id.
	conversationId := aWorkSession agent currentConversation
			ifNotNil: [ :aConversation | aConversation conversationId ].
	title := aWorkSession title.
	agent := aWorkSession spec agentKind
			ifNil: [ 'none' ]
			ifNotNil: [ :aKind | aKind class toolName ].
	runMode := aWorkSession runMode hasAgent
			ifTrue: [ aWorkSession runMode formChoice asString ].
	memory := aWorkSession spec agentKind
			ifNotNil: [ :aKind | aKind memoryChoiceTextIn: aWorkSession workbench layout ].
	status := aStatus label.
	state := aStatus state key asString.
	agentState := aStatus agentState asString.
	now := aWorkSession nowText.
	agentRunning := aWorkSession latestProbe notNil
			and: [ aWorkSession latestProbe agentRunAlive = true ].
	workspace := aWorkSession directory
			ifNotNil: [ :aDirectory | aDirectory fullName ].
	agentFolder := aWorkSession agentFolder
			ifNotNil: [ :aFolder | aFolder directory fullName ].
	sharedAgentFolder := (aWorkSession spec agentKind notNil
			and: [ aWorkSession agentFolderPolicy isShared ])
			ifTrue: [ aWorkSession agentFolderPolicy name ].
	agentFolderSharedWith := ((aWorkSession otherWorkSessionsUsingAgentFolder
			collect: [ :each | each name ]) asSortedCollection: [ :a :b | a <= b ])
			asArray.
	ports := (aWorkSession services
			collect: [ :each | each name , ':' , each port printString ]) asArray.
	mcpUrl := aWorkSession currentMcpService ifNotNil: [ :aService | aService url ].
	lastAnswer := aWorkSession lastAnswer
			ifNotNil: [ :anAnswer | anAnswer text ifEmpty: [ nil ] ].
	lastOutcome := aWorkSession lastOutcome
]

{ #category : 'accessing' }
GtLWorkSessionSummary >> sharedAgentFolder [
	^ sharedAgentFolder
]

{ #category : 'magritte' }
GtLWorkSessionSummary >> sharedAgentFolderDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Shared agent folder';
		accessor: #sharedAgentFolder;
		comment: 'The name of the shared agent folder (<root>/agents-shared/<name>) the agent starts in, as launchWorkSession sharedAgentFolder takes it; absent for a folder of its own or an existing folder.'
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
