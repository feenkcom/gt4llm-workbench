"
I am what is asked when the agent of a work session starts.

I hold a prompt, whether the current conversation goes on or a new one starts, optionally the MCP service of the image the agent gets, and optionally the run mode this start runs in ({{gtMethod:GtLAgentLaunch>>#runningIn:}}), which the work session then keeps; my plan then begins with the change of run mode. {{gtMethod:GtLAgentLaunch>>#labelIn:}} says where I start the agent.

Make me with {{gtMethod:GtLAgentLaunch class>>#newConversationWith:}} or {{gtMethod:GtLAgentLaunch class>>#continueConversationWith:}}, and #onMcpServiceNamed: for a chosen service. Without one, a continued conversation keeps the services of its last run that still exist, and a new conversation gets the service the spec ({{gtClass:GtLWorkSessionSpec}}) gives agents ({{gtMethod:GtLWorkSessionSpec>>#agentMcpServiceName}}); the work session's other MCP servers come too ({{gtMethod:GtLAgentLaunch>>#mcpServiceNamesIn:}}). A service the agent kind's MCP delivery cannot give the agent is refused before the run is recorded ({{gtMethod:GtLMcpDelivery>>#refusalOfImageServices:in:}}).
"
Class {
	#name : 'GtLAgentLaunch',
	#superclass : 'Object',
	#instVars : [
		'prompt',
		'mcpServiceName',
		'isContinuation',
		'runModeChoice'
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

{ #category : 'testing' }
GtLAgentLaunch >> changesTheRunModeOf: aWorkSession [
	"Whether I start the agent in another run mode than aWorkSession's, so my plan begins with the change."

	^ runModeChoice notNil
		and: [ runModeChoice ~= aWorkSession runMode formChoice ]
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
	| anId |
	anId := isContinuation
			ifTrue: [ #continueConversation ]
			ifFalse: [ 'newConversation-' , (mcpServiceName ifNil: [ 'default' ]) ].
	^ (runModeChoice ifNil: [ anId ] ifNotNil: [ :aChoice | anId , '-' , aChoice ])
		asSymbol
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
	"What I start, with the run mode I name: New conversation through ACP (MCP service mcp)."

	^ self
		labelWithRunsInPhrase: (runModeChoice ifNotNil: [ :aChoice | GtLAgentRunMode runsInPhraseOf: aChoice ])
]

{ #category : 'printing' }
GtLAgentLaunch >> labelIn: aWorkSession [
	"My label with where the agent runs, mine or aWorkSession's: Continue the conversation in Terminal."

	^ self
		labelWithRunsInPhrase: (runModeChoice
				ifNil: [ aWorkSession runMode runsInPhrase ]
				ifNotNil: [ :aChoice | GtLAgentRunMode runsInPhraseOf: aChoice ])
]

{ #category : 'printing' }
GtLAgentLaunch >> labelWithRunsInPhrase: aPhraseOrNil [
	"Where the agent runs comes right after what starts, the MCP service of a new conversation last."

	| aLabel |
	aLabel := isContinuation
			ifTrue: [ 'Continue the conversation' ]
			ifFalse: [ 'New conversation' ].
	aPhraseOrNil ifNotNil: [ aLabel := aLabel , ' ' , aPhraseOrNil ].
	^ (isContinuation not and: [ mcpServiceName notNil ])
		ifTrue: [ aLabel , ' (MCP service ' , mcpServiceName , ')' ]
		ifFalse: [ aLabel ]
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

{ #category : 'accessing' }
GtLAgentLaunch >> runModeChoice [
	"The run mode this start runs in, such as #acp, which stays the work session's; nil for the work session's own."

	^ runModeChoice
]

{ #category : 'validation' }
GtLAgentLaunch >> runModeRefusalIn: aWorkSession [
	"Why I cannot start the agent in my run mode now, or nil; nil when I start it in aWorkSession's."

	(self changesTheRunModeOf: aWorkSession) ifFalse: [ ^ nil ].
	^ aWorkSession refusalToRunIn: runModeChoice
]

{ #category : 'copying' }
GtLAgentLaunch >> runningIn: aChoiceOrNil [
	"A copy that starts the agent in the run mode aChoiceOrNil (nil: the work session's)."

	^ self copy
		setRunModeChoice: aChoiceOrNil;
		yourself
]

{ #category : 'private' }
GtLAgentLaunch >> setRunModeChoice: aChoiceOrNil [
	runModeChoice := aChoiceOrNil ifNotNil: [ :aChoice | aChoice asSymbol ]
]

{ #category : 'copying' }
GtLAgentLaunch >> withPrompt: aString [
	^ self copy
		prompt: aString;
		yourself
]
