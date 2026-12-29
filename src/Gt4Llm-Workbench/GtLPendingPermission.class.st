"
I am a permission request that the agent of a live ACP run, or one of its subagents, waits for: the tool call it asks for and the options it offers ({{gtClass:GtLPermissionOption}}).

The workbench lists me from the agent image through the control channel ({{gtMethod:GtLWorkSession>>#pendingRequestsThen:}}), so that a request can be answered also when nobody sees the ACP tab, as in a headless image. The Requests page ({{gtClass:GtLPendingAgentRequestsElement}}) shows me with a button per option, and {{gtMethod:GtLPendingPermission>>#answerWith:}} makes the answer ({{gtClass:GtLPermissionAnswer}}). I keep the run that asked (launchId): the answer goes to that run only, and fails once that run has ended.
"
Class {
	#name : 'GtLPendingPermission',
	#superclass : 'Object',
	#instVars : [
		'requestId',
		'title',
		'options',
		'agentName',
		'launchId'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLPendingPermission class >> fromDictionary: aDictionary launchId: aLaunchId [
	^ self new
		setRequestId: (aDictionary at: 'requestId')
		title: (aDictionary at: 'title' ifAbsent: [ '' ])
		options: ((aDictionary at: 'options' ifAbsent: [ #() ])
				collect: [ :each | GtLPermissionOption fromDictionary: each ]) asArray
		agentName: (aDictionary at: 'agent' ifAbsent: [ nil ])
		launchId: aLaunchId
]

{ #category : 'accessing' }
GtLPendingPermission >> agentName [
	"The subagent that asks, or nil for the run's own agent."

	^ agentName
]

{ #category : 'answering' }
GtLPendingPermission >> answerWith: anOptionId [
	^ GtLPermissionAnswer permission: self optionId: anOptionId
]

{ #category : 'accessing' }
GtLPendingPermission >> askedBy [
	^ agentName
		ifNil: [ 'the agent' ]
		ifNotNil: [ :aName | 'the subagent ' , aName ]
]

{ #category : 'views' }
GtLPendingPermission >> elementIn: aPendingAgentRequestsElement [
	^ aPendingAgentRequestsElement permissionElementFor: self
]

{ #category : 'views' }
GtLPendingPermission >> gtOptionsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Options';
		priority: 10;
		question: 'With which options can this permission request be answered?';
		items: [ options ];
		column: 'Option' text: [ :each | each name ];
		column: 'Kind'
			text: [ :each | each kind ]
			width: 120;
		column: 'Id'
			text: [ :each | each id printString ]
			width: 120
]

{ #category : 'accessing' }
GtLPendingPermission >> launchId [
	"The run whose agent asked: the answer goes to it."

	^ launchId
]

{ #category : 'accessing' }
GtLPendingPermission >> nameOfOption: anOptionId [
	^ (options detect: [ :each | each id = anOptionId ] ifNone: [ nil ])
		ifNil: [ anOptionId asString ]
		ifNotNil: [ :anOption | anOption name ]
]

{ #category : 'accessing' }
GtLPendingPermission >> options [
	"GtLPermissionOption, in the order the agent offers them."

	^ options
]

{ #category : 'printing' }
GtLPendingPermission >> printOn: aStream [
	aStream
		nextPutAll: 'Permission for ';
		nextPutAll: (title ifEmpty: [ 'a tool call' ]).
	agentName ifNotNil: [ aStream nextPutAll: ' (' , self askedBy , ')' ]
]

{ #category : 'accessing' }
GtLPendingPermission >> requestId [
	^ requestId
]

{ #category : 'initialization' }
GtLPendingPermission >> setRequestId: anId title: aString options: theOptions agentName: aNameOrNil launchId: aLaunchId [
	requestId := anId.
	title := aString.
	options := theOptions.
	agentName := aNameOrNil.
	launchId := aLaunchId
]

{ #category : 'accessing' }
GtLPendingPermission >> title [
	^ title
]
