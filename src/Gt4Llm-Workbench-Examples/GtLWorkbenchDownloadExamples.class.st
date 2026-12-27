"
I test the download of a GT release into the workbench's release cache, as Create runs it for a release image source.

The download is the generic one of Gt4Llm-Operations-Images, verified against the checksum published beside the asset and done once at a time under a lock beside the file ({{gtClass:GtLReleaseImageSource}} plans it). The examples create work sessions from the release profile on a memory workbench whose fake processes service downloads with {{gtClass:GtLFakeDownloadProgram}}, and cover:
- a download gets its name in the cache only once its checksum is verified, and its lock goes with it ({{gtMethod:GtLWorkbenchDownloadExamples>>#verifiedDownloadGetsItsName}})
- a checksum mismatch leaves no file ({{gtMethod:GtLWorkbenchDownloadExamples>>#checksumMismatchLeavesNoFile}})
- a checksum that is not published is a warning, and a second Create reuses the file
- a cancel leaves no part file, and a cancel while verifying stays a cancel ({{gtMethod:GtLWorkbenchDownloadExamples>>#aCancelledDownloadLeavesNoPartFile}})
- the lock is waited for while its owner lives, and taken over once its process is gone ({{gtMethod:GtLWorkbenchDownloadExamples>>#staleDownloadLockIsTakenOver}})

{{gtExample:GtLWorkbenchDownloadExamples>>#aChecksumThatIsNotPublishedIsAWarning|codeExpanded=false|previewExpanded=true|previewShow=#gtStepsFor:|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchDownloadExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Image',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Image'
}

{ #category : 'examples' }
GtLWorkbenchDownloadExamples >> aCancelledDownloadLeavesNoPartFile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-15 agent-workbench/client-3.8 a download cancelled once its part file was written leaves neither the part file nor the lock: the release cache holds only the published checksum'>
	| aWorkbench anOperation aZip |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench environment host processes downloadProgram
		checksumBehavior: #cancelledInTheDownload.
	anOperation := self releaseCreateIn: aWorkbench.
	self assert: anOperation summary equals: 'Create cancelled'.
	aZip := self zipIn: aWorkbench.
	self
		assert: (aZip parent children collect: [ :each | each basename ]) asArray
		equals: {aZip basename , '.sha256'}.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchDownloadExamples >> aChecksumThatIsNotPublishedIsAWarning [
	<gtExample>
	<return: #GtLWorkSessionOperation>
	<gtLRequirement: 'agent-workbench/rule-15 a release whose checksum is not published is downloaded with a warning, and the cache reuses it'>
	| aWorkbench anOperation aStep aSecond |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench environment host processes downloadProgram
		checksumBehavior: #missing.
	anOperation := self releaseCreateIn: aWorkbench.
	self assert: anOperation isDone description: [ anOperation summary ].
	aStep := anOperation steps
			detect: [ :each | each label beginsWith: 'Download' ].
	self assert: aStep message equals: 'not verified: no checksum was published'.
	self assert: (self zipIn: aWorkbench) exists.
	aSecond := self releaseCreateIn: aWorkbench.
	self
		assert: (aSecond steps detect: [ :each | each label beginsWith: 'Download' ]) state
		equals: #skipped.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchDownloadExamples >> cancelWhileVerifyingIsACancelNotAWarning [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.8 agent-workbench/rule-15 GtLOperationCancelled is an Error; a checksum that is not published is a warning, a cancel while its checksum is fetched cancels the operation'>
	| aWorkbench anOperation aStep |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench environment host processes downloadProgram
		checksumBehavior: #cancelled.
	anOperation := self releaseCreateIn: aWorkbench.
	self assert: anOperation summary equals: 'Create cancelled'.
	aStep := anOperation steps
			detect: [ :each | each label beginsWith: 'Download' ].
	self
		assert: ((aStep message ifNil: [ '' ]) asString includesSubstring: 'warning') not.
	self assert: (self zipIn: aWorkbench) exists not.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchDownloadExamples >> checksumMismatchLeavesNoFile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-15 agent-workbench/request-1.11 the download is verified as its part file and only then renamed; a mismatch deletes the part file and nothing ever had the final name'>
	| aWorkbench aZip anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench environment host processes downloadProgram checksumBehavior: #wrong.
	anOperation := self releaseCreateIn: aWorkbench.
	self assert: anOperation isFailed.
	self
		assert: (anOperation reason endsWith: 'the download does not have the expected sha256').
	aZip := self zipIn: aWorkbench.
	self
		assert: aZip parent children asArray
		equals: {aZip parent / (aZip basename , '.sha256')}.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchDownloadExamples >> downloadLockOfTheLeaseHolderIsWaitedFor [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-15 agent-workbench/rule-12 a second create waits while another download of the release holds its lock, and never downloads the file a second time'>
	| aWorkbench aZip anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aWorkbench lease acquire.
	aZip := self zipIn: aWorkbench.
	aZip parent ensureCreateDirectory.
	(GtLOwnedLock on: aZip parent / (aZip basename , '.lock'))
		createWith: (OrderedDictionary new
				at: 'holderId' put: aWorkbench lease holderId;
				at: 'token' put: 'the other create';
				yourself).
	anOperation := self releaseCreateIn: aWorkbench.
	self assert: anOperation isFailed.
	self assert: (anOperation reason includesSubstring: 'did not finish').
	self assert: aWorkbench environment host processes downloadProgram urls isEmpty.
	self assert: (aZip parent / (aZip basename , '.lock')) exists.
	^ anOperation
]

{ #category : 'fixtures' }
GtLWorkbenchDownloadExamples >> releaseCreateIn: aWorkbench [
	^ aWorkbench
		create: ((GtLWorkSessionRequest
				workbench: aWorkbench
				profile: GtLWorkbenchProfile releaseWithClaudeInTerminal)
				title: 'Download';
				yourself)
]

{ #category : 'examples' }
GtLWorkbenchDownloadExamples >> staleDownloadLockIsTakenOver [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-15 agent-workbench/rule-10 the download lock names the VM and the process that downloads; a lock whose process is gone (a workbench image that died) is stale and taken over'>
	| aWorkbench aZip anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aWorkbench lease acquire.
	aZip := self zipIn: aWorkbench.
	aZip parent ensureCreateDirectory.
	(GtLOwnedLock on: aZip parent / (aZip basename , '.lock'))
		createWith: (OrderedDictionary new
				at: 'vmSessionId' put: 'a workbench image that died';
				at: 'pid' put: 999999;
				at: 'startTime' put: 'Wed Dec  2 10:00:00 2026';
				at: 'token' put: 'x';
				yourself).
	anOperation := self releaseCreateIn: aWorkbench.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aZip exists.
	self assert: (aZip parent / (aZip basename , '.lock')) exists not.
	self
		assert: aWorkbench environment host processes downloadProgram urls size
		equals: 2.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchDownloadExamples >> verifiedDownloadGetsItsName [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-15 a shared download gets its final name only after its checksum is verified, and its lock goes with the download'>
	| aWorkbench aZip anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anOperation := self releaseCreateIn: aWorkbench.
	self assert: anOperation isDone description: [ anOperation summary ].
	aZip := self zipIn: aWorkbench.
	self
		assert: (aZip parent children collect: [ :each | each basename ]) asSortedCollection
				asArray
		equals: {aZip basename.
				aZip basename , '.sha256'}.
	self
		assert: (aZip parent / (aZip basename , '.sha256')) contents
		equals: (SHA256 hashMessage: aZip contents asByteArray) hex , '  ' , aZip basename.
	^ anOperation
]

{ #category : 'fixtures' }
GtLWorkbenchDownloadExamples >> zipIn: aWorkbench [
	^ (GtLReleaseImageSource tag: 'v1.1.721') cachedZipIn: aWorkbench
]
