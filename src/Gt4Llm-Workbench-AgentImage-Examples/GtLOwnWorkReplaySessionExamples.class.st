"
I test how an agent image replays the session's own work that the workbench image kept in changes files, and where the next own work begins.

The examples run on a memory file system with an Epicea log in memory ({{gtClass:GtLFakeEpiceaLogAccess}}), so nothing is applied to this image; the startups are real startups of a session folder ({{gtMethod:GtLAgentImagePackageExamples>>#agentImageStartupOn:environment:}}) with a fake image environment ({{gtClass:GtLFakeAgentImageEnvironment}}). They cover:
- a changes file written and read back in order, a class removal and a rename included ({{gtMethod:GtLOwnWorkReplaySessionExamples>>#ombuWrittenAndReadBackWithARemovalAndARename}})
- the replay of the files listed in changes/sent.json at every start, in their order, with a report per VM session; a file not listed is never applied ({{gtMethod:GtLOwnWorkReplaySessionExamples>>#sentChangesReplayedAtEveryStart}})
- no double apply: an image saved at its stop does not apply what it holds again, while a changed file, or everything after a kill, is applied again ({{gtMethod:GtLOwnWorkReplaySessionExamples>>#sentChangesAreNotAppliedTwiceAfterASavedStop}})
- the report: a failing change is a failed row and the start is still ready, a change of a class the image lacks is skipped with its reason, and an entry that cannot be checked does not stop the others
- the Epicea baseline every start records, also without the replay step and with the image's own Epicea log, and the note of a start that cannot record one, with the replay step or without it ({{gtMethod:GtLOwnWorkReplaySessionExamples>>#startupWithoutTheReplayStepSaysThatItRecordedNoBaseline}})

{{gtExample:GtLOwnWorkReplaySessionExamples>>#failedChangeIsInTheReport|codeExpanded=false|previewExpanded=true}}

{{gtExample:GtLOwnWorkReplaySessionExamples>>#sentChangesAreNotAppliedTwiceAfterASavedStop|codeExpanded=false|previewExpanded=true}}
"
Class {
	#name : 'GtLOwnWorkReplaySessionExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-AgentImage-Examples-OwnWork',
	#package : 'Gt4Llm-Workbench-AgentImage-Examples',
	#tag : 'OwnWork'
}

{ #category : 'examples' }
GtLOwnWorkReplaySessionExamples >> agentImageStartupOn: aDirectory held: aHeldChanges vmSession: anId [
	| aRun |
	aRun := GtLAgentImagePackageExamples new
			agentImageStartupOn: aDirectory
			environment: (GtLFakeAgentImageEnvironment new
					epiceaLogAccess: GtLFakeEpiceaLogAccess new;
					heldChanges: aHeldChanges;
					yourself).
	aRun vmSessionId: anId.
	aRun runOnce.
	self assert: (GtLStartupStatus readFromDirectory: aDirectory) isReady.
	^ aRun
]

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
	anAccess add: (EpClassRemoval class: GtLFakeAgentImageEnvironment).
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
	aRun := GtLAgentImagePackageExamples new
			agentImageStartupOn: aDirectory
			environment: (GtLFakeAgentImageEnvironment new
					epiceaLogAccess: anImageLog;
					yourself).
	aRun runOnce.
	self assert: (GtLStartupStatus readFromDirectory: aDirectory) isReady.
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
		equals: #GtLFakeAgentImageEnvironment.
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
			agentImageStartupOn: aDirectory
			held: aSavedImage
			vmSession: 'vm-session-1'.
	self assert: aFirst imageEnvironment epiceaLogAccess applied size equals: 3.
	self assert: (aSavedImage holds: aFile).
	aSecond := self
			agentImageStartupOn: aDirectory
			held: aSavedImage
			vmSession: 'vm-session-2'.
	self assert: aSecond imageEnvironment epiceaLogAccess applied isEmpty.
	self assert: (aFile reportFileIn: 'vm-session-2') exists not.
	self
		assert: (aSecond logLines
				anySatisfy: [ :each | each endsWith: 'held by the saved image: unsaved-1.ombu' ]).
	aFile write: theSent allButLast.
	aChangedRun := self
			agentImageStartupOn: aDirectory
			held: aSavedImage
			vmSession: 'vm-session-3'.
	self
		assert: aChangedRun imageEnvironment epiceaLogAccess applied size
		equals: 2.
	aKilledRun := self
			agentImageStartupOn: aDirectory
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
	aRun := GtLAgentImagePackageExamples new
			agentImageStartupOn: aDirectory
			environment: (GtLFakeAgentImageEnvironment new
					epiceaLogAccess: aFirstLog;
					yourself).
	aRun vmSessionId: 'vm-session-1'.
	aRun runOnce.
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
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
	aSecondRun := GtLAgentImagePackageExamples new
			agentImageStartupOn: aDirectory
			environment: (GtLFakeAgentImageEnvironment new
					epiceaLogAccess: aSecondLog;
					yourself).
	aSecondRun vmSessionId: 'vm-session-2'.
	aSecondRun runOnce.
	self assert: (GtLStartupStatus readFromDirectory: aDirectory) isReady.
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
	aDirectory := (GtLAgentImagePackageExamples new sessionsDirectory / 'sent-a1b2')
			ensureCreateDirectory.
	aDescriptor := GtLAgentImagePackageExamples new descriptor.
	aDescriptor spec startupSteps add: GtLApplySentChangesAction new.
	GtLCanonicalJson
		write: aDescriptor asDictionary
		toFile: aDirectory / GtLWorkSessionDescriptor fileName.
	aFile := GtLEpiceaChangesFile on: aDirectory / 'changes' / 'unsaved-1.ombu'.
	aFile write: theEntries.
	(GtLSentChanges in: aDirectory)
		record: aFile
		changes: theEntries size
		at: DateAndTime now.
	^ aDirectory
]

{ #category : 'examples' }
GtLOwnWorkReplaySessionExamples >> startupWithoutAnEpiceaLogSaysThatItRecordedNoBaseline [
	"An image without an Epicea log has no head to record: the start is still ready, and the replay step's row in the startup status and the startup's log say that this VM session has no baseline."

	<gtExample>
	<return: #GtLAgentImageStartup>
	<gtLRequirement: 'agent-workbench/client-10.1 a start whose Epicea baseline cannot be recorded is still ready, and its startup status and log say so'>
	| aDirectory aRun aStatus aRow |
	aDirectory := self sessionDirectoryReplaying: #().
	aRun := GtLAgentImagePackageExamples new
			agentImageStartupOn: aDirectory
			environment: (GtLFakeAgentImageEnvironment new
					epiceaLogAccess: (GtLFakeEpiceaLogAccess new
							beOff;
							yourself);
					yourself).
	aRun vmSessionId: 'vm-session-1'.
	aRun runOnce.
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
	self assert: aStatus isReady.
	self assert: (GtLEpiceaBaseline allIn: aDirectory) isEmpty.
	aRow := aStatus steps
			detect: [ :each | (each at: 'label') = GtLApplySentChangesAction new label ].
	self
		assert: (aRow at: 'message')
		equals: 'no Epicea baseline recorded for VM session vm-session-1: the image keeps no Epicea log; the own work of this VM session is read without one'.
	self
		assert: (aRun logLines
				anySatisfy: [ :each | each endsWith: (aRow at: 'message') ]).
	^ aRun
]

{ #category : 'examples' }
GtLOwnWorkReplaySessionExamples >> startupWithoutSentChangesRecordsTheOwnWorkBaseline [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.1 live check: also without the replay step, every start records the Epicea baseline of its VM session, where the session''s own work begins'>
	| aDirectory aLog aRun theBaselines |
	aDirectory := GtLAgentImagePackageExamples new descriptorDirectory.
	self
		assert: ((GtLWorkSessionDescriptor readFromDirectory: aDirectory) spec startupSteps
				noneSatisfy: [ :each | each appliesSentChanges ]).
	aLog := self epiceaLogWithThreeChanges.
	aRun := GtLAgentImagePackageExamples new
			agentImageStartupOn: aDirectory
			environment: (GtLFakeAgentImageEnvironment new
					epiceaLogAccess: aLog;
					yourself).
	aRun runOnce.
	self assert: (GtLStartupStatus readFromDirectory: aDirectory) isReady.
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
	<gtLRequirement: 'agent-workbench/client-10.1 live check: a real startup has no image environment set; recording the Epicea baseline uses its default image environment (the image''s own Epicea log) and never fails the startup'>
	| aDescriptor aDirectory aRun |
	aDescriptor := GtLAgentImagePackageExamples new descriptor.
	aDescriptor spec startupSteps removeAll.
	aDirectory := (FileSystem memory / 'sessions' / 'no-steps')
			ensureCreateDirectory.
	GtLCanonicalJson
		write: aDescriptor asDictionary
		toFile: aDirectory / GtLWorkSessionDescriptor fileName.
	aRun := GtLAgentImagePackageExamples new
			agentImageStartupOn: aDirectory
			environment: nil.
	aRun runOnce.
	self assert: aRun imageEnvironment class equals: GtLAgentImageEnvironment.
	self assert: (GtLStartupStatus readFromDirectory: aDirectory) isReady.
	self assert: (GtLEpiceaBaseline allIn: aDirectory) size equals: 1.
	^ aRun
]

{ #category : 'examples' }
GtLOwnWorkReplaySessionExamples >> startupWithoutTheReplayStepSaysThatItRecordedNoBaseline [
	"Without the replay step the startup records the baseline itself, before its steps run: on an image without an Epicea log the start is still ready, and a row of its own, the first of the startup status, says that this VM session has no baseline."

	<gtExample>
	<return: #GtLStartupStatus>
	<gtLRequirement: 'agent-workbench/client-10.1 a start without the replay step whose Epicea baseline cannot be recorded is still ready, and its startup status says so'>
	| aDirectory aRun aStatus aRow |
	aDirectory := GtLAgentImagePackageExamples new descriptorDirectory.
	self
		assert: ((GtLWorkSessionDescriptor readFromDirectory: aDirectory) spec startupSteps
				noneSatisfy: [ :each | each appliesSentChanges ]).
	aRun := GtLAgentImagePackageExamples new
			agentImageStartupOn: aDirectory
			environment: (GtLFakeAgentImageEnvironment new
					epiceaLogAccess: (GtLFakeEpiceaLogAccess new
							beOff;
							yourself);
					yourself).
	aRun vmSessionId: 'vm-session-1'.
	aRun runOnce.
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
	self assert: aStatus isReady.
	self assert: (GtLEpiceaBaseline allIn: aDirectory) isEmpty.
	aRow := aStatus steps
			detect: [ :each | (each at: 'label') = GtLAgentImageStartup baselineLabel ].
	self assert: aStatus steps first equals: aRow.
	self assert: (aRow at: 'fatal') not.
	self
		assert: (aRow at: 'message')
		equals: 'no Epicea baseline recorded for VM session vm-session-1: the image keeps no Epicea log; the own work of this VM session is read without one'.
	^ aStatus
]
