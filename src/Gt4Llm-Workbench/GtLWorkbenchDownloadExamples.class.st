"
I am the examples of the shared downloads: one owned lock per file (the lease holder inside, stale when it no longer holds the lease), the zip verified as .part before it gets its name, a mismatch that leaves nothing, and a cancel that stays a cancel.
"
Class {
	#name : 'GtLWorkbenchDownloadExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchDownloadExamples >> cancelWhileVerifyingIsACancelNotAWarning [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.8 agent-workbench/rule-15 GtLOperationCancelled is an Error; the checksum''s best-effort handler does not swallow it, so a cancel during the checksum download cancels the operation'>
	| aWorkbench anOperation aStep |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench environment downloader checksumBehavior: #cancelled.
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
	<gtLRequirement: 'agent-workbench/rule-15 agent-workbench/request-1.11 the download is verified as .part and only then renamed; a mismatch deletes the .part and nothing ever had the final name'>
	| aWorkbench aZip anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench environment downloader checksumBehavior: #wrong.
	anOperation := self releaseCreateIn: aWorkbench.
	self assert: anOperation isFailed.
	self
		assert: (anOperation failure messageText includesSubstring: 'checksum mismatch').
	aZip := self zipIn: aWorkbench.
	self assert: aZip exists not.
	self assert: (aZip parent / (aZip basename , '.part')) exists not.
	self assert: (aZip parent / (aZip basename , '.lock')) exists not.
	self
		assert: aWorkbench environment downloader visibleWhileVerified asArray
		equals: #(false).
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchDownloadExamples >> downloadLockIsSingleFlightWithoutALeaseFileAndEachOwnerHasItsOwnPart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-15 agent-workbench/rule-12 the download lock''s owner is an operation identity checked for liveness (this VM session: the download is in flight; another VM: its process), not the lease file; each owner writes its own temp file'>
	| aWorkbench aZip aDownload aFlight aLiveOwner anotherOwner aDeadVmOwner theAnswers |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aWorkbench lease currentHolder isNil.
	aZip := self zipIn: aWorkbench.
	aDownload := GtLCachedDownload url: 'https://example.invalid/a.zip' file: aZip.
	aFlight := GtLSingleFlight
			lock: aDownload lock
			in: aWorkbench
			subject: 'download of a.zip'.
	aLiveOwner := OrderedDictionary new
			at: 'holderId' put: aWorkbench lease holderId;
			at: 'vmSessionId' put: GtLSingleFlight currentVmSessionId;
			at: 'token' put: 'the running create';
			yourself.
	anotherOwner := aLiveOwner copy
			at: 'token' put: 'the second create';
			yourself.
	aDeadVmOwner := OrderedDictionary new
			at: 'holderId' put: 'a manager that died';
			at: 'vmSessionId' put: 'another VM session';
			at: 'pid' put: 999999;
			at: 'startTime' put: 'Wed Dec  2 10:00:00 2026';
			at: 'token' put: 'its create';
			yourself.
	theAnswers := OrderedCollection new.
	GtLSingleFlight
		running: 'the running create'
		during: [ theAnswers add: (aFlight isStale: aLiveOwner) ].
	theAnswers add: (aFlight isStale: aLiveOwner).
	theAnswers add: (aFlight isStale: aDeadVmOwner).
	self assert: theAnswers asArray equals: #(false true true).
	self
		assert: (aDownload partFileOf: aLiveOwner) basename
		equals: aZip basename , '.part-the running create'.
	self
		assert: (aDownload partFileOf: aLiveOwner) ~= (aDownload partFileOf: anotherOwner).
	^ theAnswers
]

{ #category : 'examples' }
GtLWorkbenchDownloadExamples >> downloadLockOfTheLeaseHolderIsWaitedFor [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-15 agent-workbench/rule-12 a second create waits while the lease holder''s other download holds the lock, and never downloads the file a second time'>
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
	self
		assert: (anOperation failure messageText includesSubstring: 'did not finish').
	self assert: aWorkbench environment downloader urls isEmpty.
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
	<gtLRequirement: 'agent-workbench/rule-15 agent-workbench/rule-10 the download lock names the lease holder that downloads; a lock whose holder no longer holds the lease (a manager that died) is stale and taken over'>
	| aWorkbench aZip anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aWorkbench lease acquire.
	aZip := self zipIn: aWorkbench.
	aZip parent ensureCreateDirectory.
	(GtLOwnedLock on: aZip parent / (aZip basename , '.lock'))
		createWith: (OrderedDictionary new
				at: 'holderId' put: 'a manager that died';
				at: 'token' put: 'x';
				yourself).
	anOperation := self releaseCreateIn: aWorkbench.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aZip exists.
	self assert: (aZip parent / (aZip basename , '.lock')) exists not.
	self assert: aWorkbench environment downloader urls size equals: 2.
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
	self assert: aZip exists.
	self assert: (aZip parent / (aZip basename , '.part')) exists not.
	self assert: (aZip parent / (aZip basename , '.lock')) exists not.
	self
		assert: aWorkbench environment downloader visibleWhileVerified asArray
		equals: #(false).
	^ anOperation
]

{ #category : 'fixtures' }
GtLWorkbenchDownloadExamples >> zipIn: aWorkbench [
	^ (GtLReleaseImageSource tag: 'v1.1.721') cachedZipIn: aWorkbench
]
