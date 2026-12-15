"
I am one part of the contract between a session image and its manager (GtLImageContract): the declared format of a file one side writes for the other (writtenBy: #image or #manager), or a fact such as the code version, with where a status says my version. My verdicts are my format's reading policies (GtLFileFormat>>newerFilePolicy, olderFilePolicy); a part a newer workbench added is one the manager ignores (unknownNamed:).
"
Class {
	#name : 'GtLImageContractPart',
	#superclass : 'Object',
	#instVars : [
		'key',
		'format',
		'writer',
		'description',
		'policy',
		'statusReader',
		'versionBefore',
		'currentVersion'
	],
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLImageContractPart class >> key: aKey description: aDescription version: aVersion policy: aPolicy [
	^ self new
		setKey: aKey
		description: aDescription
		version: aVersion
		policy: aPolicy
]

{ #category : 'instance creation' }
GtLImageContractPart class >> key: aKey format: aFileFormat writtenBy: aWriter [
	"aWriter is #image for a file the image writes for the manager, #manager for one the manager writes for the image."

	^ self new
		setKey: aKey
		format: aFileFormat
		writtenBy: aWriter
]

{ #category : 'instance creation' }
GtLImageContractPart class >> unknownNamed: aKey [
	^ (self
		key: aKey
		description: 'a part a newer workbench added'
		version: nil
		policy: 'ignored by this manager')
		versionBefore: nil;
		yourself
]

{ #category : 'accessing' }
GtLImageContractPart >> currentVersion [
	"My version in this code."

	^ currentVersion
]

{ #category : 'accessing' }
GtLImageContractPart >> description [
	format ifNil: [ ^ description ].
	^ format name
		, (writer = #image
				ifTrue: [ ', written by the image for the manager' ]
				ifFalse: [ ', written by the manager for the image' ])
]

{ #category : 'accessing' }
GtLImageContractPart >> format [
	^ format
]

{ #category : 'testing' }
GtLImageContractPart >> isWrittenInTheContract [
	"A status writes my version in its contract dictionary, not under a key of its own."

	^ statusReader isNil
]

{ #category : 'accessing' }
GtLImageContractPart >> key [
	^ key
]

{ #category : 'printing' }
GtLImageContractPart >> printOn: aStream [
	aStream
		nextPutAll: 'Contract part ';
		nextPutAll: key
]

{ #category : 'accessing' }
GtLImageContractPart >> readFromStatus: aBlock [
	"A status says my version under a key of its own: [ :anImageStatus | ... ] answers it, or nil."

	statusReader := aBlock
]

{ #category : 'comparing' }
GtLImageContractPart >> readingWhenTheImageIsNewer: aBoolean [
	"How the reader of my file reads one of the other side: the manager a file of the image, the image one of the manager; the policies are my format's."

	| aFileIsNewer |
	format ifNil: [ ^ policy ].
	aFileIsNewer := aBoolean = (writer = #image).
	^ (writer = #image
		ifTrue: [ 'the manager reads it: ' ]
		ifFalse: [ 'the image reads the manager''s: ' ])
		, (aFileIsNewer
				ifTrue: [ format newerFilePolicy ]
				ifFalse: [ format olderFilePolicy ])
]

{ #category : 'initialization' }
GtLImageContractPart >> setKey: aKey description: aDescription version: aVersion policy: aPolicy [
	key := aKey.
	description := aDescription.
	currentVersion := aVersion.
	policy := aPolicy.
	versionBefore := 1
]

{ #category : 'initialization' }
GtLImageContractPart >> setKey: aKey format: aFileFormat writtenBy: aWriter [
	key := aKey.
	format := aFileFormat.
	writer := aWriter.
	currentVersion := aFileFormat version.
	versionBefore := 1
]

{ #category : 'comparing' }
GtLImageContractPart >> verdictOf: anImagesVersion against: aManagersVersion [
	"How this manager and the image read each other's files of my part, the image's version against the manager's."

	(anImagesVersion isNil or: [ aManagersVersion isNil ])
		ifTrue: [ ^ self readingWhenTheImageIsNewer: true ].
	anImagesVersion = aManagersVersion ifTrue: [ ^ 'the same' ].
	^ anImagesVersion > aManagersVersion
		ifTrue: [ 'newer: ' , (self readingWhenTheImageIsNewer: true) ]
		ifFalse: [ 'older: ' , (self readingWhenTheImageIsNewer: false) ]
]

{ #category : 'accessing' }
GtLImageContractPart >> versionBefore: anIntegerOrNil [
	"My version in a status of code from before it said it."

	versionBefore := anIntegerOrNil
]

{ #category : 'reading' }
GtLImageContractPart >> versionIn: anImageStatus [
	| aVersion |
	aVersion := statusReader
			ifNil: [ anImageStatus contract
					ifNotNil: [ :aDictionary | aDictionary at: key ifAbsent: [ nil ] ] ]
			ifNotNil: [ :aBlock | aBlock value: anImageStatus ].
	^ aVersion isInteger ifTrue: [ aVersion ] ifFalse: [ versionBefore ]
]
