"
I am a question that the agent of a live ACP run, or one of its subagents, waits for.

It is a form to fill (as Claude Code's AskUserQuestion asks), with its message and its fields ({{gtClass:GtLQuestionField}}).

The workbench lists me with the permission requests ({{gtClass:GtLPendingPermission}}) and answers me as the ACP tab would: {{gtMethod:GtLPendingQuestion>>#newAnswer}} gives a {{gtClass:GtLQuestionAnswer}} to fill field by field, then to submit or skip. A form whose fields the ACP tab cannot show either can only be skipped (isSupported). The answer goes to the run that asked (launchId).
"
Class {
	#name : 'GtLPendingQuestion',
	#superclass : 'Object',
	#instVars : [
		'requestId',
		'message',
		'fields',
		'isSupported',
		'agentName',
		'launchId'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLPendingQuestion class >> fromDictionary: aDictionary launchId: aLaunchId [
	^ self new
		setRequestId: (aDictionary at: 'requestId')
		message: (aDictionary at: 'message' ifAbsent: [ '' ])
		fields: ((aDictionary at: 'fields' ifAbsent: [ #() ])
				collect: [ :each | GtLQuestionField fromDictionary: each ]) asArray
		isSupported: (aDictionary at: 'supported' ifAbsent: [ true ])
		agentName: (aDictionary at: 'agent' ifAbsent: [ nil ])
		launchId: aLaunchId
]

{ #category : 'accessing' }
GtLPendingQuestion >> agentName [
	"The subagent that asks, or nil for the run's own agent."

	^ agentName
]

{ #category : 'accessing' }
GtLPendingQuestion >> askedBy [
	^ agentName
		ifNil: [ 'the agent' ]
		ifNotNil: [ :aName | 'the subagent ' , aName ]
]

{ #category : 'views' }
GtLPendingQuestion >> elementIn: aPendingAgentRequestsElement [
	^ aPendingAgentRequestsElement questionElementFor: self
]

{ #category : 'accessing' }
GtLPendingQuestion >> fields [
	"GtLQuestionField, in the form's order; none for a form the agent image cannot show."

	^ fields
]

{ #category : 'views' }
GtLPendingQuestion >> gtFieldsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Fields';
		priority: 10;
		question: 'What does the agent ask, and which answers does each field take?';
		items: [ fields ];
		column: 'Field' text: [ :each | each title ];
		column: 'Answer'
			text: [ :each | 
				each hasOptions
					ifTrue: [ (each isMultiple ifTrue: [ 'any of: ' ] ifFalse: [ 'one of: ' ])
							, (', ' join: (each options collect: [ :anOption | anOption value ])) ]
					ifFalse: [ each type ] ]
]

{ #category : 'testing' }
GtLPendingQuestion >> isSupported [
	"A form whose fields the ACP tab cannot show either: it can only be skipped."

	^ isSupported
]

{ #category : 'accessing' }
GtLPendingQuestion >> launchId [
	"The run whose agent asked: the answer goes to it."

	^ launchId
]

{ #category : 'accessing' }
GtLPendingQuestion >> message [
	^ message
]

{ #category : 'answering' }
GtLPendingQuestion >> newAnswer [
	"An answer to fill field by field, then to submit or skip."

	^ GtLQuestionAnswer question: self
]

{ #category : 'printing' }
GtLPendingQuestion >> printOn: aStream [
	aStream
		nextPutAll: 'Question: ';
		nextPutAll: message.
	agentName ifNotNil: [ aStream nextPutAll: ' (' , self askedBy , ')' ]
]

{ #category : 'accessing' }
GtLPendingQuestion >> requestId [
	^ requestId
]

{ #category : 'initialization' }
GtLPendingQuestion >> setRequestId: anId message: aString fields: theFields isSupported: aBoolean agentName: aNameOrNil launchId: aLaunchId [
	requestId := anId.
	message := aString.
	fields := theFields.
	isSupported := aBoolean.
	agentName := aNameOrNil.
	launchId := aLaunchId
]
