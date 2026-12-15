"
I am the plan of one family of operation kinds for a work session: a registry kind's builder asks me to add the steps to its operation. My subclasses read the work session's spec and facts to decide the steps; the step bodies that change the work session's state stay on the work session.
"
Class {
	#name : 'GtLWorkSessionPlan',
	#superclass : 'Object',
	#instVars : [
		'workSession'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLWorkSessionPlan class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'gt-extensions' }
GtLWorkSessionPlan >> gtStepBuildersFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Steps';
		priority: 10;
		question: 'Which steps would each of my step builders add for this work session now, and which of them is a guard, a commit point or loses work?';
		items: [ self stepBuilderRows ];
		column: 'Builder' text: [ :each | each first ] width: 220;
		column: 'Step' text: [ :each | each second ];
		column: 'Marker' text: [ :each | each third ] width: 100
]

{ #category : 'accessing' }
GtLWorkSessionPlan >> imageController [
	^ workSession imageController
]

{ #category : 'accessing' }
GtLWorkSessionPlan >> label [
	^ self subclassResponsibility
]

{ #category : 'gt-extensions' }
GtLWorkSessionPlan >> markerOf: aStep [
	aStep losesWork ifTrue: [ ^ 'loses work' ].
	aStep isCommitPoint ifTrue: [ ^ 'commit point' ].
	aStep isGuard ifTrue: [ ^ 'guard' ].
	^ ''
]

{ #category : 'printing' }
GtLWorkSessionPlan >> printOn: aStream [
	aStream
		nextPutAll: self label;
		nextPutAll: ' of ';
		nextPutAll: (workSession name ifNil: [ 'a new work session' ])
]

{ #category : 'initialization' }
GtLWorkSessionPlan >> setWorkSession: aWorkSession [
	workSession := aWorkSession
]

{ #category : 'gt-extensions' }
GtLWorkSessionPlan >> stepBuilderRows [
	"Each builder adds its steps to an operation that is built and never submitted."

	^ (self class selectors asSortedCollection
		select: [ :each | each numArgs = 1 and: [ (each beginsWith: 'add') and: [ each endsWith: 'To:' ] ] ])
		asArray
		flatCollect: [ :aSelector | 
			| anOperation |
			anOperation := workSession
					newOperation: #preview
					building: [ :theOperation | self perform: aSelector with: theOperation ].
			[ anOperation buildSteps.
			anOperation steps asArray
				collect: [ :aStep | {aSelector. aStep label. self markerOf: aStep} ] ]
				on: Error
				do: [ :anError | {{aSelector. 'cannot be built now: ' , anError messageText asString. ''}} ] ]
]

{ #category : 'accessing' }
GtLWorkSessionPlan >> workSession [
	^ workSession
]
