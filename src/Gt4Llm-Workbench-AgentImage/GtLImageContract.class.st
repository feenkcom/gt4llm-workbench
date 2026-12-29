"
I am the versioned contract between an agent image and its workbench image: the versions of the files the two sides must agree on, and the code version.

The two images may run different versions of the workbench code, so each part has a version of its own instead of one global version ({{gtMethod:GtLImageContract class>>#parts}}, each a {{gtClass:GtLImageContractPart}}). The agent image writes the status, the hook records, the agent folder's image manifest, pulse.json, interrupt-report.json, the Epicea baselines and the apply reports; the workbench image writes session.json, the ACP request, the rendered agent configuration, changes/sent.json and interrupt-request.json; the last part is the code version of the image's workbench code. A new file between the two sides gets a declared format ({{gtClass:GtLFileFormat}}) and a part.

{{gtMethod:GtLImageContract class>>#current}} is the contract of the running code. The agent image writes it into its status, without repeating a part the status already gives under a key of its own ({{gtMethod:GtLImageContract>>#statusDictionary}}). The workbench image reads it back with {{gtMethod:GtLImageContract class>>#fromStatus:}} and keeps the parts a newer image added. I decide nothing: how a side reads a newer or older file is the policy of the part's declared format, and my Contract view says it per part.
"
Class {
	#name : 'GtLImageContract',
	#superclass : 'Object',
	#instVars : [
		'versions'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Model',
	#package : 'Gt4Llm-Workbench-AgentImage',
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
GtLImageContract class >> fromStatus: aStartupStatus [
	"The contract of the code that wrote the status: each part where the status says it, the parts a newer image added from its contract dictionary."

	| theVersions |
	theVersions := OrderedDictionary new.
	self parts
		do: [ :each | theVersions at: each key put: (each versionIn: aStartupStatus) ].
	aStartupStatus contract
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
	^ GtLFileFormat named: '<launchId>.<event>.<epoch>-<pid>.json' version: 1
]

{ #category : 'accessing' }
GtLImageContract class >> partNamed: aKey [
	^ self parts
		detect: [ :each | each key = aKey ]
		ifNone: [ GtLImageContractPart unknownNamed: aKey ]
]

{ #category : 'accessing' }
GtLImageContract class >> parts [
	"The parts this code knows: the declared formats of all the files one side writes for the other, and the code version. A status says the versions of the status, of the session.json it reads and of its code under keys of their own, the others in its contract dictionary."

	^ {(GtLImageContractPart
			key: 'status'
			format: (GtLFileFormat declaredBy: GtLStartupStatus selector: #jsonFormat)
			writtenBy: #agentImage)
			readFromStatus: [ :aStatus | aStatus protocolVersion ];
			yourself.
		GtLImageContractPart
			key: 'hookRecords'
			format: (GtLFileFormat declaredBy: self selector: #hookRecordFormat)
			writtenBy: #agentImage.
		GtLImageContractPart
			key: 'imageManifest'
			format: (GtLFileFormat
					declaredBy: GtLImageAgentFolderRecord
					selector: #jsonFormat)
			writtenBy: #agentImage.
		(GtLImageContractPart
			key: 'descriptorRead'
			format: (GtLFileFormat
					declaredBy: GtLWorkSessionDescriptor
					selector: #jsonFormat)
			writtenBy: #workbenchImage)
			readFromStatus: [ :aStatus | aStatus descriptorFormat ];
			yourself.
		GtLImageContractPart
			key: 'acpRequestRead'
			format: (GtLFileFormat
					declaredBy: GtLAcpSessionDriver
					selector: #requestFormat)
			writtenBy: #workbenchImage.
		GtLImageContractPart
			key: 'agentConfigurationRead'
			format: (GtLFileFormat
					declaredBy: GtLRenderedAgentConfiguration
					selector: #jsonFormat)
			writtenBy: #workbenchImage.
		GtLImageContractPart
			key: 'pulse'
			format: (GtLFileFormat declaredBy: GtLImagePulse selector: #jsonFormat)
			writtenBy: #agentImage.
		GtLImageContractPart
			key: 'interruptReport'
			format: (GtLFileFormat
					declaredBy: GtLInterruptedProcess
					selector: #jsonFormat)
			writtenBy: #agentImage.
		GtLImageContractPart
			key: 'epiceaBaselines'
			format: (GtLFileFormat declaredBy: GtLEpiceaBaseline selector: #jsonFormat)
			writtenBy: #agentImage.
		GtLImageContractPart
			key: 'changesApplyReports'
			format: (GtLFileFormat
					declaredBy: GtLChangesApplyReport
					selector: #jsonFormat)
			writtenBy: #agentImage.
		GtLImageContractPart
			key: 'sentChangesRead'
			format: (GtLFileFormat declaredBy: GtLSentChanges selector: #jsonFormat)
			writtenBy: #workbenchImage.
		GtLImageContractPart
			key: 'interruptRequestRead'
			format: (GtLFileFormat
					declaredBy: GtLImageWatchdog
					selector: #interruptRequestFormat)
			writtenBy: #workbenchImage.
		(GtLImageContractPart
			key: 'code'
			description: 'the code version of the image''s workbench code'
			version: GtLAgentImageStartup codeVersion
			policy: 'decided by the work session''s code policy (GtLCodePolicy)')
			readFromStatus: [ :aStatus | aStatus codeVersion ];
			yourself}
]

{ #category : 'gt-extensions' }
GtLImageContract >> gtPartsFor: aView [
	<gtView>
	| aWorkbenchImages |
	aWorkbenchImages := self class current.
	^ aView columnedList
		title: 'Contract';
		priority: 10;
		question: 'Which files do the agent image and this workbench image write for each other, in which format, and how does each read the other''s?';
		items: [ self partsAgainst: aWorkbenchImages ];
		column: 'Part'
			text: [ :each | each key ]
			width: 110;
		column: 'Image'
			text: [ :each | (self versionOf: each key) ifNil: [ '' ] ]
			width: 50;
		column: 'WorkbenchImage'
			text: [ :each | (aWorkbenchImages versionOf: each key) ifNil: [ '' ] ]
			width: 60;
		column: 'How the reader takes the other side''s'
			text: [ :each | self verdictOf: each against: aWorkbenchImages ];
		column: 'What it is' text: [ :each | each description ]
]

{ #category : 'comparing' }
GtLImageContract >> partsAgainst: aWorkbenchImagesContract [
	"Every part either side knows, mine first."

	^ versions keys
		, (aWorkbenchImagesContract versions keys reject: [ :each | versions includesKey: each ])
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
GtLImageContract >> verdictOf: aPart against: aWorkbenchImagesContract [
	^ aPart
		verdictOf: (self versionOf: aPart key)
		against: (aWorkbenchImagesContract versionOf: aPart key)
]

{ #category : 'accessing' }
GtLImageContract >> versionOf: aKey [
	^ versions at: aKey ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLImageContract >> versions [
	^ versions
]
