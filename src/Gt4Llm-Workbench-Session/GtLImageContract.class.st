"
I am the versioned contract between a session image and its manager: one version per part (GtLImageContractPart), each the declared format of a file one side writes for the other, or the code version of the image's workbench code. A status writes under its key contract the versions it does not say under keys of its own (statusDictionary). How each side reads the other's newer or older files comes from the parts' formats; I decide nothing myself, the readers of those files do.
"
Class {
	#name : 'GtLImageContract',
	#superclass : 'Object',
	#instVars : [
		'versions'
	],
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLImageContract class >> current [
	"The contract of this code: the version of each of its parts."

	^ self new
		setVersions: (self parts
				inject: OrderedDictionary new
				into: [ :aDictionary :each | 
					aDictionary at: each key put: each currentVersion.
					aDictionary ])
]

{ #category : 'instance creation' }
GtLImageContract class >> fromStatus: anImageStatus [
	"The contract of the code that wrote the status: each part where the status says it, the parts a newer image added from its contract dictionary."

	| theVersions |
	theVersions := OrderedDictionary new.
	self parts
		do: [ :each | theVersions at: each key put: (each versionIn: anImageStatus) ].
	anImageStatus contract
		ifNotNil: [ :aDictionary | 
			aDictionary
				keysAndValuesDo: [ :aKey :aValue | 
					((theVersions includesKey: aKey) not and: [ aValue isInteger ])
						ifTrue: [ theVersions at: aKey put: aValue ] ] ].
	^ self new setVersions: theVersions
]

{ #category : 'constants' }
GtLImageContract class >> hookRecordFormat [
	"The record files the workbench's hooks write into the registry, one per hook call, named by this format and holding the agent's hook input as it is (GtLAgentEvent class>>isRecordFile:). The files carry no version: the status of the image whose hooks write them says it."

	<gtLJsonFormat: #lenient>
	^ GtLFileFormat
		named: '<launchId>.<event>.<epoch>-<pid>.json'
		version: 1
		migrations: #()
]

{ #category : 'accessing' }
GtLImageContract class >> partNamed: aKey [
	^ self parts
		detect: [ :each | each key = aKey ]
		ifNone: [ GtLImageContractPart unknownNamed: aKey ]
]

{ #category : 'accessing' }
GtLImageContract class >> parts [
	"The parts this code knows: the declared formats of the files one side writes for the other, and the code version. A status says the versions of the status, of the session.json it reads and of its code under keys of their own, the others in its contract dictionary."

	^ {(GtLImageContractPart
			key: 'status'
			format: (GtLFileFormat declaredBy: GtLImageStatus selector: #jsonFormat)
			writtenBy: #image)
			readFromStatus: [ :aStatus | aStatus protocolVersion ];
			yourself.
		GtLImageContractPart
			key: 'hookRecords'
			format: (GtLFileFormat declaredBy: self selector: #hookRecordFormat)
			writtenBy: #image.
		GtLImageContractPart
			key: 'imageManifest'
			format: (GtLFileFormat
					declaredBy: GtLImageAgentFolderRecord
					selector: #jsonFormat)
			writtenBy: #image.
		(GtLImageContractPart
			key: 'descriptorRead'
			format: (GtLFileFormat
					declaredBy: GtLWorkSessionDescriptor
					selector: #jsonFormat)
			writtenBy: #manager)
			readFromStatus: [ :aStatus | aStatus descriptorFormat ];
			versionBefore: 0;
			yourself.
		GtLImageContractPart
			key: 'acpRequestRead'
			format: (GtLFileFormat
					declaredBy: GtLAcpSessionDriver
					selector: #requestFormat)
			writtenBy: #manager.
		(GtLImageContractPart
			key: 'code'
			description: 'the code version of the image''s workbench code'
			version: GtLStartupRun codeVersion
			policy: 'decided by the work session''s code sync (GtLCodeSync)')
			readFromStatus: [ :aStatus | aStatus codeVersion ];
			versionBefore: 0;
			yourself}
]

{ #category : 'gt-extensions' }
GtLImageContract >> gtPartsFor: aView [
	<gtView>
	| aManagers |
	aManagers := self class current.
	^ aView columnedList
		title: 'Contract';
		priority: 10;
		question: 'Which files do the session image and this manager write for each other, in which format, and how does each read the other''s?';
		items: [ self partsAgainst: aManagers ];
		column: 'Part'
			text: [ :each | each key ]
			width: 110;
		column: 'Image'
			text: [ :each | (self versionOf: each key) ifNil: [ '' ] ]
			width: 50;
		column: 'Manager'
			text: [ :each | (aManagers versionOf: each key) ifNil: [ '' ] ]
			width: 60;
		column: 'How the reader takes the other side''s'
			text: [ :each | self verdictOf: each against: aManagers ];
		column: 'What it is' text: [ :each | each description ]
]

{ #category : 'comparing' }
GtLImageContract >> partsAgainst: aManagersContract [
	"Every part either side knows, mine first."

	^ versions keys
		, (aManagersContract versions keys reject: [ :each | versions includesKey: each ])
		collect: [ :each | self class partNamed: each ]
		as: Array
]

{ #category : 'printing' }
GtLImageContract >> printOn: aStream [
	aStream nextPutAll: 'Image contract '.
	versions printElementsOn: aStream
]

{ #category : 'initialization' }
GtLImageContract >> setVersions: aDictionary [
	versions := aDictionary
]

{ #category : 'converting' }
GtLImageContract >> statusDictionary [
	"What a status writes under its key contract: the parts it does not say under keys of their own."

	| aDictionary |
	aDictionary := OrderedDictionary new.
	versions
		keysAndValuesDo: [ :aKey :aVersion | 
			(self class partNamed: aKey) isWrittenInTheContract
				ifTrue: [ aDictionary at: aKey put: aVersion ] ].
	^ aDictionary
]

{ #category : 'comparing' }
GtLImageContract >> verdictOf: aPart against: aManagersContract [
	^ aPart
		verdictOf: (self versionOf: aPart key)
		against: (aManagersContract versionOf: aPart key)
]

{ #category : 'accessing' }
GtLImageContract >> versionOf: aKey [
	^ versions at: aKey ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLImageContract >> versions [
	^ versions
]
