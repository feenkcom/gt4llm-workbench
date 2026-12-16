"
I am what a probe of an agent run found: alive, gone or unknown, whether an alive agent waits for a permission answer, and whether it is working on a prompt when its launch mode can tell (an ACP session in the session image says whether it is prompting; nil otherwise, and the hook events decide). Only gone ends a run; unknown (a channel that is not verified or does not answer) keeps it. An ACP session also reports the context it uses and, from a newer session image, how many of its prompts ended and the stop reason of the latest (GtLWorkbenchMonitor>>#isTurnEndIn:of:in:).
"
Class {
	#name : 'GtLAgentLiveness',
	#superclass : 'Object',
	#instVars : [
		'state',
		'needsPermission',
		'working',
		'contextUsage',
		'completedPrompts',
		'stopReason'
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
GtLAgentLiveness >> completedPrompts [
	"How many prompts of the run ended, when its launch mode counts them (an ACP session of a newer session image); nil otherwise."

	^ completedPrompts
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
GtLAgentLiveness >> isLatestStopReasonATurnEnd [
	"Whether the latest prompt that ended ended a turn of the agent: it has a stop reason (end_turn, max_tokens, refusal, max_turn_requests, ...) other than cancelled, which the user chose."

	^ stopReason notNil and: [ stopReason ~= 'cancelled' ]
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
GtLAgentLiveness >> setCompletedPrompts: anIntegerOrNil stopReason: aStringOrNil [
	completedPrompts := anIntegerOrNil.
	stopReason := aStringOrNil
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

{ #category : 'accessing' }
GtLAgentLiveness >> stopReason [
	"The ACP stop reason of the latest prompt that ended (end_turn, cancelled, ...), or nil."

	^ stopReason
]
