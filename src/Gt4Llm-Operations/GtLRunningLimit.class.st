"
I am a running limit: how many of something, such as images, may run at once in this image.

A plan that counts in me ({{gtMethod:GtLPlan>>#runningLimitName}}) takes a place when the runner admits it, inside the runner's mutex, and gives it back when its operation ends, however it ends. The places in use are the admitted operations plus the targets my running block answers (read from memory, never from the host), each target once, so starts admitted in parallel cannot pass my limit and a started image keeps its place until it stops. {{gtMethod:GtLRunningLimit class>>#named:limit:running:}} makes me and {{gtMethod:GtLOperationEnvironment>>#addRunningLimit:}} registers me.
"
Class {
	#name : 'GtLRunningLimit',
	#superclass : 'Object',
	#instVars : [
		'name',
		'limit',
		'running',
		'admitted'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'instance creation' }
GtLRunningLimit class >> named: aName limit: aLimitBlock running: aRunningBlock [
	^ self new setName: aName limit: aLimitBlock running: aRunningBlock
]

{ #category : 'accessing' }
GtLRunningLimit >> admitted [
	^ admitted copy
]

{ #category : 'views' }
GtLRunningLimit >> gtLimitFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Limit';
		priority: 5;
		question: 'How many operations of this limit may run at once, how many run or hold a place now, and which were admitted?';
		items: [ {'Name' -> name.
				'Limit' -> self limit.
				'Used' -> self usedCount.
				'Admitted' -> self admitted} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 140;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'accessing' }
GtLRunningLimit >> limit [
	^ limit value
]

{ #category : 'accessing' }
GtLRunningLimit >> name [
	^ name
]

{ #category : 'printing' }
GtLRunningLimit >> printOn: aStream [
	aStream
		nextPutAll: name;
		space;
		print: self usedCount;
		nextPutAll: ' of ';
		print: self limit
]

{ #category : 'admitting' }
GtLRunningLimit >> refusalFor: aPlan [
	"Asked inside the runner's mutex."

	| aCount |
	aCount := self usedCount.
	^ aCount >= self limit
		ifTrue: [ aCount printString , ' images are running or starting; the limit is ' , self limit printString ]
		ifFalse: [ nil ]
]

{ #category : 'admitting' }
GtLRunningLimit >> release: anOperation [
	admitted remove: anOperation ifAbsent: [ nil ]
]

{ #category : 'admitting' }
GtLRunningLimit >> reserve: anOperation [
	admitted add: anOperation
]

{ #category : 'initialization' }
GtLRunningLimit >> setName: aName limit: aLimitBlock running: aRunningBlock [
	name := aName.
	limit := aLimitBlock.
	running := aRunningBlock.
	admitted := IdentitySet new
]

{ #category : 'accessing' }
GtLRunningLimit >> usedCount [
	| theStarting |
	theStarting := (admitted collect: [ :each | each target id ]) asSet.
	^ (running value reject: [ :each | theStarting includes: each ]) size + admitted size
]
