"
I am the examples of the image side of the Epicea code transfer, on a memory file system and an in-memory Epicea log: an ombu file written and read back, the entries after a reference, and sent changes applied once with a per-entry report.
"
Class {
	#name : 'GtLEpiceaTransferSessionExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Session-Examples',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLEpiceaTransferSessionExamples >> anEntryThatCannotBeCheckedIsAFailedRow [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.1 agent-workbench/client-10.2 the replay never aborts a file on one entry; an entry whose change cannot even be checked is a failed row, and the entries after it are still applied'>
	| anImageLog theEntries aReport |
	anImageLog := GtLFakeEpiceaLogAccess new.
	theEntries := { OmEntry content: Object new } , (self epiceaLogWithThreeChanges entriesAfter: nil) asArray.
	aReport := GtLChangesApplyReport apply: theEntries with: anImageLog.
	self assert: aReport rows size equals: theEntries size.
	self assert: (aReport rows first at: 'state') equals: 'failed'.
	self assert: (aReport rows allButFirst allSatisfy: [ :each | (each at: 'state') = 'applied' ]).
	self assert: anImageLog applied size equals: theEntries size - 1.
	^ aReport
]

{ #category : 'examples' }
GtLEpiceaTransferSessionExamples >> changeOfAMissingClassIsSkipped [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.2 a change of a class the image lacks is reported as skipped with the reason, never as applied (EpApplyVisitor does nothing for it; live: 5 such methods were reported applied)'>
	| anImageLog aReport aRow |
	anImageLog := GtLFakeEpiceaLogAccess new
			missingBehaviorNames: #(#GtLChangesApplyReport);
			yourself.
	aReport := GtLChangesApplyReport
			apply: (self epiceaLogWithThreeChanges entriesAfter: nil)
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

{ #category : 'examples' }
GtLEpiceaTransferSessionExamples >> entriesAfterAReference [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.12 the entries after a checkpoint (exclusive), oldest first; all of them without a checkpoint; a reference not in the log is an error'>
	| anAccess theEntries aFirst aMessage |
	anAccess := self epiceaLogWithThreeChanges.
	theEntries := anAccess entriesAfter: nil.
	self
		assert: (theEntries collect: [ :each | each content class ]) asArray
		equals: {EpMethodAddition.
				EpClassRemoval.
				EpBehaviorNameChange}.
	aFirst := anAccess log referenceTo: theEntries first.
	self
		assert: ((anAccess entriesAfter: aFirst) collect: [ :each | each content class ])
				asArray
		equals: {EpClassRemoval.
				EpBehaviorNameChange}.
	self assert: (anAccess entriesAfter: anAccess headReference) isEmpty.
	aMessage := [ anAccess
			entriesAfter: (OmReference globalName: 'elsewhere' localName: '7').
		nil ] on: Error do: [ :anError | anError messageText ].
	self assert: (aMessage includesSubstring: 'is not in the Epicea log').
	^ theEntries
]

{ #category : 'fixtures' }
GtLEpiceaTransferSessionExamples >> epiceaLogWithThreeChanges [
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
GtLEpiceaTransferSessionExamples >> failedChangeIsInTheReport [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.2 a change that fails to apply is listed with its error in the report; the other changes are applied and the startup is ready'>
	| aDirectory anImageLog aRun aReport |
	aDirectory := self
			sessionDirectorySendingChanges: (self epiceaLogWithThreeChanges entriesAfter: nil).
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
	aReport := (GtLEpiceaChangesFile on: aDirectory / 'changes' / 'start.ombu')
			report.
	self assert: aReport summary equals: '2 applied, 1 failed'.
	self
		assert: (aReport failures first at: 'error')
		equals: 'cannot apply an EpMethodAddition(GtLChangesApplyReport>>summary)'.
	^ aReport
]

{ #category : 'examples' }
GtLEpiceaTransferSessionExamples >> ombuWrittenAndReadBackWithARemovalAndARename [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.12 changes written with OmFileStore to changes/<name>.ombu and read back with EpLog fromFile: in order, a removal and a rename included'>
	| aFile theEntries |
	aFile := GtLEpiceaChangesFile
			on: FileSystem memory / 'sessions' / 'fix-a1b2' / 'changes' / 'start.ombu'.
	aFile write: (self epiceaLogWithThreeChanges entriesAfter: nil).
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
GtLEpiceaTransferSessionExamples >> sentChangesAreNotAppliedTwiceAfterASavedStop [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.1 agent-workbench/client-10.4 agent-workbench/rule-13 an image saved at its stop holds the sent files it applied, so its next start skips them; a file changed or added later is applied; a killed image holds nothing it applied after its last save and applies the files again'>
	| theSent aDirectory aSavedImage aFirst aSecond aFile aChangedRun aKilledRun |
	theSent := self epiceaLogWithThreeChanges entriesAfter: nil.
	aDirectory := self sessionDirectorySendingChanges: theSent.
	aFile := GtLEpiceaChangesFile on: aDirectory / 'changes' / 'start.ombu'.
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
				anySatisfy: [ :each | each endsWith: 'held by the saved image: start.ombu' ]).
	aFile write: theSent allButLast.
	aChangedRun := self
			startupRunOn: aDirectory
			held: aSavedImage
			vmSession: 'vm-session-3'.
	self assert: aChangedRun imageEnvironment epiceaLogAccess applied size equals: 2.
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
GtLEpiceaTransferSessionExamples >> sentChangesReplayedAtEveryStart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.12 an image that holds none of the sent files (killed, or quit without saving) replays every sent file at every start (a fresh image log in each VM session), in the order of changes/sent.json, with a report per VM session, and records the gather baseline of each VM session'>
	| aSent theSent aDirectory aFirstLog aRun aStatus aSecondLog aSecondRun aFile theBaselines |
	aSent := self epiceaLogWithThreeChanges.
	theSent := aSent entriesAfter: nil.
	aDirectory := self sessionDirectorySendingChanges: theSent.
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
	aFile := GtLEpiceaChangesFile on: aDirectory / 'changes' / 'start.ombu'.
	self assert: (aFile reportFileIn: 'vm-session-1') exists.
	self
		assert: (aFile report rows collect: [ :each | each at: 'state' ]) asArray
		equals: #('applied' 'applied' 'applied').
	self
		assert: aStatus epiceaHead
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
GtLEpiceaTransferSessionExamples >> sessionDirectorySendingChanges: theEntries [
	"A session folder whose spec applies sent changes, with theEntries sent as changes/start.ombu and recorded as sent."

	| aDirectory aDescriptor aFile |
	aDirectory := (GtLWorkbenchSessionExamples new sessionsDirectory / 'sent-a1b2')
			ensureCreateDirectory.
	aDescriptor := GtLWorkbenchSessionExamples new descriptor.
	aDescriptor spec startupSteps add: GtLApplySentChangesStep new.
	(GtLAtomicFile on: aDirectory / GtLWorkSessionDescriptor fileName)
		writeJson: aDescriptor asDictionary.
	aFile := GtLEpiceaChangesFile on: aDirectory / 'changes' / 'start.ombu'.
	aFile write: theEntries.
	(GtLSentChanges in: aDirectory)
		record: aFile
		changes: theEntries size
		at: DateAndTime now.
	^ aDirectory
]

{ #category : 'examples' }
GtLEpiceaTransferSessionExamples >> sessionPackageNeedsNoMethodOfTheManagerPackage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-27 a session image loads only the session package, so none of its methods may send a selector that only the manager package implements, or name a class of the manager package'>
	| aSession aManager theManagerSelectors theElsewhere theGaps |
	aSession := 'Gt4Llm-Workbench-Session' asPackage.
	aManager := 'Gt4Llm-Workbench' asPackage.
	theManagerSelectors := (aManager methods collect: [ :each | each selector ]) asSet.
	theElsewhere := Set new.
	SystemNavigation default
		allBehaviorsDo: [ :aBehavior | 
			aBehavior
				methodsDo: [ :each | 
					((theManagerSelectors includes: each selector) and: [ each package ~~ aManager ])
						ifTrue: [ theElsewhere add: each selector ] ] ].
	theGaps := OrderedCollection new.
	aSession methods
		do: [ :aMethod | 
			((aMethod ast allChildren select: [ :each | each isMessage ])
				collect: [ :each | each selector ]
				as: Set)
				do: [ :aSelector | 
					((theManagerSelectors includes: aSelector)
						and: [ (theElsewhere includes: aSelector) not ])
						ifTrue: [ theGaps add: aMethod printString , ' sends #' , aSelector ] ].
			(({ aMethod } , aMethod allBlocks asArray) flatCollect: [ :each | each literals ])
				do: [ :aLiteral | 
					(aLiteral isVariableBinding
						and: [ aLiteral value isClass and: [ aLiteral value package == aManager ] ])
						ifTrue: [ theGaps add: aMethod printString , ' names ' , aLiteral key ] ] ].
	self
		assert: theGaps isEmpty
		description: [ 'the session package needs the manager package: ' , (', ' join: theGaps) ].
	^ theGaps
]

{ #category : 'examples' }
GtLEpiceaTransferSessionExamples >> startupRunOn: aDirectory held: aHeldChanges vmSession: anId [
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
GtLEpiceaTransferSessionExamples >> startupWithoutSentChangesRecordsTheGatherBaseline [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.13 live check: a work session created without sent changes can be gathered: every start records the gather baseline of its VM session'>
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
GtLEpiceaTransferSessionExamples >> startupWithoutSentChangesUsesTheDefaultImageEnvironment [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.13 live check: a real startup run has no image environment set; recording the gather baseline uses its default image environment (the image''s own Epicea log) and never fails the startup'>
	| aDescriptor aDirectory aRun |
	aDescriptor := GtLWorkbenchSessionExamples new descriptor.
	aDescriptor spec startupSteps removeAll.
	aDirectory := (FileSystem memory / 'sessions' / 'no-steps')
			ensureCreateDirectory.
	(GtLAtomicFile on: aDirectory / GtLWorkSessionDescriptor fileName)
		writeJson: aDescriptor asDictionary.
	aRun := GtLWorkbenchSessionExamples new startupRunOn: aDirectory environment: nil.
	aRun runOnce.
	self assert: aRun imageEnvironment class equals: GtLSessionImageEnvironment.
	self assert: (GtLImageStatus readFromDirectory: aDirectory) isReady.
	self assert: (GtLEpiceaBaseline allIn: aDirectory) size equals: 1.
	^ aRun
]
