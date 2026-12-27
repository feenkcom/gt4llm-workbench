"
I test how an agent image reads files of a format other than its own: the Epicea baselines, changes/sent.json and the startup status.

The examples need only the agent-image packages and a memory file system. They cover:
- a baseline is a record of format 1: one of a newer format is left out, as an unreadable one is, and both are named as problems ({{gtMethod:GtLEpiceaBaseline class>>#problemsIn:}})
- sent.json keeps a key a newer workbench added when a file is recorded; one of a newer format is still read, but recording or forgetting a file is refused with the reason ({{gtMethod:GtLSentChanges>>#readProblem}})
- a status says the protocol of the code that wrote it and the session.json format that code reads; a status of a newer protocol is read with a problem, and its unknown keys are kept ({{gtMethod:GtLAgentImageFileFormatExamples>>#statusOfANewerAgentImagePackageIsReadLeniently}})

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
		assert: ((GtLAtomicFile
				on: (GtLEpiceaBaseline directoryIn: aSessionDirectory) / 'vm-1.json')
				readJson at: 'formatVersion')
		equals: 1.
	(GtLAtomicFile
		on: (GtLEpiceaBaseline directoryIn: aSessionDirectory) / 'vm-2.json')
		writeJson: (OrderedDictionary new
				at: 'formatVersion' put: 2;
				at: 'vmSessionId' put: 'vm-2';
				at: 'heads' put: #('store@7');
				yourself).
	(GtLEpiceaBaseline directoryIn: aSessionDirectory) / 'vm-3.json'
		writeStreamDo: [ :aStream | aStream nextPutAll: '{"vmSessionId": ' ].
	theBaselines := GtLEpiceaBaseline allIn: aSessionDirectory.
	self
		assert: (theBaselines collect: [ :each | each vmSessionId ]) asArray
		equals: #('vm-1').
	self
		assert: (GtLEpiceaBaseline problemsIn: aSessionDirectory) asSortedCollection asArray
		equals: #('vm-2.json is left out: baseline format 2 is newer than 1: read-only' 'vm-3.json is left out: unreadable').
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
	aRecord := (GtLAtomicFile on: aSent recordFile) readJson.
	self assert: (aRecord at: 'formatVersion') equals: 1.
	aRecord at: 'carriedBy' put: 'a newer workbench'.
	(GtLAtomicFile on: aSent recordFile) writeJson: aRecord.
	aSent
		record: (GtLEpiceaChangesFile
				on: aSessionDirectory / 'changes' / 'unsaved-1.ombu')
		changes: 1
		at: (DateAndTime fromString: '2026-12-09T11:00:00+01:00').
	aRecord := (GtLAtomicFile on: aSent recordFile) readJson.
	self assert: (aRecord at: 'carriedBy') equals: 'a newer workbench'.
	self assert: (aRecord at: 'files') size equals: 2.
	GtLFileFormatExamples new rewrite: aSent recordFile asFormat: 2.
	self assert: aSent entries size equals: 2.
	self
		assert: aSent readProblem
		equals: 'sent.json format 2 is newer than 1: read-only: changes are not carried or kept'.
	anError := [ aSent forget: aFile.
		nil ] on: Error do: [ :each | each ].
	self assert: anError messageText equals: aSent readProblem.
	self
		assert: ((GtLAtomicFile on: aSent recordFile) readJson at: 'files') size
		equals: 2.
	^ aSent
]

{ #category : 'examples' }
GtLAgentImageFileFormatExamples >> statusOfANewerAgentImagePackageIsReadLeniently [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 startup-status.json names the protocol of the agent-image package that wrote it and the session.json format its code reads; a status of a newer protocol is read, with a problem that says so'>
	| aStatus aWritten aNewer |
	aStatus := GtLImageStatus new
			state: #ready;
			yourself.
	aWritten := aStatus asDictionary.
	self
		assert: (aWritten at: 'protocolVersion')
		equals: GtLImageStatus protocolVersion.
	self
		assert: (aWritten at: 'descriptorFormat')
		equals: GtLWorkSessionDescriptor currentFormatVersion.
	self
		assert: ((GtLImageStatus fromDictionary: aWritten)
				readsDescriptorFormat: GtLWorkSessionDescriptor currentFormatVersion).
	self assert: (GtLImageStatus fromDictionary: aWritten) problems isEmpty.
	aNewer := GtLImageStatus
			fromDictionary: (aWritten copy
					at: 'protocolVersion' put: GtLImageStatus protocolVersion + 1;
					at: 'lateKey' put: 'kept';
					yourself).
	self assert: aNewer state equals: #ready.
	self assert: (aNewer problems first includesSubstring: 'newer agent-image package').
	self assert: (aNewer asDictionary at: 'lateKey') equals: 'kept'.
	self
		assert: ((GtLImageStatus
				fromDictionary: (aWritten copy
						removeKey: 'descriptorFormat';
						yourself))
				readsDescriptorFormat: GtLWorkSessionDescriptor currentFormatVersion) not.
	^ aNewer
]
