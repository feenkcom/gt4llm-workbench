"
I am what the user asks for when an agent starts in a work session: a prompt, whether the current conversation is continued, and the MCP service the agent gets.
Without a service name, a continued conversation keeps the service of its last run and a new conversation reuses the first MCP service of the image. A service the MCP delivery cannot give the agent is refused with the reason before the run is recorded (GtLMcpDelivery>>refusalOfImageServices:in:).
"
Class {
	#name : 'GtLAgentLaunch',
	#superclass : 'Object',
	#instVars : [
		'prompt',
		'mcpServiceName',
		'isContinuation'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentLaunch class >> continueConversationWith: aPrompt [
	^ self new
		prompt: aPrompt;
		isContinuation: true;
		yourself
]

{ #category : 'instance creation' }
GtLAgentLaunch class >> newConversationWith: aPrompt [
	^ self new
		prompt: aPrompt;
		isContinuation: false;
		yourself
]

{ #category : 'converting' }
GtLAgentLaunch >> asNewConversation [
	^ self copy
		isContinuation: false;
		yourself

]

{ #category : 'resolving' }
GtLAgentLaunch >> chosenImageServiceNamesIn: aWorkSession [
	mcpServiceName
		ifNotNil: [ (aWorkSession mcpServiceNamed: mcpServiceName)
				ifNil: [ self error: 'no MCP service named ' , mcpServiceName ].
			^ {mcpServiceName} ].
	isContinuation
		ifTrue: [ (aWorkSession currentConversation lastMcpServiceNames
				select: [ :each | (aWorkSession mcpServiceNamed: each) notNil ])
				ifNotEmpty: [ :theNames | ^ theNames asArray ] ].
	^ aWorkSession spec agentMcpServiceName
		ifNil: [ #() ]
		ifNotNil: [ :aName | {aName} ]
]

{ #category : 'accessing' }
GtLAgentLaunch >> id [
	isContinuation ifTrue: [ ^ #resumeAgent ].
	^ ('launchAgent-' , (mcpServiceName ifNil: [ 'default' ])) asSymbol
]

{ #category : 'resolving' }
GtLAgentLaunch >> imageServiceNamesIn: aWorkSession [
	"The chosen service, a continued conversation's, else the one the agents get; refused when the MCP delivery cannot give it to the agent."

	| theNames |
	theNames := self chosenImageServiceNamesIn: aWorkSession.
	(aWorkSession spec agentKind mcpDelivery
		refusalOfImageServices: theNames
		in: aWorkSession) ifNotNil: [ :aReason | self error: aReason ].
	^ theNames
]

{ #category : 'accessing' }
GtLAgentLaunch >> isContinuation [
	^ isContinuation
]

{ #category : 'accessing' }
GtLAgentLaunch >> isContinuation: aBoolean [
	isContinuation := aBoolean
]

{ #category : 'printing' }
GtLAgentLaunch >> label [
	isContinuation ifTrue: [ ^ 'Continue the conversation' ].
	^ mcpServiceName
		ifNil: [ 'New conversation' ]
		ifNotNil: [ 'New conversation (MCP service ' , mcpServiceName , ')' ]
]

{ #category : 'accessing' }
GtLAgentLaunch >> mcpServiceName [
	^ mcpServiceName
]

{ #category : 'resolving' }
GtLAgentLaunch >> mcpServiceNamesIn: aWorkSession [
	"One MCP service of the image, as before (the chosen one, a continued conversation's, else the first the agents get), then every other server of the work session."

	^ (self imageServiceNamesIn: aWorkSession)
		, (aWorkSession otherMcpServers collect: [ :each | each key ]) asArray
]

{ #category : 'accessing' }
GtLAgentLaunch >> onMcpServiceNamed: aName [
	mcpServiceName := aName
]

{ #category : 'accessing' }
GtLAgentLaunch >> operationKind [
	^ isContinuation ifTrue: [ #resumeAgent ] ifFalse: [ #launchAgent ]
]

{ #category : 'printing' }
GtLAgentLaunch >> printOn: aStream [
	aStream nextPutAll: self label
]

{ #category : 'accessing' }
GtLAgentLaunch >> prompt [
	^ prompt
]

{ #category : 'accessing' }
GtLAgentLaunch >> prompt: aString [
	prompt := aString
]

{ #category : 'copying' }
GtLAgentLaunch >> withPrompt: aString [
	^ self copy
		prompt: aString;
		yourself
]
