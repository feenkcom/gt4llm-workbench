"
I am one part of the contract between an agent image and its workbench image ({{gtClass:GtLImageContract}}).

A part is either the declared format of a file one side writes for the other, with which side writes it (#agentImage or #workbenchImage), or a fact such as the code version. I know my version in this code ({{gtMethod:GtLImageContractPart>>#currentVersion}}), where a status says it ({{gtMethod:GtLImageContractPart>>#versionIn:}}: under a key of its own, else in the status's contract dictionary), and the version to assume for a status of code from before it said one.

{{gtMethod:GtLImageContractPart>>#verdictOf:against:}} says how the reader takes the other side's file when the versions differ, from my format's reading policies; a part that only a newer workbench knows is ignored by this one ({{gtMethod:GtLImageContractPart class>>#unknownNamed:}}).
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
	#category : 'Gt4Llm-Workbench-AgentImage-Model',
	#package : 'Gt4Llm-Workbench-AgentImage',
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
	"aWriter is #image for a file the image writes for the workbench image, #workbenchImage for one the workbench image writes for the image."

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
		policy: 'ignored by this workbench image')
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
		, (writer = #agentImage
				ifTrue: [ ', written by the image for the workbench image' ]
				ifFalse: [ ', written by the workbench image for the image' ])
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
	"How the reader of my file reads one of the other side: the workbench image a file of the image, the image one of the workbench image; the policies are my format's."

	| aFileIsNewer |
	format ifNil: [ ^ policy ].
	aFileIsNewer := aBoolean = (writer = #agentImage).
	^ (writer = #agentImage
		ifTrue: [ 'the workbench image reads it: ' ]
		ifFalse: [ 'the image reads the workbench image''s: ' ])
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
GtLImageContractPart >> verdictOf: anImagesVersion against: aWorkbenchImagesVersion [
	"How this workbench image and the image read each other's files of my part, the image's version against the workbench image's."

	(anImagesVersion isNil or: [ aWorkbenchImagesVersion isNil ])
		ifTrue: [ ^ self readingWhenTheImageIsNewer: true ].
	anImagesVersion = aWorkbenchImagesVersion ifTrue: [ ^ 'the same' ].
	^ anImagesVersion > aWorkbenchImagesVersion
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
