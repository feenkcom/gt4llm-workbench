"
I am the examples of the versioned contract between a session image and its manager (GtLImageContract): its named parts, one version per part whatever keys a status has, and how a reader treats a file of a newer format: read and written back when it says it is compatible with the reader's format, read-only with a problem otherwise.
"
Class {
	#name : 'GtLImageContractExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Session-Examples',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Examples'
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
	aCode := GtLSessionImageCode fromStatus: aStatus.
	self assert: aCode codeVersion equals: (aCode contract versionOf: 'code').
	self
		assert: GtLImageContract current statusDictionary keys asArray
		equals: #('hookRecords' 'imageManifest' 'acpRequestRead').
	^ aContract
]

{ #category : 'examples' }
GtLImageContractExamples >> newerContractSaysHowTheManagerReadsEachPart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 against a newer image''s contract the manager says, per part, how each side reads the other''s files, as the part''s declared format reads them: a newer status and newer hook records leniently, a newer manifest written over only when compatible, a request of this manager left out by an older image''s driver; newer code is the code sync''s decision, and a part it does not know is ignored'>
	| theVersions aNewer anOlder aManagers |
	theVersions := GtLImageContract current versions copy.
	theVersions
		keysAndValuesDo: [ :aKey :aVersion | theVersions at: aKey put: aVersion + 1 ].
	theVersions at: 'telemetry' put: 1.
	aNewer := GtLImageContract new setVersions: theVersions.
	aManagers := GtLImageContract current.
	self
		assert: ((aNewer partsAgainst: aManagers) collect: [ :each | each key ])
		equals: #('status' 'hookRecords' 'imageManifest' 'descriptorRead' 'acpRequestRead' 'code' 'telemetry').
	self
		assert: (GtLImageContract partNamed: 'status') format kind
		equals: #lenient.
	self
		assert: (aNewer verdictOf: (GtLImageContract partNamed: 'status') against: aManagers)
		equals: 'newer: the manager reads it: read leniently, with a problem'.
	self
		assert: (aNewer
				verdictOf: (GtLImageContract partNamed: 'imageManifest')
				against: aManagers)
		equals: 'newer: the manager reads it: read, not written over unless it says it is compatible'.
	self
		assert: (aNewer verdictOf: (GtLImageContract partNamed: 'code') against: aManagers)
		equals: 'newer: decided by the work session''s code sync (GtLCodeSync)'.
	self
		assert: (aNewer verdictOf: (GtLImageContract partNamed: 'telemetry') against: aManagers)
		equals: 'ignored by this manager'.
	anOlder := GtLImageContract new
			setVersions: (OrderedDictionary new
					at: 'acpRequestRead' put: 0;
					yourself).
	self
		assert: (anOlder
				verdictOf: (GtLImageContract partNamed: 'acpRequestRead')
				against: aManagers)
		equals: 'older: the image reads the manager''s: left out by its readers, with a problem'.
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
	<gtLRequirement: 'agent-workbench/request-9.10 the session image writes its contract into its status: the formats of its hook records and agent folder manifest under contract, while the status''s own keys say its protocol, the session.json format it reads and its code version; a status that names none of these versions is read as code older than every one of them'>
	| aDirectory aStatus aContract anOlder aManagers |
	aDirectory := GtLWorkbenchSessionExamples new descriptorDirectory.
	(GtLWorkbenchSessionExamples new
		startupRunOn: aDirectory
		environment: GtLFakeSessionImageEnvironment new) runOnce.
	self
		assert: ((GtLAtomicFile on: aDirectory / GtLImageStatus fileName) readJson
				at: 'contract') keys asArray
		equals: #('hookRecords' 'imageManifest' 'acpRequestRead').
	aStatus := GtLImageStatus readFromDirectory: aDirectory.
	aContract := GtLImageContract fromStatus: aStatus.
	aManagers := GtLImageContract current.
	self assert: aContract versions equals: aManagers versions.
	self
		assert: aContract versions keys asArray
		equals: #('status' 'hookRecords' 'imageManifest' 'descriptorRead' 'acpRequestRead' 'code').
	self
		assert: ((aContract partsAgainst: aManagers)
				collect: [ :each | aContract verdictOf: each against: aManagers ]) asSet
				asArray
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
				against: aManagers)
		equals: 'older: the image reads the manager''s: '
				, (GtLImageContract partNamed: 'descriptorRead') format newerFilePolicy.
	self assert: (anOlder versionOf: 'acpRequestRead') equals: 1.
	^ aContract
]
