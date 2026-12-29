"
I am what is asked when the agent of a work session starts.

I hold a prompt, whether the current conversation goes on or a new one starts, and optionally the MCP service of the image the agent gets.

Make me with {{gtMethod:GtLAgentLaunch class>>#newConversationWith:}} or {{gtMethod:GtLAgentLaunch class>>#continueConversationWith:}}, and #onMcpServiceNamed: for a chosen service. Without one, a continued conversation keeps the services of its last run that still exist, and a new conversation gets the service the spec ({{gtClass:GtLWorkSessionSpec}}) gives agents ({{gtMethod:GtLWorkSessionSpec>>#agentMcpServiceName}}); the work session's other MCP servers come too ({{gtMethod:GtLAgentLaunch>>#mcpServiceNamesIn:}}). A service the agent kind's MCP delivery cannot give the agent is refused before the run is recorded ({{gtMethod:GtLMcpDelivery>>#refusalOfImageServices:in:}}).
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
		ifTrue: [ (aWorkSession agent currentConversation lastMcpServiceNames
				select: [ :each | (aWorkSession mcpServiceNamed: each) notNil ])
				ifNotEmpty: [ :theNames | ^ theNames asArray ] ].
	^ aWorkSession spec agentMcpServiceName
		ifNil: [ #() ]
		ifNotNil: [ :aName | {aName} ]
]

{ #category : 'accessing' }
GtLAgentLaunch >> id [
	isContinuation ifTrue: [ ^ #continueConversation ].
	^ ('newConversation-' , (mcpServiceName ifNil: [ 'default' ])) asSymbol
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
	^ isContinuation ifTrue: [ #continueConversation ] ifFalse: [ #newConversation ]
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
