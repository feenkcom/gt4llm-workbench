"
I test the versioned contract between an agent image and its workbench image ({{gtClass:GtLImageContract}}) and how a reader treats a file of a newer format.

They cover:
- the contract: an agent image's startup writes it into its status, and a status that names none reads as older code ({{gtMethod:GtLImageContractExamples>>#statusNamesTheImagesContract}})
- one place per version: the status's own keys give its protocol, the session.json format it reads and the code version, and its contract dictionary gives the others ({{gtMethod:GtLImageContractExamples>>#contractTakesEachVersionFromOnePlace}})
- against a newer image's contract, how each side reads the other's files, part by part ({{gtMethod:GtLImageContractExamples>>#newerContractSaysHowTheWorkbenchImageReadsEachPart}})
- a durable file of a newer format is read and written back when it says it is compatible with the reader's format, and read-only with a problem otherwise ({{gtMethod:GtLImageContractExamples>>#compatibleNewerFileIsReadAndWrittenBack}})

The startup runs on a memory file system with the fixtures of {{gtClass:GtLAgentImagePackageExamples}}.

{{gtExample:GtLImageContractExamples>>#newerContractSaysHowTheWorkbenchImageReadsEachPart|codeExpanded=false|previewExpanded=true|previewHeight=200}}
"
Class {
	#name : 'GtLImageContractExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-AgentImage-Examples-Model',
	#package : 'Gt4Llm-Workbench-AgentImage-Examples',
	#tag : 'Model'
}

{ #category : 'examples' }
GtLImageContractExamples >> compatibleNewerFileIsReadAndWrittenBack [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a durable file of a newer format whose writer says that readers of this format may write it (compatibleFormat) is read without a problem and written back with its version, its compatibility and its newer keys; one that says a newer compatibility stays read-only'>
	| aFormat aFile aJsonFile aWritten anIncompatible |
	aFormat := GtLFileFormatExamples new threeVersionFormat.
	aFile := FileSystem memory root / 'example.json'.
	(GtLAtomicFile on: aFile)
		writeJson: (OrderedDictionary new
				at: 'formatVersion' put: 4;
				at: 'compatibleFormat' put: 3;
				at: 'appearance' put: (OrderedDictionary with: 'colour' -> 'blue');
				at: 'pattern' put: 'stripes';
				yourself).
	aJsonFile := GtLJsonFile on: aFile format: aFormat.
	aJsonFile read.
	self assert: aJsonFile reading isNewer.
	self assert: aJsonFile reading isCompatibleNewer.
	self assert: aJsonFile reading isReadOnly not.
	self assert: aJsonFile reading problems isEmpty.
	self
		assert: aJsonFile reading compatibilityNote
		equals: 'example.json format 4 is newer than 3 but compatible with format 3: read and written, its newer keys kept'.
	aJsonFile
		write: (OrderedDictionary new
				at: 'appearance' put: (OrderedDictionary with: 'colour' -> 'green');
				yourself).
	aWritten := (GtLAtomicFile on: aFile) readJson.
	self assert: (aWritten at: 'formatVersion') equals: 4.
	self assert: (aWritten at: 'compatibleFormat') equals: 3.
	self assert: (aWritten at: 'pattern') equals: 'stripes'.
	self assert: ((aWritten at: 'appearance') at: 'colour') equals: 'green'.
	anIncompatible := aFormat
			read: (OrderedDictionary new
					at: 'formatVersion' put: 5;
					at: 'compatibleFormat' put: 4;
					yourself).
	self assert: anIncompatible isReadOnly.
	^ aWritten
]

{ #category : 'examples' }
GtLImageContractExamples >> contractTakesEachVersionFromOnePlace [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 the contract carries no copy of a status key: the code version, the status protocol and the session.json format the image reads come from the status''s own keys, also when a status names them again in its contract (code of the first contract), so the Code and Contract views of a work session say the same'>
	| aStatus aContract aCode |
	aStatus := GtLImageStatus
			fromDictionary: (OrderedDictionary new
					at: 'state' put: 'ready';
					at: 'protocolVersion' put: 1;
					at: 'codeVersion' put: 3;
					at: 'descriptorFormat' put: 4;
					at: 'contract'
						put: (OrderedDictionary new
								at: 'status' put: 7;
								at: 'hookRecords' put: 1;
								at: 'imageManifest' put: 2;
								at: 'descriptorRead' put: 7;
								at: 'code' put: 1;
								yourself);
					yourself).
	aContract := GtLImageContract fromStatus: aStatus.
	self assert: (aContract versionOf: 'code') equals: 3.
	self assert: (aContract versionOf: 'status') equals: 1.
	self assert: (aContract versionOf: 'descriptorRead') equals: 4.
	self assert: (aContract versionOf: 'imageManifest') equals: 2.
	aCode := GtLAgentImageCode fromStatus: aStatus.
	self assert: aCode codeVersion equals: (aCode contract versionOf: 'code').
	self
		assert: GtLImageContract current statusDictionary keys asArray
		equals: #('hookRecords' 'imageManifest' 'acpRequestRead' 'agentConfigurationRead').
	^ aContract
]

{ #category : 'examples' }
GtLImageContractExamples >> newerContractSaysHowTheWorkbenchImageReadsEachPart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 against a newer image''s contract the workbench image says, per part, how each side reads the other''s files, as the part''s declared format reads them: a newer status and newer hook records leniently, a newer manifest written over only when compatible, a request of this workbench image left out by an older image''s driver; newer code is the code policy''s decision, and a part it does not know is ignored'>
	| theVersions aNewer anOlder aWorkbenchImages |
	theVersions := GtLImageContract current versions copy.
	theVersions
		keysAndValuesDo: [ :aKey :aVersion | theVersions at: aKey put: aVersion + 1 ].
	theVersions at: 'telemetry' put: 1.
	aNewer := GtLImageContract new setVersions: theVersions.
	aWorkbenchImages := GtLImageContract current.
	self
		assert: ((aNewer partsAgainst: aWorkbenchImages) collect: [ :each | each key ])
		equals: #('status' 'hookRecords' 'imageManifest' 'descriptorRead' 'acpRequestRead' 'agentConfigurationRead' 'code' 'telemetry').
	self
		assert: (GtLImageContract partNamed: 'status') format kind
		equals: #lenient.
	self
		assert: (aNewer
				verdictOf: (GtLImageContract partNamed: 'status')
				against: aWorkbenchImages)
		equals: 'newer: the workbench image reads it: read leniently, with a problem'.
	self
		assert: (aNewer
				verdictOf: (GtLImageContract partNamed: 'imageManifest')
				against: aWorkbenchImages)
		equals: 'newer: the workbench image reads it: read, not written over unless it says it is compatible'.
	self
		assert: (aNewer
				verdictOf: (GtLImageContract partNamed: 'code')
				against: aWorkbenchImages)
		equals: 'newer: decided by the work session''s code policy (GtLCodePolicy)'.
	self
		assert: (aNewer
				verdictOf: (GtLImageContract partNamed: 'telemetry')
				against: aWorkbenchImages)
		equals: 'ignored by this workbench image'.
	anOlder := GtLImageContract new
			setVersions: (OrderedDictionary new
					at: 'acpRequestRead' put: 0;
					yourself).
	self
		assert: (anOlder
				verdictOf: (GtLImageContract partNamed: 'acpRequestRead')
				against: aWorkbenchImages)
		equals: 'older: the image reads the workbench image''s: left out by its readers, with a problem'.
	^ aNewer
]

{ #category : 'examples' }
GtLImageContractExamples >> readOnlyFileAndItsProblemAgree [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 one rule says when a newer file is a problem and when a durable one is not written over: only a newer file that does not say it is compatible; its read-only problem is its own text, among the reading''s problems'>
	| aFormat theReadings |
	aFormat := GtLFileFormatExamples new threeVersionFormat.
	theReadings := {#(3 nil).
			#(4 3).
			#(5 4).
			#(4 nil)}
			collect: [ :aPair | 
				| aDictionary |
				aDictionary := OrderedDictionary new
						at: 'formatVersion' put: aPair first;
						yourself.
				aPair second
					ifNotNil: [ :aCompatible | aDictionary at: 'compatibleFormat' put: aCompatible ].
				aFormat read: aDictionary ].
	theReadings
		do: [ :each | 
			self assert: each isReadOnly equals: each isIncompatibleNewer.
			self assert: each readOnlyProblem notNil equals: each isReadOnly.
			each readOnlyProblem
				ifNotNil: [ :aProblem | self assert: (each problems includes: aProblem) ] ].
	self
		assert: (theReadings collect: [ :each | each isReadOnly ]) asArray
		equals: #(false false true true).
	self
		assert: theReadings last readOnlyProblem
		equals: 'example.json format 4 is newer than 3: read-only'.
	^ theReadings
]

{ #category : 'examples' }
GtLImageContractExamples >> statusNamesTheImagesContract [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 the agent image writes its contract into its status: the formats of its hook records and agent folder manifest under contract, while the status''s own keys say its protocol, the session.json format it reads and its code version; a status that names none of these versions is read as code older than every one of them'>
	| aDirectory aStatus aContract anOlder aWorkbenchImages |
	aDirectory := GtLAgentImagePackageExamples new descriptorDirectory.
	(GtLAgentImagePackageExamples new
		startupRunOn: aDirectory
		environment: GtLFakeAgentImageEnvironment new) runOnce.
	self
		assert: ((GtLAtomicFile on: aDirectory / GtLImageStatus fileName) readJson
				at: 'contract') keys asArray
		equals: #('hookRecords' 'imageManifest' 'acpRequestRead' 'agentConfigurationRead').
	aStatus := GtLImageStatus readFromDirectory: aDirectory.
	aContract := GtLImageContract fromStatus: aStatus.
	aWorkbenchImages := GtLImageContract current.
	self assert: aContract versions equals: aWorkbenchImages versions.
	self
		assert: aContract versions keys asArray
		equals: #('status' 'hookRecords' 'imageManifest' 'descriptorRead' 'acpRequestRead' 'agentConfigurationRead' 'code').
	self
		assert: ((aContract partsAgainst: aWorkbenchImages)
				collect: [ :each | aContract verdictOf: each against: aWorkbenchImages ])
				asSet asArray
		equals: #('the same').
	anOlder := GtLImageContract
			fromStatus: (GtLImageStatus
					fromDictionary: (aStatus asDictionary
							removeKey: 'contract';
							removeKey: 'codeVersion';
							removeKey: 'descriptorFormat';
							yourself)).
	self assert: (anOlder versionOf: 'code') equals: 0.
	self assert: (anOlder versionOf: 'descriptorRead') equals: 0.
	self
		assert: (anOlder
				verdictOf: (GtLImageContract partNamed: 'descriptorRead')
				against: aWorkbenchImages)
		equals: 'older: the image reads the workbench image''s: '
				, (GtLImageContract partNamed: 'descriptorRead') format newerFilePolicy.
	self assert: (anOlder versionOf: 'acpRequestRead') equals: 1.
	^ aContract
]
