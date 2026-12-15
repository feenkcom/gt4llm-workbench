"
I am the checkpoints of a workbench, persisted in checkpoints.json with the manager as my only writer. A checkpoint lives in the file, not in the manager image, so it is still there after the manager quits without saving. Sync and the changes sent at start take the manager's Epicea changes after a checkpoint I name.
"
Class {
	#name : 'GtLCheckpoints',
	#superclass : 'Object',
	#instVars : [
		'file',
		'checkpoints',
		'epicea',
		'unreadable',
		'readProblem',
		'jsonFile'
	],
	#category : 'Gt4Llm-Workbench-Transfer',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Transfer'
}

{ #category : 'persisting' }
GtLCheckpoints class >> jsonFormat [
	<gtLJsonFormat: #durable>
	^ GtLFileFormat
		named: 'checkpoints.json'
		version: 1
		migrations: #()
]

{ #category : 'instance creation' }
GtLCheckpoints class >> on: aFileReference [
	^ self new setFile: aFileReference
]

{ #category : 'adding' }
GtLCheckpoints >> add: aCheckpoint [
	(checkpoints anySatisfy: [ :each | each name = aCheckpoint name ])
		ifTrue: [ self error: 'there is already a checkpoint named ' , aCheckpoint name ].
	checkpoints add: aCheckpoint.
	self save.
	^ aCheckpoint
]

{ #category : 'accessing' }
GtLCheckpoints >> all [
	^ checkpoints copy
]

{ #category : 'accessing' }
GtLCheckpoints >> available [
	"The checkpoints in the manager's current Epicea chain: only these can be sent or synced."

	^ checkpoints select: [ :each | self isAvailable: each ]
]

{ #category : 'accessing' }
GtLCheckpoints >> epicea: anEpiceaLogAccess [
	epicea := anEpiceaLogAccess
]

{ #category : 'accessing' }
GtLCheckpoints >> file [
	^ file
]

{ #category : 'gt-extensions' }
GtLCheckpoints >> gtCheckpointsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Checkpoints';
		priority: 10;
		question: 'Which points of the manager''s Epicea log did I save, and which of them can still be sent or synced from this manager session?';
		items: [ checkpoints reversed , unreadable asArray ];
		column: 'Name'
			text: [ :each | 
				each isDictionary
					ifTrue: [ (each at: 'name' ifAbsent: [ '?' ]) asString ]
					ifFalse: [ each name ] ]
			width: 200;
		column: 'Time'
			text: [ :each | each isDictionary ifTrue: [ '' ] ifFalse: [ each time printToSeconds ] ]
			width: 160;
		column: 'Available'
			text: [ :each | 
				each isDictionary
					ifTrue: [ 'unreadable entry' asRopedText foreground: Color red ]
					ifFalse: [ (self isAvailable: each)
							ifTrue: [ 'yes' ]
							ifFalse: [ 'no: of an earlier manager session' asRopedText
									foreground: Color gray ] ] ]
			width: 260;
		column: 'Epicea entry'
			text: [ :each | 
				each isDictionary
					ifTrue: [ each printString ]
					ifFalse: [ each reference printString ] ]
]

{ #category : 'testing' }
GtLCheckpoints >> isAvailable: aCheckpoint [
	^ epicea notNil and: [ aCheckpoint isAvailableIn: epicea ]
]

{ #category : 'accessing' }
GtLCheckpoints >> named: aName ifNone: aBlock [
	^ checkpoints detect: [ :each | each name = aName ] ifNone: aBlock
]

{ #category : 'printing' }
GtLCheckpoints >> printOn: aStream [
	aStream
		print: checkpoints size;
		nextPutAll: ' checkpoints'
]

{ #category : 'accessing' }
GtLCheckpoints >> readProblem [
	^ readProblem
]

{ #category : 'persisting' }
GtLCheckpoints >> save [
	readProblem ifNotNil: [ self error: readProblem ].
	jsonFile
		write: (OrderedDictionary new
				at: 'checkpoints'
					put: (checkpoints collect: [ :each | each asDictionary ]) asArray
							, unreadable asArray;
				yourself)
]

{ #category : 'initialization' }
GtLCheckpoints >> setFile: aFileReference [
	"Read tolerantly: an entry that does not read is kept as it is, saved back unchanged and shown as a problem. An unreadable file names no checkpoint and is never written over; a file of a newer workbench is read and never written over, and the keys a newer workbench added stay."

	| aReading |
	file := aFileReference.
	jsonFile := GtLJsonFile on: file format: self class jsonFormat.
	checkpoints := OrderedCollection new.
	unreadable := OrderedCollection new.
	readProblem := nil.
	file exists ifFalse: [ ^ self ].
	aReading := [ jsonFile read ]
			on: Error
			do: [ :anError | 
				readProblem := file basename , ' is unreadable (' , anError messageText asString
						, '): repair it before a checkpoint is added'.
				unreadable
					add: (OrderedDictionary new
							at: 'name' put: file basename;
							at: 'problem' put: readProblem;
							yourself).
				^ self ].
	aReading readOnlyProblem
		ifNotNil: [ :aProblem | readProblem := aProblem , ': no checkpoint is added' ].
	(aReading dictionary at: 'checkpoints' ifAbsent: [ #() ])
		do: [ :each | 
			[ checkpoints add: (GtLCheckpoint fromDictionary: each) ]
				on: Error
				do: [ :anError | unreadable add: each ] ]
]

{ #category : 'accessing' }
GtLCheckpoints >> unreadable [
	^ unreadable copy
]
