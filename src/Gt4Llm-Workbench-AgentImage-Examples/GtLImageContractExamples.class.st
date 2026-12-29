"
I test the versioned contract between an agent image and its workbench image ({{gtClass:GtLImageContract}}) and how a reader treats a file of a newer format.

They cover:
- the contract: an agent image's startup writes it into its status, and a status that names none leaves the versions unknown ({{gtMethod:GtLImageContractExamples>>#statusNamesTheImagesContract}})
- one place per version: the status's own keys give its protocol, the session.json format it reads and the code version, and its contract dictionary gives the others ({{gtMethod:GtLImageContractExamples>>#contractTakesEachVersionFromOnePlace}})
- against a newer image's contract, how each side reads the other's files, part by part ({{gtMethod:GtLImageContractExamples>>#newerContractSaysHowTheWorkbenchImageReadsEachPart}})
- a file of a newer format is read-only with a problem, by one rule ({{gtMethod:GtLImageContractExamples>>#readOnlyFileAndItsProblemAgree}})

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
GtLImageContractExamples >> contractTakesEachVersionFromOnePlace [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 the contract carries no copy of a status key: the code version, the status protocol and the session.json format the image reads come from the status''s own keys, also when a status names them again in its contract (code of the first contract), so the Code and Contract views of a work session say the same'>
	| aStatus aContract aCode |
	aStatus := GtLStartupStatus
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
		equals: #('hookRecords' 'imageManifest' 'acpRequestRead' 'agentConfigurationRead' 'pulse' 'interruptReport' 'epiceaBaselines' 'changesApplyReports' 'sentChangesRead' 'interruptRequestRead').
	^ aContract
]

{ #category : 'examples' }
GtLImageContractExamples >> newerContractSaysHowTheWorkbenchImageReadsEachPart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 against a newer image''s contract the workbench image says, per part, how each side reads the other''s files, as the part''s declared format reads them: a newer status and newer hook records leniently, a newer manifest never written over, a request of this workbench image left out by an older image''s driver; newer code is the code policy''s decision, and a part it does not know is ignored'>
	| theVersions aNewer anOlder aWorkbenchImages |
	theVersions := GtLImageContract current versions copy.
	theVersions
		keysAndValuesDo: [ :aKey :aVersion | theVersions at: aKey put: aVersion + 1 ].
	theVersions at: 'telemetry' put: 1.
	aNewer := GtLImageContract new setVersions: theVersions.
	aWorkbenchImages := GtLImageContract current.
	self
		assert: ((aNewer partsAgainst: aWorkbenchImages) collect: [ :each | each key ])
		equals: #('status' 'hookRecords' 'imageManifest' 'descriptorRead' 'acpRequestRead' 'agentConfigurationRead' 'pulse' 'interruptReport' 'epiceaBaselines' 'changesApplyReports' 'sentChangesRead' 'interruptRequestRead' 'code' 'telemetry').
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
		equals: 'newer: the workbench image reads it: read, not written over'.
	self
		assert: (aNewer
				verdictOf: (GtLImageContract partNamed: 'pulse')
				against: aWorkbenchImages)
		equals: 'newer: the workbench image reads it: read leniently, with a problem'.
	self
		assert: (aNewer
				verdictOf: (GtLImageContract partNamed: 'sentChangesRead')
				against: aWorkbenchImages)
		equals: 'newer: the image reads the workbench image''s: not read, an older format has no reading in this code'.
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
	<gtLRequirement: 'agent-workbench/request-9.10 one rule says when a file is a problem and when a durable one is not written over: only a newer file; its read-only problem is its own text, among the reading''s problems'>
	| aFormat theReadings |
	aFormat := GtLFileFormatExamples new exampleFormat.
	theReadings := #(1 nil 2 3)
			collect: [ :aVersion | 
				| aDictionary |
				aDictionary := OrderedDictionary new.
				aVersion ifNotNil: [ aDictionary at: 'formatVersion' put: aVersion ].
				aFormat read: aDictionary ].
	theReadings
		do: [ :each | 
			self assert: each isReadOnly equals: each isNewer.
			self assert: each readOnlyProblem notNil equals: each isReadOnly.
			each readOnlyProblem
				ifNotNil: [ :aProblem | self assert: (each problems includes: aProblem) ] ].
	self
		assert: (theReadings collect: [ :each | each isReadOnly ]) asArray
		equals: #(false false true true).
	self
		assert: theReadings last readOnlyProblem
		equals: 'example.json format 3 was written by a newer or an unreleased workbench (this one reads format 1): read-only'.
	^ theReadings
]

{ #category : 'examples' }
GtLImageContractExamples >> statusNamesTheImagesContract [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 the agent image writes its contract into its status: the formats of the files it writes for the workbench image and of those it reads from it under contract, while the status''s own keys say its protocol, the session.json format it reads and its code version; a status that names none of these versions leaves them unknown'>
	| aDirectory aStatus aContract anOlder aWorkbenchImages |
	aDirectory := GtLAgentImagePackageExamples new descriptorDirectory.
	(GtLAgentImagePackageExamples new
		agentImageStartupOn: aDirectory
		environment: GtLFakeAgentImageEnvironment new) runOnce.
	self
		assert: ((GtLCanonicalJson readFile: aDirectory / GtLStartupStatus fileName)
				at: 'contract') keys asArray
		equals: #('acpRequestRead' 'agentConfigurationRead' 'changesApplyReports' 'epiceaBaselines' 'hookRecords' 'imageManifest' 'interruptReport' 'interruptRequestRead' 'pulse' 'sentChangesRead').
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
	aContract := GtLImageContract fromStatus: aStatus.
	aWorkbenchImages := GtLImageContract current.
	self assert: aContract versions equals: aWorkbenchImages versions.
	self
		assert: aContract versions keys asArray
		equals: #('status' 'hookRecords' 'imageManifest' 'descriptorRead' 'acpRequestRead' 'agentConfigurationRead' 'pulse' 'interruptReport' 'epiceaBaselines' 'changesApplyReports' 'sentChangesRead' 'interruptRequestRead' 'code').
	self
		assert: ((aContract partsAgainst: aWorkbenchImages)
				collect: [ :each | aContract verdictOf: each against: aWorkbenchImages ])
				asSet asArray
		equals: #('the same').
	anOlder := GtLImageContract
			fromStatus: (GtLStartupStatus
					fromDictionary: (aStatus asDictionary
							removeKey: 'contract';
							removeKey: 'codeVersion';
							removeKey: 'descriptorFormat';
							yourself)).
	self assert: (anOlder versionOf: 'code') isNil.
	self assert: (anOlder versionOf: 'descriptorRead') isNil.
	self assert: (anOlder versionOf: 'acpRequestRead') isNil.
	^ aContract
]
