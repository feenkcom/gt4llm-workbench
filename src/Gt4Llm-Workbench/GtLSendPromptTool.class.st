"
I am the sendPrompt tool: I give the agent of a running work session a prompt, continuing its current conversation or, with newConversation, starting a new one.

The prompt is a {{gtClass:GtLAgentLaunch}} submitted to the work session ({{gtMethod:GtLWorkSession>>#launch:}}), whose gate decides: it is refused while the agent works, and an agent in a terminal that still runs must be stopped first (stopAgent), while an agent through ACP that waits for the user is continued directly. An empty prompt is refused before that: it would only continue the conversation, and lastAnswer would still be the answer of the previous turn.
"
Class {
	#name : 'GtLSendPromptTool',
	#superclass : 'GtLWorkbenchTool',
	#category : 'Gt4Llm-Workbench-WorkbenchTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'WorkbenchTools'
}

{ #category : 'accessing' }
GtLSendPromptTool >> description [
	^ 'Sends a prompt to the agent of a running work session: by default it continues the current conversation (a new run, on the MCP server of that conversation); with newConversation true it starts a new conversation, on the MCP service named by mcpServiceName or the first one. The prompt must not be empty. Continue is refused while the agent works: wait until it waits for you (waitUntilWorkSession agentState waitingForYou), or stop it with stopAgent. An agent in Terminal that still runs (also one waiting for you in its terminal) must be stopped first with stopAgent (wait for agentState ended); an agent through ACP that waits for you is continued directly. Answers the summary with the outcome, or an error with the reason when it is refused (an empty prompt, not running, busy, the agent is working, an agent run is alive, no conversation to continue, ...). Then wait with waitUntilWorkSession agentState waitingForYou and read lastAnswer.'
]

{ #category : 'executing' }
GtLSendPromptTool >> launchFrom: theArguments [
	| aPrompt |
	aPrompt := theArguments at: 'prompt'.
	(theArguments at: 'newConversation' ifAbsent: [ false ]) = true
		ifFalse: [ ^ GtLAgentLaunch continueConversationWith: aPrompt ].
	^ (GtLAgentLaunch newConversationWith: aPrompt)
		onMcpServiceNamed: (theArguments at: 'mcpServiceName' ifAbsent: [ nil ]);
		yourself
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
	"An empty prompt is refused: it would only continue the conversation without a message, and lastAnswer would still answer the previous turn."

	^ self
		workSessionIn: aToolCall
		ifFound: [ :aWorkSession | 
			((aToolCall arguments at: 'prompt' ifAbsent: [ '' ]) ifNil: [ '' ]) trimBoth
				ifEmpty: [ ^ GtLWorkbenchToolProblem
						workSession: aWorkSession
						reason: 'sendPrompt refused: the prompt is empty; give the message to the agent' ].
			self outcomeOf: (aWorkSession launch: (self launchFrom: aToolCall arguments)) ]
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
