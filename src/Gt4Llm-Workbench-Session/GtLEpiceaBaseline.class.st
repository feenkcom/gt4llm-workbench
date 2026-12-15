"
I am where the work session's own Epicea work of one VM session begins (changes/baselines/<vmSessionId>.json): the head of the image's Epicea store after the bootstrap and the replay of the sent changes. The image writes me at every start; the manager gathers the work session's work by reading, from disk, the entries after each of my instances in the installation's pharo-local/ombu-sessions, also when the image is stopped.
"
Class {
	#name : 'GtLEpiceaBaseline',
	#superclass : 'Object',
	#instVars : [
		'vmSessionId',
		'head',
		'recordedAt'
	],
	#category : 'Gt4Llm-Workbench-Session-Transfer',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Transfer'
}

{ #category : 'accessing' }
GtLEpiceaBaseline class >> allIn: aSessionDirectory [
	"Oldest first; an unreadable one and one of a newer format are left out (problemsIn: names them)."

	^ ((self readingsIn: aSessionDirectory)
		select: [ :each | each value notNil and: [ each value isNewer not ] ]
		thenCollect: [ :each | self fromDictionary: each value dictionary ])
		sorted: [ :a :b | a recordedAt <= b recordedAt ]
]

{ #category : 'accessing' }
GtLEpiceaBaseline class >> directoryIn: aSessionDirectory [
	^ aSessionDirectory / 'changes' / 'baselines'
]

{ #category : 'instance creation' }
GtLEpiceaBaseline class >> fromDictionary: aDictionary [
	^ self
		vmSessionId: (aDictionary at: 'vmSessionId')
		head: (aDictionary at: 'head')
		at: (DateAndTime fromString: (aDictionary at: 'recordedAt'))
]

{ #category : 'accessing' }
GtLEpiceaBaseline class >> jsonFormat [
	<gtLJsonFormat: #record>
	^ GtLFileFormat
		named: 'baseline'
		version: 1
		migrations: #()
]

{ #category : 'accessing' }
GtLEpiceaBaseline class >> problemsIn: aSessionDirectory [
	^ (self readingsIn: aSessionDirectory)
		reject: [ :each | each value notNil and: [ each value isNewer not ] ]
		thenCollect: [ :each | 
			each key basename , ' is left out: '
				, (each value
						ifNil: [ 'unreadable' ]
						ifNotNil: [ :aReading | aReading problems first ]) ]
]

{ #category : 'accessing' }
GtLEpiceaBaseline class >> readingsIn: aSessionDirectory [
	"Each baseline file with its reading, nil when it does not read as a baseline."

	| aDirectory |
	aDirectory := self directoryIn: aSessionDirectory.
	aDirectory exists ifFalse: [ ^ #() ].
	^ (aDirectory filesMatching: '*.json')
		collect: [ :each | 
			each
				-> ([ | aReading |
					aReading := self jsonFormat readFile: each.
					aReading isNewer ifFalse: [ self fromDictionary: aReading dictionary ].
					aReading ] on: Error do: [ :anError | nil ]) ]
]

{ #category : 'instance creation' }
GtLEpiceaBaseline class >> vmSessionId: aString head: aHeadString at: aDateAndTime [
	^ self new
		setVmSessionId: aString
		head: aHeadString
		at: aDateAndTime
]

{ #category : 'accessing' }
GtLEpiceaBaseline >> head [
	^ head
]

{ #category : 'accessing' }
GtLEpiceaBaseline >> recordedAt [
	^ recordedAt
]

{ #category : 'accessing' }
GtLEpiceaBaseline >> reference [
	^ GtLEpiceaLogAccess referenceFromString: head
]

{ #category : 'initialization' }
GtLEpiceaBaseline >> setVmSessionId: aString head: aHeadString at: aDateAndTime [
	vmSessionId := aString.
	head := aHeadString.
	recordedAt := aDateAndTime
]

{ #category : 'accessing' }
GtLEpiceaBaseline >> vmSessionId [
	^ vmSessionId
]

{ #category : 'actions' }
GtLEpiceaBaseline >> writeIn: aSessionDirectory [
	| aDirectory |
	aDirectory := (self class directoryIn: aSessionDirectory) ensureCreateDirectory.
	(GtLAtomicFile on: aDirectory / (vmSessionId , '.json'))
		writeJson: (OrderedDictionary new
				at: 'formatVersion' put: self class jsonFormat version;
				at: 'vmSessionId' put: vmSessionId;
				at: 'head' put: head;
				at: 'recordedAt' put: recordedAt printString;
				yourself)
]
