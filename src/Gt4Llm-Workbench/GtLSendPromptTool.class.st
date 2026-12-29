"
I am the sendPrompt tool: I give the agent of a work session a prompt, continuing its current conversation or, with newConversation, starting a new one.

Without newConversation the prompt means what {{gtMethod:GtLWorkSession>>#sendPrompt:}} and the Chat's Send mean: the current conversation continues, and a stopped work session is started first (Start and continue). With newConversation the prompt is a {{gtClass:GtLAgentLaunch}} submitted to the work session ({{gtMethod:GtLWorkSession>>#launch:}}), which needs a running image. Either way the work session's gate decides, and a refusal is an error with the reason. An empty prompt is refused before that: it would only continue the conversation, and lastAnswer would still be the previous turn's. {{gtMethod:GtLSendPromptTool>>#description}} tells the calling agent every case.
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
	^ 'Sends a prompt to the agent of a work session. By default it means what the Chat''s Send means: it continues the current conversation (a new run, on the MCP server of that conversation), and a stopped work session is started first (Start and continue). When there is no conversation to continue it starts a new one if the image runs; a stopped work session is not started for it, and the prompt is refused as Continue the conversation refused (it needs Running). With newConversation true the image must be running: a stopped work session is refused; the new conversation runs on the MCP service named by mcpServiceName or the first one. The prompt must not be empty. Continue is refused while the agent works: wait until it waits for you (waitUntilWorkSession agentState waitingForYou), or stop it with stopAgent. An agent in Terminal that still runs (also one waiting for you in its terminal) must be stopped first with stopAgent (wait for agentState ended); an agent through ACP that waits for you is continued directly. Answers the summary with the outcome, or an error with the reason when it is refused (an empty prompt, no agent, busy, the agent is working, an agent run is alive, the image is stopped, ...). Then wait with waitUntilWorkSession agentState waitingForYou and read lastAnswer.'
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

{ #category : 'executing' }
GtLSendPromptTool >> privatePerformToolCall: aToolCall inContext: anExecutionContext [
	"An empty prompt is refused: it would only continue the conversation without a message, and lastAnswer would still answer the previous turn. Without newConversation the prompt means what GtLWorkSession>>#sendPrompt: means."

	^ self
		workSessionIn: aToolCall
		ifFound: [ :aWorkSession | 
			| aPrompt |
			aPrompt := (aToolCall arguments at: 'prompt' ifAbsent: [ '' ]) ifNil: [ '' ].
			aPrompt trimBoth
				ifEmpty: [ ^ GtLWorkbenchMcpToolProblem
						workSession: aWorkSession
						reason: 'sendPrompt refused: the prompt is empty; give the message to the agent' ].
			self
				outcomeOf: ((aToolCall arguments at: 'newConversation' ifAbsent: [ false ]) = true
						ifTrue: [ aWorkSession
								launch: ((GtLAgentLaunch newConversationWith: aPrompt)
										onMcpServiceNamed: (aToolCall arguments at: 'mcpServiceName' ifAbsent: [ nil ]);
										yourself) ]
						ifFalse: [ aWorkSession sendPrompt: aPrompt ]) ]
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
GtLSendPromptTool >> workSessionIdDescription [
	<magritteDescription>
	^ self class workSessionIdDescription
]
