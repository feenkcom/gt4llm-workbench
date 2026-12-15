"
I am what a probe of an agent run found: alive, gone or unknown, whether an alive agent waits for a permission answer, and whether it is working on a prompt when its launch mode can tell (an ACP session in the session image says whether it is prompting; nil otherwise, and the hook events decide). Only gone ends a run; unknown (a channel that is not verified or does not answer) keeps it. An ACP session also reports the context it uses.
"
Class {
	#name : 'GtLAgentLiveness',
	#superclass : 'Object',
	#instVars : [
		'state',
		'needsPermission',
		'working',
		'contextUsage'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentLiveness class >> alive [
	^ self new setState: #alive needsPermission: false
]

{ #category : 'instance creation' }
GtLAgentLiveness class >> aliveNeedingPermission: aBoolean working: aWorkingBooleanOrNil [
	^ self new
		setState: #alive needsPermission: aBoolean;
		setWorking: aWorkingBooleanOrNil;
		yourself

]

{ #category : 'instance creation' }
GtLAgentLiveness class >> gone [
	^ self new setState: #gone needsPermission: false
]

{ #category : 'instance creation' }
GtLAgentLiveness class >> unknown [
	^ self new setState: #unknown needsPermission: false
]

{ #category : 'accessing' }
GtLAgentLiveness >> contextUsage [
	"The context an ACP session reports; nil when the launch mode cannot tell."

	^ contextUsage
]

{ #category : 'testing' }
GtLAgentLiveness >> isAlive [
	^ state = #alive
]

{ #category : 'testing' }
GtLAgentLiveness >> isGone [
	^ state = #gone
]

{ #category : 'testing' }
GtLAgentLiveness >> isUnknown [
	^ state = #unknown
]

{ #category : 'testing' }
GtLAgentLiveness >> isWorking [
	"True while the agent works on a prompt, false while it waits for one, nil when the launch mode cannot tell."

	^ working

]

{ #category : 'testing' }
GtLAgentLiveness >> needsPermission [
	^ needsPermission
]

{ #category : 'printing' }
GtLAgentLiveness >> printOn: aStream [
	aStream nextPutAll: state.
	needsPermission ifTrue: [ aStream nextPutAll: ', needs permission' ].
	working == true ifTrue: [ aStream nextPutAll: ', working' ].
	working == false ifTrue: [ aStream nextPutAll: ', waiting for a prompt' ]

]

{ #category : 'initialization' }
GtLAgentLiveness >> setContextUsage: aContextUsageOrNil [
	contextUsage := aContextUsageOrNil
]

{ #category : 'initialization' }
GtLAgentLiveness >> setState: aSymbol needsPermission: aBoolean [
	state := aSymbol.
	needsPermission := aBoolean
]

{ #category : 'initialization' }
GtLAgentLiveness >> setWorking: aBooleanOrNil [
	working := aBooleanOrNil

]
