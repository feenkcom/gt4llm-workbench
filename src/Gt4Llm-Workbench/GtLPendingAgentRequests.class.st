"
I am what the agent of a work session's live run waits for: its permission requests and questions, a subagent's too, as last read, with the answers being filled in and the outcome of the last answer.

Answer the agent, in the work session's Actions menu, opens my Requests view ({{gtClass:GtLPendingAgentRequestsElement}}); a script uses the same messages. I read the requests through the work session's run mode ({{gtMethod:GtLWorkSession>>#pendingRequestsThen:}}), in the workbench's scheduler, never in the caller's process: a run through ACP asks its agent image, and a run mode that cannot answer the agent from the workbench gives the reason, which I keep ({{gtMethod:GtLPendingAgentRequests>>#refusal}}). An answer is an operation ({{gtMethod:GtLPendingAgentRequests>>#answer:}}): while it runs its request is being answered, then I keep its outcome and read the requests again. An answer being filled in is kept while its question is still pending. I announce each change of what I hold.
"
Class {
	#name : 'GtLPendingAgentRequests',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'requests',
		'refusal',
		'isReading',
		'answering',
		'outcome',
		'drafts',
		'announcer'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLPendingAgentRequests class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'announcing' }
GtLPendingAgentRequests >> announcer [
	^ announcer ifNil: [ announcer := Announcer new ]
]

{ #category : 'actions' }
GtLPendingAgentRequests >> answer: anAnswer [
	"Starts Answer the agent; the request's buttons are disabled until it ends, then I keep its outcome and reads the requests again."

	answering add: anAnswer requestId.
	outcome := 'answering: ' , anAnswer printString.
	self changed.
	^ workSession
		answerAgent: anAnswer
		thenDo: [ :anOperation | self answered: anAnswer by: anOperation ]
]

{ #category : 'actions' }
GtLPendingAgentRequests >> answer: aPendingPermission with: anOptionId [
	^ self answer: (aPendingPermission answerWith: anOptionId)
]

{ #category : 'actions' }
GtLPendingAgentRequests >> answered: anAnswer by: anOperation [
	answering remove: anAnswer requestId ifAbsent: [ nil ].
	outcome := anOperation isDone
			ifTrue: [ anOperation steps last message ]
			ifFalse: [ anOperation summary ].
	self refresh
]

{ #category : 'announcing' }
GtLPendingAgentRequests >> changed [
	self announcer
		announce: (GtLWorkSessionChanged new
				workSession: workSession;
				aspect: #pendingRequests;
				yourself)
]

{ #category : 'accessing' }
GtLPendingAgentRequests >> draftFor: aPendingQuestion [
	"The answer being filled in for a question, kept while the requests are read again."

	^ drafts
		at: aPendingQuestion requestId
		ifAbsentPut: [ aPendingQuestion newAnswer ]
]

{ #category : 'views' }
GtLPendingAgentRequests >> gtReadingFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Reading';
		priority: 10;
		question: 'What did the last reading give, is a reading or an answer running, and what did the last answer do?';
		items: [ {'Requests' -> requests.
				'Being read' -> isReading.
				'Being answered' -> answering asArray.
				'Refusal' -> refusal.
				'Last outcome' -> outcome.
				'Answers being filled in' -> drafts values asArray} ];
		column: 'Property'
			text: [ :each | each key ]
			width: 170;
		column: 'Value'
			text: [ :each | (each value ifNil: [ '' ]) gtDisplayString ifEmpty: [ '—' ] ];
		send: [ :each | each value ]
]

{ #category : 'views' }
GtLPendingAgentRequests >> gtRequestsFor: aView [
	<gtView>
	^ aView explicit
		title: 'Requests';
		priority: 1;
		question: 'Which permission requests and questions does the agent wait for, and how do I answer them?';
		stencil: [ self readIfNeverRead.
			GtLPendingAgentRequestsElement new pendingRequests: self ];
		actionButtonIcon: BrGlamorousVectorIcons refresh
			tooltip: 'Read the requests again'
			action: [ self refresh ]
]

{ #category : 'testing' }
GtLPendingAgentRequests >> isAnswering: aRequest [
	^ answering includes: aRequest requestId
]

{ #category : 'accessing' }
GtLPendingAgentRequests >> isReading [
	^ isReading
]

{ #category : 'accessing' }
GtLPendingAgentRequests >> outcome [
	"What the last answer did, or nil before the first."

	^ outcome
]

{ #category : 'printing' }
GtLPendingAgentRequests >> printOn: aStream [
	aStream
		nextPutAll: 'Requests of the agent of ';
		nextPutAll: workSession name asString
]

{ #category : 'actions' }
GtLPendingAgentRequests >> readIfNeverRead [
	(requests isNil and: [ isReading not ]) ifTrue: [ self refresh ]
]

{ #category : 'actions' }
GtLPendingAgentRequests >> refresh [
	"Reads the requests again through the workbench's scheduler, never in the caller's process."

	isReading := true.
	self changed.
	workSession
		pendingRequestsThen: [ :theRequests :aRefusal | 
			requests := theRequests.
			refusal := aRefusal.
			isReading := false.
			drafts := drafts
					select: [ :aDraft | theRequests anySatisfy: [ :each | each requestId = aDraft requestId ] ].
			self changed ]
]

{ #category : 'accessing' }
GtLPendingAgentRequests >> refusal [
	"Why the image could not list the requests (the agent image did not answer, or answered a failure), or nil."

	^ refusal
]

{ #category : 'accessing' }
GtLPendingAgentRequests >> requests [
	"The pending GtLPendingPermission and GtLPendingQuestion as last read; nil before the first reading."

	^ requests
]

{ #category : 'initialization' }
GtLPendingAgentRequests >> setWorkSession: aWorkSession [
	workSession := aWorkSession.
	isReading := false.
	answering := Set new.
	drafts := Dictionary new
]

{ #category : 'actions' }
GtLPendingAgentRequests >> skip: aPendingQuestion [
	^ self
		answer: (aPendingQuestion newAnswer
				beSkipped;
				yourself)
]

{ #category : 'actions' }
GtLPendingAgentRequests >> submit: aPendingQuestion [
	^ self answer: (self draftFor: aPendingQuestion)
]

{ #category : 'accessing' }
GtLPendingAgentRequests >> workSession [
	^ workSession
]
