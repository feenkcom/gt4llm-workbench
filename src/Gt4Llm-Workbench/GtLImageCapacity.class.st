"
I hold maxRunningImages for a workbench. An operation that starts an image reserves a place at admission, under my mutex, and releases it when it ends; running images and admitted operations both count, so parallel creates cannot pass the limit.
"
Class {
	#name : 'GtLImageCapacity',
	#superclass : 'Object',
	#instVars : [
		'workbench',
		'mutex',
		'admitted'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLImageCapacity class >> workbench: aWorkbench [
	^ self new setWorkbench: aWorkbench
]

{ #category : 'admitting' }
GtLImageCapacity >> admit: anOperation [
	"Answers nil and reserves a place, or the refusal reason."

	^ mutex
		critical: [ self fullReason
				ifNil: [ admitted add: anOperation.
					anOperation addEndAction: [ :anEndedOperation | self release: anEndedOperation ].
					nil ] ]
]

{ #category : 'accessing' }
GtLImageCapacity >> admitted [
	^ mutex critical: [ admitted copy ]
]

{ #category : 'accessing' }
GtLImageCapacity >> fullReason [
	"Nil while a place is free; read without reserving one, so a gate can show it."

	| aCount |
	aCount := self usedCount.
	^ aCount >= workbench settings maxRunningImages
		ifTrue: [ aCount printString , ' images are running or starting; the limit is '
				, workbench settings maxRunningImages printString ]
]

{ #category : 'printing' }
GtLImageCapacity >> printOn: aStream [
	aStream
		nextPutAll: 'Capacity ';
		print: self usedCount;
		nextPutAll: ' of ';
		print: workbench settings maxRunningImages
]

{ #category : 'admitting' }
GtLImageCapacity >> release: anOperation [
	mutex critical: [ admitted remove: anOperation ifAbsent: [ nil ] ]
]

{ #category : 'initialization' }
GtLImageCapacity >> setWorkbench: aWorkbench [
	workbench := aWorkbench.
	mutex := Mutex new.
	admitted := IdentitySet new
]

{ #category : 'counting' }
GtLImageCapacity >> usedCount [
	"Running images of work sessions without an admitted start, plus the admitted starts and creates."

	| theStarting |
	theStarting := admitted collect: [ :each | each workSession ].
	^ (workbench workSessions
		count: [ :each | (theStarting includes: each) not and: [ each hasImageProcess ] ])
		+ admitted size
]
