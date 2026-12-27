"
I am a counted capacity of an image, such as how many images may run at once.

A plan that counts in me ({{gtMethod:GtLPlan>>#counts}}) takes a place when the runner admits it, inside the runner's mutex, and gives it back when its operation ends, however it ends. The places in use are the admitted operations plus the targets my running block answers (read from memory, never from the host), each target once, so starts admitted in parallel cannot pass my limit and a started image keeps its place until it stops. {{gtMethod:GtLCapacity class>>#named:limit:running:}} makes me and {{gtMethod:GtLOperationEnvironment>>#addCapacity:}} registers me.
"
Class {
	#name : 'GtLCapacity',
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
GtLCapacity class >> named: aName limit: aLimitBlock running: aRunningBlock [
	^ self new setName: aName limit: aLimitBlock running: aRunningBlock
]

{ #category : 'accessing' }
GtLCapacity >> admitted [
	^ admitted copy
]

{ #category : 'accessing' }
GtLCapacity >> limit [
	^ limit value
]

{ #category : 'accessing' }
GtLCapacity >> name [
	^ name
]

{ #category : 'printing' }
GtLCapacity >> printOn: aStream [
	aStream
		nextPutAll: name;
		space;
		print: self usedCount;
		nextPutAll: ' of ';
		print: self limit
]

{ #category : 'admitting' }
GtLCapacity >> refusalFor: aPlan [
	"Asked inside the runner's mutex."

	| aCount |
	aCount := self usedCount.
	^ aCount >= self limit
		ifTrue: [ aCount printString , ' images are running or starting; the limit is ' , self limit printString ]
		ifFalse: [ nil ]
]

{ #category : 'admitting' }
GtLCapacity >> release: anOperation [
	admitted remove: anOperation ifAbsent: [ nil ]
]

{ #category : 'admitting' }
GtLCapacity >> reserve: anOperation [
	admitted add: anOperation
]

{ #category : 'initialization' }
GtLCapacity >> setName: aName limit: aLimitBlock running: aRunningBlock [
	name := aName.
	limit := aLimitBlock.
	running := aRunningBlock.
	admitted := IdentitySet new
]

{ #category : 'accessing' }
GtLCapacity >> usedCount [
	| theStarting |
	theStarting := (admitted collect: [ :each | each target id ]) asSet.
	^ (running value reject: [ :each | theStarting includes: each ]) size + admitted size
]
