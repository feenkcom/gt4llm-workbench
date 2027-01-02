"
I am the sendPrompt tool: I give the agent of a work session a prompt, continuing its current conversation or, with newConversation, starting a new one.

Without newConversation the prompt means what {{gtMethod:GtLWorkSession>>#sendPrompt:}} and the Chat's Send mean: the current conversation continues, and a stopped work session is started first (Start and continue). With newConversation the prompt is a {{gtClass:GtLAgentLaunch}} submitted to the work session ({{gtMethod:GtLWorkSession>>#launch:}}), which needs a running image. With runMode the start runs in that run mode, which the work session keeps ({{gtMethod:GtLWorkSession>>#sendPrompt:runningIn:}}, {{gtMethod:GtLAgentLaunch>>#runningIn:}}). Either way the work session's gate decides, and a refusal is an error with the reason. An empty prompt is refused before that: it would only continue the conversation, and lastAnswer would still be the previous turn's. {{gtMethod:GtLSendPromptTool>>#description}} tells the calling agent every case.
"
Class {
	#name : 'GtLSendPromptTool',
	#superclass : 'GtLWorkbenchMcpTool',
	#category : 'Gt4Llm-Workbench-McpTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'McpTools'
}

{ #category : 'accessing' }
GtLSendPromptTool >> description [
	^ 'Sends a prompt to the agent of a work session. By default it means what the Chat''s Send means: it continues the current conversation (a new run, on the MCP server of that conversation), and a stopped work session is started first (Start and continue). When there is no conversation to continue it starts a new one if the image runs; a stopped work session is not started for it, and the prompt is refused as Continue the conversation refused (it needs Running). With newConversation true the image must be running: a stopped work session is refused; the new conversation runs on the MCP service named by mcpServiceName or the first one. With runMode (terminal or acp) the agent starts in that run mode, which the work session keeps for its next starts: the plan first changes it; refused with the reason while an agent run is alive or its liveness is unknown (stop it with stopAgent first), or when the agent cannot run there. Without runMode the agent starts where listWorkSessions runMode says. The prompt must not be empty. Continue is refused while the agent works: wait until it waits for you (waitUntilWorkSession agentState waitingForYou), or stop it with stopAgent. An agent in Terminal that still runs (also one waiting for you in its terminal) must be stopped first with stopAgent (wait for agentState ended); an agent through ACP that waits for you is continued directly. Answers the summary with the outcome and, for a start in a Terminal whose Claude folder has not been through Claude Code''s first-run onboarding, a note that the agent stops there, or an error with the reason when it is refused (an empty prompt, no agent, busy, the agent is working, an agent run is alive, the image is stopped, ...). Then wait with waitUntilWorkSession agentState waitingForYou and read lastAnswer.'
]

{ #category : 'magritte' }
GtLSendPromptTool >> mcpServiceNameDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'MCP service name';
		accessor: #mcpServiceName;
		comment: 'For a new conversation: the name of the image''s MCP service to use (as in the ports of the summary, e.g. mcp or mcp-2); by default the first.'
]

{ #category : 'accessing' }
GtLSendPromptTool >> name [
	^ 'sendPrompt'
]

{ #category : 'magritte' }
GtLSendPromptTool >> newConversationDescription [
	<magritteDescription>
	^ MABooleanDescription new
		label: 'New conversation';
		accessor: #newConversation;
		comment: 'true starts a new conversation; by default the current conversation continues.'
]

{ #category : 'private' }
GtLSendPromptTool >> privatePerformToolCall: aToolCall inContext: anExecutionContext [
	"An empty prompt is refused: it would only continue the conversation without a message, and lastAnswer would still answer the previous turn. Without newConversation the prompt means what GtLWorkSession>>#sendPrompt:runningIn: means; runMode names the run mode of this start, which the work session keeps, and a run mode refused now is named as the cause (runModeRefusal:of:)."

	^ self
		workSessionIn: aToolCall
		ifFound: [ :aWorkSession | 
			| aPrompt aRunMode |
			aPrompt := (aToolCall arguments at: 'prompt' ifAbsent: [ '' ]) ifNil: [ '' ].
			aPrompt trimBoth
				ifEmpty: [ ^ GtLWorkbenchMcpToolProblem
						workSession: aWorkSession
						reason: 'sendPrompt refused: the prompt is empty; give the message to the agent' ].
			aRunMode := aToolCall arguments at: 'runMode' ifAbsent: [ nil ].
			aRunMode
				ifNotNil: [ (GtLAgentRunMode toolChoices includesKey: aRunMode)
						ifFalse: [ ^ GtLWorkbenchMcpToolProblem
								workSession: aWorkSession
								reason: 'sendPrompt refused: runMode is '
										, (' or ' join: GtLAgentRunMode toolChoices keys) , ', not '
										, aRunMode printString ].
					(self runModeRefusal: aRunMode of: aWorkSession)
						ifNotNil: [ :aReason | 
							^ GtLWorkbenchMcpToolProblem
								workSession: aWorkSession
								reason: 'sendPrompt refused: ' , aReason ] ].
			self
				withTheOnboardingNoteOf: aWorkSession
				in: (self
						outcomeOf: ((aToolCall arguments at: 'newConversation' ifAbsent: [ false ]) = true
								ifTrue: [ aWorkSession
										launch: (((GtLAgentLaunch newConversationWith: aPrompt)
												onMcpServiceNamed: (aToolCall arguments at: 'mcpServiceName' ifAbsent: [ nil ]);
												yourself) runningIn: aRunMode) ]
								ifFalse: [ aWorkSession sendPrompt: aPrompt runningIn: aRunMode ])) ]
]

{ #category : 'magritte' }
GtLSendPromptTool >> promptDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Prompt';
		accessor: #prompt;
		comment: 'The message to the agent; not empty.';
		beRequired
]

{ #category : 'magritte' }
GtLSendPromptTool >> runModeDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Run mode';
		accessor: #runMode;
		comment: 'terminal or acp: start the agent there for this prompt and keep it as the work session''s run mode; by default the work session''s (listWorkSessions runMode). Refused while an agent run is alive or its liveness is unknown.';
		propertyAt: 'enum' put: GtLAgentRunMode toolChoices keys asArray;
		yourself
]

{ #category : 'private' }
GtLSendPromptTool >> runModeRefusal: aRunMode of: aWorkSession [
	"Why the agent cannot start in aRunMode now, with what to do, or nil: a work session without an agent says only that; while an agent run may be alive, the agent must stop first, as the prompt without runMode is refused too unless the live run takes it; another cause belongs to aRunMode, so the prompt without runMode still goes to the agent where it runs."

	| aChoice |
	aWorkSession hasAgent ifFalse: [ ^ aWorkSession noAgentReason ].
	aChoice := GtLAgentRunMode toolChoices at: aRunMode.
	^ (aWorkSession refusalToRunIn: aChoice)
		ifNotNil: [ :aReason | 
			aWorkSession status noAgentRunRefusal
				ifNil: [ 'the agent cannot run ' , (GtLAgentRunMode runsInPhraseOf: aChoice) , ': '
						, aReason , '; without runMode the prompt goes to the agent '
						, aWorkSession runMode runsInPhrase ]
				ifNotNil: [ :aLiveReason | 
					'the agent cannot start ' , (GtLAgentRunMode runsInPhraseOf: aChoice)
						, ' while a run may be alive (' , aLiveReason
						, '): stop it with stopAgent, wait with waitUntilWorkSession until its agentState is ended, then send again' ] ]
]

{ #category : 'private' }
GtLSendPromptTool >> withTheOnboardingNoteOf: aWorkSession in: anOutcome [
	"A start in a Terminal tells in its summary what the agent stops at there before the prompt (GtLAgentKind>>#onboardingNoteIn:), as the step of its plan does: the MCP client sees the agent working while it waits at Claude Code's first-run dialogs."

	(anOutcome isKindOf: GtLWorkSessionSummary) ifFalse: [ ^ anOutcome ].
	aWorkSession runMode drivesTheAgentThroughAcp ifTrue: [ ^ anOutcome ].
	(aWorkSession spec agentKind
		ifNotNil: [ :aKind | aKind onboardingNoteIn: aWorkSession ])
		ifNotNil: [ :aNote | anOutcome notes: {aNote} ].
	^ anOutcome
]

{ #category : 'magritte' }
GtLSendPromptTool >> workSessionIdDescription [
	<magritteDescription>
	^ self class workSessionIdDescription
]
