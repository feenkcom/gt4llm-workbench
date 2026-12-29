"
I test how an agent image reads and writes files whose format may differ from its own: the Epicea baselines, changes/sent.json, the startup status and the watchdog's files, and how a spec writes its two halves.

The examples need only the agent-image packages and a memory file system. They cover:
- a baseline is a record of format 1: one of a newer format is left out, as an unreadable one is, and both are named as problems ({{gtMethod:GtLEpiceaBaseline class>>#problemsIn:}})
- sent.json keeps a key a newer workbench added when a file is recorded; one of a newer format is still read, but recording or forgetting a file is refused with the reason ({{gtMethod:GtLSentChanges>>#readProblem}})
- a status says the protocol of the code that wrote it and the session.json format that code reads; a status of a newer protocol is read with a problem, and its unknown keys are kept ({{gtMethod:GtLAgentImageFileFormatExamples>>#statusOfANewerAgentImagePackageIsReadLeniently}})
- the pulse, the interrupt request and the interrupt report are written with their format version, and a report of a newer format is left out ({{gtMethod:GtLAgentImageFileFormatExamples>>#theWatchdogFilesNameTheirFormatAndANewerReportIsLeftOut}})
- a spec writes each value under its half's key and forwards only what callers outside it read ({{gtMethod:GtLAgentImageFileFormatExamples>>#theSpecForwardsOnlyReadersToItsHalves}})

{{gtExample:GtLAgentImageFileFormatExamples>>#sentChangesKeepAKeyOfANewerWorkbenchAndANewerFormatRefusesToRecord|codeExpanded=false|previewExpanded=true}}
"
Class {
	#name : 'GtLAgentImageFileFormatExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-AgentImage-Examples-Model',
	#package : 'Gt4Llm-Workbench-AgentImage-Examples',
	#tag : 'Model'
}

{ #category : 'examples' }
GtLAgentImageFileFormatExamples >> baselineOfANewerFormatIsLeftOutWithAProblem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 an Epicea baseline is a record of format 1: one of a newer format is left out of the baselines, as an unreadable one is, and both are named as problems'>
	| aSessionDirectory theBaselines |
	aSessionDirectory := FileSystem memory root / 'sessions' / 's1'.
	(GtLEpiceaBaseline
		vmSessionId: 'vm-1'
		head: 'store@1'
		at: (DateAndTime fromString: '2026-12-09T10:00:00+01:00'))
		writeIn: aSessionDirectory.
	self
		assert: ((GtLCanonicalJson
				readFile: (GtLEpiceaBaseline directoryIn: aSessionDirectory) / 'vm-1.json')
				at: 'formatVersion')
		equals: 1.
	GtLCanonicalJson
		write: (OrderedDictionary new
				at: 'formatVersion' put: 2;
				at: 'vmSessionId' put: 'vm-2';
				at: 'heads' put: #('store@7');
				yourself)
		toFile: (GtLEpiceaBaseline directoryIn: aSessionDirectory) / 'vm-2.json'.
	(GtLEpiceaBaseline directoryIn: aSessionDirectory) / 'vm-3.json'
		writeStreamDo: [ :aStream | aStream nextPutAll: '{"vmSessionId": ' ].
	theBaselines := GtLEpiceaBaseline allIn: aSessionDirectory.
	self
		assert: (theBaselines collect: [ :each | each vmSessionId ]) asArray
		equals: #('vm-1').
	self
		assert: (GtLEpiceaBaseline problemsIn: aSessionDirectory) asSortedCollection asArray
		equals: #('vm-2.json is left out: baseline format 2 was written by a newer or an unreleased workbench (this one reads format 1): read-only' 'vm-3.json is left out: unreadable').
	^ theBaselines
]

{ #category : 'examples' }
GtLAgentImageFileFormatExamples >> sentChangesKeepAKeyOfANewerWorkbenchAndANewerFormatRefusesToRecord [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 changes/sent.json has its format version: a key a newer workbench added at the top stays when a file is recorded; a sent.json of a newer format is read, and writers refuse to record or forget with the reason'>
	| aSessionDirectory aSent aRecord aFile anError |
	aSessionDirectory := FileSystem memory root / 'sessions' / 's1'.
	aSent := GtLSentChanges in: aSessionDirectory.
	aFile := GtLEpiceaChangesFile on: aSessionDirectory / 'changes' / 'send-1.ombu'.
	aSent
		record: aFile
		changes: 3
		at: (DateAndTime fromString: '2026-12-09T10:00:00+01:00').
	aRecord := GtLCanonicalJson readFile: aSent recordFile.
	self assert: (aRecord at: 'formatVersion') equals: 1.
	aRecord at: 'carriedBy' put: 'a newer workbench'.
	GtLCanonicalJson write: aRecord toFile: aSent recordFile.
	aSent
		record: (GtLEpiceaChangesFile
				on: aSessionDirectory / 'changes' / 'unsaved-1.ombu')
		changes: 1
		at: (DateAndTime fromString: '2026-12-09T11:00:00+01:00').
	aRecord := GtLCanonicalJson readFile: aSent recordFile.
	self assert: (aRecord at: 'carriedBy') equals: 'a newer workbench'.
	self assert: (aRecord at: 'files') size equals: 2.
	GtLFileFormatExamples new rewrite: aSent recordFile asFormat: 2.
	self assert: aSent entries size equals: 2.
	self
		assert: aSent readProblem
		equals: 'sent.json format 2 was written by a newer or an unreleased workbench (this one reads format 1): read-only: changes are not carried or kept'.
	anError := [ aSent forget: aFile.
		nil ] on: Error do: [ :each | each ].
	self assert: anError messageText equals: aSent readProblem.
	self
		assert: ((GtLCanonicalJson readFile: aSent recordFile) at: 'files') size
		equals: 2.
	^ aSent
]

{ #category : 'examples' }
GtLAgentImageFileFormatExamples >> statusOfANewerAgentImagePackageIsReadLeniently [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 startup-status.json names the protocol of the agent-image package that wrote it and the session.json format its code reads; a status of a newer protocol is read, with a problem that says so'>
	| aStatus aWritten aNewer |
	aStatus := GtLStartupStatus new
			state: #ready;
			yourself.
	aWritten := aStatus asDictionary.
	self
		assert: (aWritten at: 'protocolVersion')
		equals: GtLStartupStatus protocolVersion.
	self
		assert: (aWritten at: 'descriptorFormat')
		equals: GtLWorkSessionDescriptor currentFormatVersion.
	self
		assert: ((GtLStartupStatus fromDictionary: aWritten)
				readsDescriptorFormat: GtLWorkSessionDescriptor currentFormatVersion).
	self assert: (GtLStartupStatus fromDictionary: aWritten) problems isEmpty.
	aNewer := GtLStartupStatus
			fromDictionary: (aWritten copy
					at: 'protocolVersion' put: GtLStartupStatus protocolVersion + 1;
					at: 'lateKey' put: 'kept';
					yourself).
	self assert: aNewer state equals: #ready.
	self assert: (aNewer problems first includesSubstring: 'newer agent-image package').
	self assert: (aNewer asDictionary at: 'lateKey') equals: 'kept'.
	self
		assert: ((GtLStartupStatus
				fromDictionary: (aWritten copy
						removeKey: 'descriptorFormat';
						yourself))
				readsDescriptorFormat: GtLWorkSessionDescriptor currentFormatVersion) not.
	^ aNewer
]

{ #category : 'examples' }
GtLAgentImageFileFormatExamples >> theSpecForwardsOnlyReadersToItsHalves [
	"The builders (the request, the profiles) and the work session fill the image and agent halves of a spec directly: the spec forwards only what callers outside it read, and a question by name. A spec built that way writes each value under its half's key."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-1 request + profile give a spec snapshot'>
	| theForwarded aSpec aDictionary |
	theForwarded := (GtLWorkSessionSpec methods
			select: [ :each | each protocolName = #delegating ])
			collect: [ :each | each selector ].
	self
		assert: (theForwarded select: [ :each | each isKeyword ]) asArray
		equals: #(#serviceNamed:).
	self assert: (theForwarded includes: #clientPackages) not.
	aSpec := GtLWorkSessionSpec new.
	aSpec agent runMode: GtLNoAgentRunMode new.
	aSpec image vmMode: #headless.
	aDictionary := aSpec asDictionary.
	self assert: ((aDictionary at: 'image') at: 'vmMode') equals: 'headless'.
	self assert: ((aDictionary at: 'agent') includesKey: 'runMode').
	^ aSpec
]

{ #category : 'examples' }
GtLAgentImageFileFormatExamples >> theWatchdogFilesNameTheirFormatAndANewerReportIsLeftOut [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 every JSON file the workbench writes declares its format: the pulse, the interrupt request and the interrupt report are written with their version; a report of a newer format is left out by its reader'>
	| aDirectory aReport aDictionary |
	aDirectory := FileSystem memory root / 'session'.
	(GtLImagePulse
		vmSessionId: 'vm-1'
		writtenAt: (DateAndTime fromString: '2026-12-28T10:00:00+00:00')
		levels: Dictionary new) writeToDirectory: aDirectory.
	self
		assert: ((GtLCanonicalJson readFile: aDirectory / GtLImagePulse fileName)
				at: 'formatVersion')
		equals: 1.
	self
		assert: (GtLImagePulse readFromDirectory: aDirectory) vmSessionId
		equals: 'vm-1'.
	GtLImageWatchdog requestInterruptIn: aDirectory vmSessionId: 'vm-1'.
	self
		assert: (GtLCanonicalJson
				readFile: aDirectory / GtLImageWatchdog interruptRequestFileName)
		equals: (OrderedDictionary new
				at: 'formatVersion' put: 1;
				at: 'vmSessionId' put: 'vm-1';
				yourself).
	aReport := GtLInterruptedProcess
			description: (Dictionary new
					at: 'name' put: 'busy';
					yourself)
			at: (DateAndTime fromString: '2026-12-28T10:00:01+00:00')
			vmSessionId: 'vm-1'.
	aReport writeToDirectory: aDirectory.
	self
		assert: (GtLInterruptedProcess readFromDirectory: aDirectory) vmSessionId
		equals: 'vm-1'.
	aDictionary := GtLCanonicalJson
			readFile: aDirectory / GtLInterruptedProcess fileName.
	aDictionary at: 'formatVersion' put: 2.
	GtLCanonicalJson
		write: aDictionary
		toFile: aDirectory / GtLInterruptedProcess fileName.
	self assert: (GtLInterruptedProcess readFromDirectory: aDirectory) isNil.
	^ GtLFileFormat declaredFormats
		select: [ :each | 
			#('pulse.json' 'interrupt-request.json' 'interrupt-report.json' '.folder-marker.json')
				includes: each name ]
]
