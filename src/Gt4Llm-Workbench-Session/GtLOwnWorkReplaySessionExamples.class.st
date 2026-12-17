"
I am the examples of the image side of the session's own work, on a memory file system and an in-memory Epicea log: an ombu file written and read back, the files recorded in changes/sent.json replayed once with a per-entry report, and the Epicea baseline every start records.
"
Class {
	#name : 'GtLOwnWorkReplaySessionExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Session-Examples',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLOwnWorkReplaySessionExamples >> anEntryThatCannotBeCheckedIsAFailedRow [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.1 the replay never aborts a file on one entry; an entry whose change cannot even be checked is a failed row, and the entries after it are still applied'>
	| anImageLog theEntries aReport |
	anImageLog := GtLFakeEpiceaLogAccess new.
	theEntries := {OmEntry content: Object new}
			, self epiceaLogWithThreeChanges log entries asArray.
	aReport := GtLChangesApplyReport apply: theEntries with: anImageLog.
	self assert: aReport rows size equals: theEntries size.
	self assert: (aReport rows first at: 'state') equals: 'failed'.
	self
		assert: (aReport rows allButFirst allSatisfy: [ :each | (each at: 'state') = 'applied' ]).
	self assert: anImageLog applied size equals: theEntries size - 1.
	^ aReport
]

{ #category : 'examples' }
GtLOwnWorkReplaySessionExamples >> changeOfAMissingClassIsSkipped [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.4 a change of a class the image lacks is reported as skipped with the reason, never as applied (EpApplyVisitor does nothing for it; live: 5 such methods were reported applied)'>
	| anImageLog aReport aRow |
	anImageLog := GtLFakeEpiceaLogAccess new
			missingBehaviorNames: #(#GtLChangesApplyReport);
			yourself.
	aReport := GtLChangesApplyReport
			apply: self epiceaLogWithThreeChanges log entries
			with: anImageLog.
	aRow := aReport rows first.
	self
		assert: (aRow at: 'change')
		equals: 'an EpMethodAddition(GtLChangesApplyReport>>summary)'.
	self assert: (aRow at: 'state') equals: 'skipped'.
	self
		assert: (aRow at: 'error')
		equals: 'GtLChangesApplyReport is not in this image'.
	self
		assert: (anImageLog applied noneSatisfy: [ :each | each class = EpMethodAddition ]).
	self assert: (aReport summary endsWith: ', 1 skipped').
	^ aReport
]

{ #category : 'fixtures' }
GtLOwnWorkReplaySessionExamples >> epiceaLogWithThreeChanges [
	"A method addition, a class removal and a class rename, in a log in memory: nothing is applied to this image."

	| anAccess |
	anAccess := GtLFakeEpiceaLogAccess new.
	anAccess add: (EpMethodAddition method: GtLChangesApplyReport >> #summary).
	anAccess add: (EpClassRemoval class: GtLFakeSessionImageEnvironment).
	anAccess
		add: (EpBehaviorNameChange
				oldName: #GtLOldApplyReport
				newName: #GtLChangesApplyReport
				class: GtLChangesApplyReport).
	^ anAccess
]

{ #category : 'examples' }
GtLOwnWorkReplaySessionExamples >> failedChangeIsInTheReport [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.4 a change that fails to apply is listed with its error in the report; the other changes are applied and the startup is ready'>
	| aDirectory anImageLog aRun aReport |
	aDirectory := self
			sessionDirectoryReplaying: self epiceaLogWithThreeChanges log entries.
	anImageLog := GtLFakeEpiceaLogAccess new
			failOnSelectors: #(#summary);
			yourself.
	aRun := GtLWorkbenchSessionExamples new
			startupRunOn: aDirectory
			environment: (GtLFakeSessionImageEnvironment new
					epiceaLogAccess: anImageLog;
					yourself).
	aRun runOnce.
	self assert: (GtLImageStatus readFromDirectory: aDirectory) isReady.
	aReport := (GtLEpiceaChangesFile on: aDirectory / 'changes' / 'unsaved-1.ombu')
			report.
	self assert: aReport summary equals: '2 applied, 1 failed'.
	self
		assert: (aReport failures first at: 'error')
		equals: 'cannot apply an EpMethodAddition(GtLChangesApplyReport>>summary)'.
	^ aReport
]

{ #category : 'examples' }
GtLOwnWorkReplaySessionExamples >> ombuWrittenAndReadBackWithARemovalAndARename [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.1 changes written with OmFileStore to changes/<name>.ombu and read back with EpLog fromFile: in order, a removal and a rename included'>
	| aFile theEntries |
	aFile := GtLEpiceaChangesFile
			on: FileSystem memory / 'sessions' / 'fix-a1b2' / 'changes' / 'unsaved-1.ombu'.
	aFile write: self epiceaLogWithThreeChanges log entries.
	self assert: aFile file exists.
	theEntries := aFile entries.
	self
		assert: (theEntries collect: [ :each | each content class ]) asArray
		equals: {EpMethodAddition.
				EpClassRemoval.
				EpBehaviorNameChange}.
	self
		assert: theEntries second content behaviorAffectedName
		equals: #GtLFakeSessionImageEnvironment.
	self assert: theEntries third content oldName equals: #GtLOldApplyReport.
	self assert: theEntries third content newName equals: #GtLChangesApplyReport.
	self assert: aFile isApplied not.
	^ aFile
]

{ #category : 'examples' }
GtLOwnWorkReplaySessionExamples >> sentChangesAreNotAppliedTwiceAfterASavedStop [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.1 agent-workbench/client-10.4 agent-workbench/rule-13 an image saved at its stop holds the sent files it applied, so its next start skips them; a file changed or added later is applied; a killed image holds nothing it applied after its last save and applies the files again'>
	| theSent aDirectory aSavedImage aFirst aSecond aFile aChangedRun aKilledRun |
	theSent := self epiceaLogWithThreeChanges log entries.
	aDirectory := self sessionDirectoryReplaying: theSent.
	aFile := GtLEpiceaChangesFile on: aDirectory / 'changes' / 'unsaved-1.ombu'.
	aSavedImage := GtLHeldChanges new.
	aFirst := self
			startupRunOn: aDirectory
			held: aSavedImage
			vmSession: 'vm-session-1'.
	self assert: aFirst imageEnvironment epiceaLogAccess applied size equals: 3.
	self assert: (aSavedImage holds: aFile).
	aSecond := self
			startupRunOn: aDirectory
			held: aSavedImage
			vmSession: 'vm-session-2'.
	self assert: aSecond imageEnvironment epiceaLogAccess applied isEmpty.
	self assert: (aFile reportFileIn: 'vm-session-2') exists not.
	self
		assert: (aSecond logLines
				anySatisfy: [ :each | each endsWith: 'held by the saved image: unsaved-1.ombu' ]).
	aFile write: theSent allButLast.
	aChangedRun := self
			startupRunOn: aDirectory
			held: aSavedImage
			vmSession: 'vm-session-3'.
	self
		assert: aChangedRun imageEnvironment epiceaLogAccess applied size
		equals: 2.
	aKilledRun := self
			startupRunOn: aDirectory
			held: GtLHeldChanges new
			vmSession: 'vm-session-4'.
	self assert: aKilledRun imageEnvironment epiceaLogAccess applied size equals: 2.
	self
		assert: ((GtLEpiceaBaseline allIn: aDirectory) collect: [ :each | each vmSessionId ])
				asArray
		equals: #('vm-session-1' 'vm-session-2' 'vm-session-3' 'vm-session-4').
	^ aSavedImage
]

{ #category : 'examples' }
GtLOwnWorkReplaySessionExamples >> sentChangesReplayedAtEveryStart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.1 agent-workbench/rule-13 an image that holds none of the recorded files (killed, or quit without saving) replays every recorded file at every start (a fresh image log in each VM session), in the order of changes/sent.json, with a report per VM session, and records the Epicea baseline of each VM session'>
	| aSent theSent aDirectory aFirstLog aRun aStatus aSecondLog aSecondRun aFile theBaselines |
	aSent := self epiceaLogWithThreeChanges.
	theSent := aSent log entries.
	aDirectory := self sessionDirectoryReplaying: theSent.
	(GtLEpiceaChangesFile on: aDirectory / 'changes' / 'stray.ombu') write: theSent.
	aFirstLog := GtLFakeEpiceaLogAccess new.
	aRun := GtLWorkbenchSessionExamples new
			startupRunOn: aDirectory
			environment: (GtLFakeSessionImageEnvironment new
					epiceaLogAccess: aFirstLog;
					yourself).
	aRun vmSessionId: 'vm-session-1'.
	aRun runOnce.
	aStatus := GtLImageStatus readFromDirectory: aDirectory.
	self assert: aStatus isReady.
	self assert: aFirstLog applied size equals: 3.
	aFile := GtLEpiceaChangesFile on: aDirectory / 'changes' / 'unsaved-1.ombu'.
	self assert: (aFile reportFileIn: 'vm-session-1') exists.
	self
		assert: (aFile report rows collect: [ :each | each at: 'state' ]) asArray
		equals: #('applied' 'applied' 'applied').
	self
		assert: (GtLEpiceaBaseline allIn: aDirectory) first head
		equals: (GtLEpiceaLogAccess stringFromReference: aFirstLog headReference).
	aSecondLog := GtLFakeEpiceaLogAccess new.
	aSecondRun := GtLWorkbenchSessionExamples new
			startupRunOn: aDirectory
			environment: (GtLFakeSessionImageEnvironment new
					epiceaLogAccess: aSecondLog;
					yourself).
	aSecondRun vmSessionId: 'vm-session-2'.
	aSecondRun runOnce.
	self assert: (GtLImageStatus readFromDirectory: aDirectory) isReady.
	self assert: aSecondLog applied size equals: 3.
	self assert: (aFile reportFileIn: 'vm-session-2') exists.
	self
		assert: (GtLEpiceaChangesFile on: aDirectory / 'changes' / 'stray.ombu') isApplied not.
	theBaselines := GtLEpiceaBaseline allIn: aDirectory.
	self
		assert: (theBaselines collect: [ :each | each vmSessionId ]) asArray
		equals: #('vm-session-1' 'vm-session-2').
	^ theBaselines
]

{ #category : 'fixtures' }
GtLOwnWorkReplaySessionExamples >> sessionDirectoryReplaying: theEntries [
	"A session folder whose spec replays the recorded files, with theEntries kept as changes/unsaved-1.ombu, as a quit without saving keeps them, and recorded in changes/sent.json."

	| aDirectory aDescriptor aFile |
	aDirectory := (GtLWorkbenchSessionExamples new sessionsDirectory / 'sent-a1b2')
			ensureCreateDirectory.
	aDescriptor := GtLWorkbenchSessionExamples new descriptor.
	aDescriptor spec startupSteps add: GtLApplySentChangesStep new.
	(GtLAtomicFile on: aDirectory / GtLWorkSessionDescriptor fileName)
		writeJson: aDescriptor asDictionary.
	aFile := GtLEpiceaChangesFile on: aDirectory / 'changes' / 'unsaved-1.ombu'.
	aFile write: theEntries.
	(GtLSentChanges in: aDirectory)
		record: aFile
		changes: theEntries size
		at: DateAndTime now.
	^ aDirectory
]

{ #category : 'examples' }
GtLOwnWorkReplaySessionExamples >> startupRunOn: aDirectory held: aHeldChanges vmSession: anId [
	| aRun |
	aRun := GtLWorkbenchSessionExamples new
			startupRunOn: aDirectory
			environment: (GtLFakeSessionImageEnvironment new
					epiceaLogAccess: GtLFakeEpiceaLogAccess new;
					heldChanges: aHeldChanges;
					yourself).
	aRun vmSessionId: anId.
	aRun runOnce.
	self assert: (GtLImageStatus readFromDirectory: aDirectory) isReady.
	^ aRun
]

{ #category : 'examples' }
GtLOwnWorkReplaySessionExamples >> startupWithoutSentChangesRecordsTheOwnWorkBaseline [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.1 live check: also without the replay step, every start records the Epicea baseline of its VM session, where the session''s own work begins'>
	| aDirectory aLog aRun theBaselines |
	aDirectory := GtLWorkbenchSessionExamples new descriptorDirectory.
	self
		assert: ((GtLWorkSessionDescriptor readFromDirectory: aDirectory) spec startupSteps
				noneSatisfy: [ :each | each appliesSentChanges ]).
	aLog := self epiceaLogWithThreeChanges.
	aRun := GtLWorkbenchSessionExamples new
			startupRunOn: aDirectory
			environment: (GtLFakeSessionImageEnvironment new
					epiceaLogAccess: aLog;
					yourself).
	aRun runOnce.
	self assert: (GtLImageStatus readFromDirectory: aDirectory) isReady.
	theBaselines := GtLEpiceaBaseline allIn: aDirectory.
	self
		assert: (theBaselines collect: [ :each | each vmSessionId ]) asArray
		equals: #('vm-session-1').
	self
		assert: theBaselines first head
		equals: (GtLEpiceaLogAccess stringFromReference: aLog headReference).
	^ theBaselines
]

{ #category : 'examples' }
GtLOwnWorkReplaySessionExamples >> startupWithoutSentChangesUsesTheDefaultImageEnvironment [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.1 live check: a real startup run has no image environment set; recording the Epicea baseline uses its default image environment (the image''s own Epicea log) and never fails the startup'>
	| aDescriptor aDirectory aRun |
	aDescriptor := GtLWorkbenchSessionExamples new descriptor.
	aDescriptor spec startupSteps removeAll.
	aDirectory := (FileSystem memory / 'sessions' / 'no-steps')
			ensureCreateDirectory.
	(GtLAtomicFile on: aDirectory / GtLWorkSessionDescriptor fileName)
		writeJson: aDescriptor asDictionary.
	aRun := GtLWorkbenchSessionExamples new
			startupRunOn: aDirectory
			environment: nil.
	aRun runOnce.
	self assert: aRun imageEnvironment class equals: GtLSessionImageEnvironment.
	self assert: (GtLImageStatus readFromDirectory: aDirectory) isReady.
	self assert: (GtLEpiceaBaseline allIn: aDirectory) size equals: 1.
	^ aRun
]
