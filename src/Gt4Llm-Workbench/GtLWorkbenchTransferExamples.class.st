"
I am the examples of the manager's Epicea code transfer, on fake workbenches with an Epicea log in memory: checkpoints, changes sent at start once, gather with its preview and selective apply, sync to a running image, and the request's setting for the changes to send at start.
"
Class {
	#name : 'GtLWorkbenchTransferExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchTransferExamples >> allChangesSentAtStartOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.12 UD, send all Epicea changes at start: written to changes/start.ombu before the image starts and recorded in changes/sent.json, the spec replays them at every start; a later Update sends nothing new, its image replays the recorded file'>
	| aWorkbench aRequest aWorkSession aFile anUpdate |
	aWorkbench := self workbenchWithThreeChanges.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest sendAllChangesAtStart.
	self assert: aRequest validate isEmpty.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	aFile := GtLEpiceaChangesFile
			on: aWorkSession directory / 'changes' / 'start.ombu'.
	self assert: aFile entries size equals: 3.
	self
		assert: ((GtLSentChanges in: aWorkSession directory) includes: 'start.ombu').
	self assert: aWorkSession spec startupSteps first appliesSentChanges.
	self
		assert: (self messageOfStep: 'Send changes' in: aWorkSession queue history first)
		equals: '3 changes in start.ombu'.
	self
		assert: (GtLWorkSessionDescriptor readFromDirectory: aWorkSession directory) spec
				codeTransfer formChoice
		equals: #all.
	aWorkbench environment epicea
		add: (EpMethodAddition method: GtLCheckpoint >> #name).
	aWorkSession stopAgent.
	aWorkSession stopImage.
	anUpdate := aWorkSession updateImage.
	self assert: anUpdate isDone description: [ anUpdate summary ].
	self assert: aFile entries size equals: 3.
	self
		assert: (self messageOfStep: 'Send changes' in: anUpdate)
		equals: 'sent before: start.ombu, replayed at every start'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchTransferExamples >> applyGatheredChangesIsRefusedUntilAGatherGatheredChanges [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.3 agent-workbench/rule-4 Apply gathered changes is not offered before a Gather gathered changes: its gate refuses it with the reason, and the actions menu shows it disabled'>
	| aWorkSession aKind anAction |
	aWorkSession := self stoppedWorkSessionWithGatherableChanges.
	aKind := aWorkSession workbench registry kindAt: #applyGatheredChanges.
	self
		assert: (aKind refusalReasonIn: aWorkSession status)
		equals: 'nothing is gathered yet: Gather changes first'.
	anAction := aWorkSession actions
			detect: [ :each | each key = #applyGatheredChanges ].
	self assert: anAction isAllowed not.
	self assert: aWorkSession gatherChanges isDone.
	self assert: (aKind refusalReasonIn: aWorkSession status) isNil.
	^ aKind
]

{ #category : 'examples' }
GtLWorkbenchTransferExamples >> applyingGatheredChangesIsAnOperationWithProgressAndATrace [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.3 applying gathered changes into the manager is an operation of the registry: a guard, then the selected changes applied one by one with the step''s progress and trace, the report as its result; without gathered changes its gate refuses it and nothing is applied'>
	| aWorkSession aPreview anApply anApplyStep aWithout |
	aWorkSession := self stoppedWorkSessionWithGatherableChanges.
	aWithout := aWorkSession submitOperation: #applyGatheredChanges.
	self assert: aWithout isRefused.
	self
		assert: aWithout refusalReason
		equals: 'nothing is gathered yet: Gather changes first'.
	aPreview := aWorkSession gatherChanges result.
	aPreview deselect: aPreview entries second.
	anApply := aPreview applyAsOperation.
	self assert: anApply isDone description: [ anApply summary ].
	self assert: anApply kindKey equals: #applyGatheredChanges.
	self assert: anApply label equals: 'Apply gathered changes'.
	self
		assert: (anApply steps collect: [ :each | each label ]) asArray
		equals: #('Check the selected changes' 'Apply the selected changes to the manager image').
	anApplyStep := anApply steps last.
	self assert: anApplyStep progressText equals: '2 / 2 changes'.
	self assert: anApplyStep record startedAt notNil.
	self assert: anApply result summary equals: '2 applied, 0 failed'.
	self
		assert: (aWorkSession environment epicea applied collect: [ :each | each class ])
				asArray
		equals: {EpMethodAddition.
				EpBehaviorNameChange}.
	^ anApply
]

{ #category : 'examples' }
GtLWorkbenchTransferExamples >> changesAfterACheckpointSentAtStart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.12 UD: send at start the changes after a checkpoint, chosen by its name as the launch tool and the form give it; an unknown checkpoint is refused with the reason'>
	| aWorkbench aRequest aWorkSession aMessage |
	aWorkbench := self workbenchWithThreeChanges.
	aWorkbench checkpoints
		add: (GtLCheckpoint
				named: 'After the first change'
				at: aWorkbench environment now
				reference: (self referenceToFirstChangeOf: aWorkbench)).
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest sendChangesAtStart: 'After the first change'.
	self assert: aRequest draftSpec codeTransfer formChoice equals: #afterCheckpoint.
	self
		assert: aRequest draftSpec codeTransfer formText
		equals: 'After the first change'.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	self
		assert: ((GtLEpiceaChangesFile on: aWorkSession directory / 'changes' / 'start.ombu')
				entries collect: [ :each | each content class ]) asArray
		equals: {EpClassRemoval.
				EpBehaviorNameChange}.
	aMessage := ((GtLWorkbenchExamples new requestIn: aWorkbench)
			sendChangesAtStart: 'No such checkpoint') lastRefusal text.
	self
		assert: aMessage
		equals: 'there is no checkpoint named ''No such checkpoint'''.
	^ aWorkSession
]

{ #category : 'examples - records' }
GtLWorkbenchTransferExamples >> checkpointAddRefusesToWriteOverAnUnreadableFile [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.2 an unreadable checkpoints.json is never written over: Add a checkpoint fails with the reason, the file keeps its bytes, and the Checkpoints view shows the problem'>
	| aWorkbench aFile theBytes anError |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench addCheckpointNamed: 'Before the refactoring'.
	aWorkbench addCheckpointNamed: 'After the tests'.
	aFile := aWorkbench layout checkpointsFile.
	aFile ensureDelete
		writeStreamDo: [ :aStream | aStream nextPutAll: '{"formatVersion":1,"checkpoints":[{"name":"Before the' ].
	theBytes := aFile contents.
	aWorkbench := GtLWorkbench
			root: aWorkbench layout root
			environment: aWorkbench environment.
	anError := [ aWorkbench addCheckpointNamed: 'Checkpoint 3'.
		nil ] on: Error do: [ :anException | anException messageText ].
	self assert: (anError includesSubstring: 'checkpoints.json is unreadable').
	self assert: aFile contents equals: theBytes.
	self
		assert: (aWorkbench checkpoints unreadable
				anySatisfy: [ :each | (each at: 'problem' ifAbsent: [ '' ]) includesSubstring: 'unreadable' ]).
	^ aWorkbench checkpoints
]

{ #category : 'examples' }
GtLWorkbenchTransferExamples >> checkpointOfAnEarlierManagerSessionIsUnavailable [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.12 a checkpoint outside the manager''s current Epicea chain (an earlier manager session) is shown unavailable and refused at validation, never offered as if it worked; checkpoints.json has a format version, an unreadable entry is a problem row kept in the file'>
	| aWorkbench aDictionary aReadBack aRequest |
	aWorkbench := self workbenchWithThreeChanges.
	aWorkbench addCheckpointNamed: 'In this session'.
	aWorkbench checkpoints
		add: (GtLCheckpoint
				named: 'Of an earlier manager'
				at: aWorkbench environment now
				reference: (OmReference
						globalName: 'Pharo-earlier-manager-session'
						localName: '7')).
	aDictionary := (GtLAtomicFile on: aWorkbench layout checkpointsFile) readJson.
	self assert: (aDictionary at: 'formatVersion') equals: 1.
	aDictionary
		at: 'checkpoints'
		put: (aDictionary at: 'checkpoints') asArray
				, {OrderedDictionary new
							at: 'name' put: 'Without a time';
							yourself}.
	(GtLAtomicFile on: aWorkbench layout checkpointsFile) writeJson: aDictionary.
	aReadBack := (GtLWorkbench
			root: aWorkbench layout root
			environment: aWorkbench environment) checkpoints.
	self
		assert: (aReadBack all collect: [ :each | each name ]) asArray
		equals: #('In this session' 'Of an earlier manager').
	self
		assert: (aReadBack available collect: [ :each | each name ]) asArray
		equals: #('In this session').
	self assert: aReadBack unreadable size equals: 1.
	aReadBack save.
	self
		assert: ((GtLAtomicFile on: aWorkbench layout checkpointsFile) readJson
				at: 'checkpoints') size
		equals: 3.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest sendChangesAtStart: 'Of an earlier manager'.
	self
		assert: (aRequest validate
				anySatisfy: [ :each | each text includesSubstring: 'outside this manager session' ])
		description: [ aRequest validate printString ].
	aRequest sendChangesAtStart: 'In this session'.
	self
		assert: (aRequest validate
				noneSatisfy: [ :each | each text includesSubstring: 'outside this manager session' ]).
	^ aReadBack
]

{ #category : 'examples' }
GtLWorkbenchTransferExamples >> checkpointRoundTrip [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.12 a checkpoint is the OmReference of the Epicea head, persisted in checkpoints.json and read back by a new manager'>
	| aWorkbench aCheckpoint aReadBack |
	aWorkbench := self workbenchWithThreeChanges.
	aCheckpoint := aWorkbench addCheckpointNamed: 'Before the parser fix'.
	self
		assert: aCheckpoint reference
		equals: aWorkbench environment epicea headReference.
	self assert: aWorkbench layout checkpointsFile exists.
	aReadBack := (GtLWorkbench
			root: aWorkbench layout root
			environment: aWorkbench environment) checkpoints.
	self
		assert: (aReadBack all collect: [ :each | each name ]) asArray
		equals: #('Before the parser fix').
	self
		assert: (aReadBack named: 'Before the parser fix' ifNone: [ nil ]) reference
		equals: aCheckpoint reference.
	self assert: aWorkbench nextCheckpointName equals: 'Checkpoint 2'.
	^ aWorkbench checkpoints
]

{ #category : 'examples' }
GtLWorkbenchTransferExamples >> clientTransferProvidesGatherAndSync [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.2 agent-workbench/client-10.3 Gather and Sync go through the session''s code transfer: a client transfer provides its own steps, and the default transfer keeps the Epicea steps'>
	| aWorkSession aClientSession aGather aSyncPlan aDefaultGather |
	aClientSession := GtLWorkbenchExamples new createdWorkSession.
	aClientSession spec codeTransfer: GtLExampleSnapshotTransfer new.
	aGather := aClientSession gatherChanges.
	self assert: aGather isDone description: [ aGather summary ].
	self
		assert: (aGather steps collect: [ :each | each label ]) asArray
		equals: #('Read the changes from the snapshot').
	aSyncPlan := (GtLWorkSessionAction
			kind: (aClientSession workbench registry kindAt: #syncChanges)
			workSession: aClientSession) plan.
	self
		assert: (aSyncPlan steps collect: [ :each | each label ]) asArray
		equals: #('Send the manager''s changes as a snapshot').
	aWorkSession := self stoppedWorkSessionWithGatherableChanges.
	aDefaultGather := aWorkSession gatherChanges.
	self
		assert: aDefaultGather steps first label
		equals: 'Read the Epicea baselines'.
	^ aGather
]

{ #category : 'examples' }
GtLWorkbenchTransferExamples >> defaultCodeTransferSaysItExchangesThroughEpiceaFiles [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.2 agent-workbench/client-10.3 the code transfer a work session gets by default sends nothing at the first start, and its label and comment say that Gather, Sync and Update exchange through Epicea files, as its steps do'>
	| aWorkSession aTransfer anOperation |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aTransfer := aWorkSession codeTransfer.
	self assert: (aTransfer label includesSubstring: 'Epicea files').
	self assert: (aTransfer label includesSubstring: 'no changes at start').
	{GtLCodeTransfer.
		aTransfer class}
		do: [ :aClass | 
			self assert: (aClass comment includesSubstring: 'Epicea files').
			self assert: (aClass comment includesSubstring: 'not built yet') not.
			self assert: (aClass comment includesSubstring: 'moves nothing') not ].
	anOperation := aWorkSession newOperation: #gatherChanges building: [ :anOp | aTransfer addGatherStepsTo: anOp for: aWorkSession ].
	anOperation buildSteps.
	self assert: anOperation steps notEmpty.
	^ aTransfer
]

{ #category : 'examples' }
GtLWorkbenchTransferExamples >> gatherPreviewsAndAppliesTheSelectedChanges [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.13 agent-workbench/client-10.3 Gather: the manager reads the session''s own work from the installation''s Epicea stores on disk, also when the image is stopped and across VM sessions: per store the changes after the baseline of its VM session, without the entries a sync logged; the preview applies only the selected ones, with a report'>
	| aWorkSession anOperation aPreview |
	aWorkSession := self stoppedWorkSessionWithGatherableChanges.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	anOperation := aWorkSession gatherChanges.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aWorkSession controlChannel isNil.
	aPreview := anOperation result.
	self
		assert: (aPreview entries collect: [ :each | each content class ]) asArray
		equals: {EpMethodAddition.
				EpClassRemoval.
				EpBehaviorNameChange}.
	self
		assert: aPreview entries first content methodAdded selector
		equals: #summary.
	self assert: aWorkSession environment epicea applied isEmpty.
	aPreview deselect: aPreview entries second.
	self assert: aPreview applySelected summary equals: '2 applied, 0 failed'.
	self
		assert: (aWorkSession environment epicea applied collect: [ :each | each class ])
				asArray
		equals: {EpMethodAddition.
				EpBehaviorNameChange}.
	^ aPreview
]

{ #category : 'fixtures' }
GtLWorkbenchTransferExamples >> messageOfStep: aLabel in: anOperation [
	^ (anOperation steps detect: [ :each | each label = aLabel ]) message
]

{ #category : 'fixtures' }
GtLWorkbenchTransferExamples >> referenceToFirstChangeOf: aWorkbench [
	| anAccess |
	anAccess := aWorkbench environment epicea.
	^ anAccess log referenceTo: (anAccess entriesAfter: nil) first
]

{ #category : 'accessing' }
GtLWorkbenchTransferExamples >> stoppedWorkSessionWithGatherableChanges [
	"A stopped work session whose installation holds Epicea changes of two VM sessions with their baselines, and the report of a sync that the gather leaves out."

	| aWorkSession anOmbuDirectory aFirst aSecond aReport |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession environment epicea: GtLFakeEpiceaLogAccess new.
	anOmbuDirectory := (aWorkSession installation directory / 'pharo-local'
			/ 'ombu-sessions') ensureCreateDirectory.
	aFirst := GtLFakeEpiceaLogAccess new.
	aFirst add: (EpMethodAddition method: GtLCheckpoint >> #name).
	aFirst add: (EpMethodAddition method: GtLChangesApplyReport >> #summary).
	aFirst add: (EpMethodAddition method: GtLCheckpoint >> #time).
	aFirst add: (EpClassRemoval class: GtLFakeSessionImageEnvironment).
	(GtLEpiceaChangesFile on: anOmbuDirectory / 'Pharo-vm1.ombu')
		write: (aFirst entriesAfter: nil).
	aSecond := GtLFakeEpiceaLogAccess new.
	aSecond add: (EpMethodAddition method: GtLCheckpoint >> #name).
	aSecond
		add: (EpBehaviorNameChange
				oldName: #GtLOldApplyReport
				newName: #GtLChangesApplyReport
				class: GtLChangesApplyReport).
	(GtLEpiceaChangesFile on: anOmbuDirectory / 'Pharo-vm2.ombu')
		write: (aSecond entriesAfter: nil).
	(GtLEpiceaBaseline
		vmSessionId: 'vm-1'
		head: 'Pharo-vm1:''1'''
		at: aWorkSession now) writeIn: aWorkSession directory.
	(GtLEpiceaBaseline
		vmSessionId: 'vm-2'
		head: 'Pharo-vm2:''1'''
		at: aWorkSession now + 1 hour) writeIn: aWorkSession directory.
	aReport := GtLChangesApplyReport new
			fileName: 'sync-1.ombu';
			vmSessionId: 'vm-1';
			appliedAt: aWorkSession now;
			loggedAfter: 'Pharo-vm1:''2''' upTo: 'Pharo-vm1:''3''';
			yourself.
	(aWorkSession directory / 'changes' / 'reports' / 'vm-1') ensureCreateDirectory.
	(GtLAtomicFile
		on: aWorkSession directory / 'changes' / 'reports' / 'vm-1' / 'sync-1.report.json')
		writeJson: aReport asDictionary.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchTransferExamples >> syncAppliesTheChangesAfterACheckpointInTheRunningImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.13 Sync, an explicit operation sends the changes after a checkpoint to a running image, which applies them once and reports each entry'>
	| aWorkSession aCheckpoint anImageLog anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession environment
		epicea: GtLEpiceaTransferSessionExamples new epiceaLogWithThreeChanges.
	aCheckpoint := GtLCheckpoint
			named: 'After the first change'
			at: aWorkSession now
			reference: (self referenceToFirstChangeOf: aWorkSession workbench).
	anImageLog := GtLFakeEpiceaLogAccess new.
	aWorkSession environment processRunner
		answer: [ :aSource | 
			((GtLEpiceaChangesFile on: aWorkSession directory / 'changes' / 'sync-1.ombu')
				applyWith: anImageLog) summary ]
		toEvaluationsIncluding: 'GtLApplySentChangesStep applyFile:'.
	anOperation := aWorkSession syncChangesAfter: aCheckpoint.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOperation result summary equals: '2 applied, 0 failed'.
	self
		assert: (anImageLog applied collect: [ :each | each class ]) asArray
		equals: {EpClassRemoval.
				EpBehaviorNameChange}.
	self
		assert: (self messageOfStep: 'Apply them in the image' in: anOperation)
		equals: '2 applied, 0 failed'.
	self
		assert: (GtLEpiceaExchange workSession: aWorkSession) nextSyncFile file basename
		equals: 'sync-2.ombu'.
	^ anOperation
]

{ #category : 'examples - records' }
GtLWorkbenchTransferExamples >> syncCommitPointIsWhereTheChangesBecomeSent [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 the plan of Sync marks the step after which nothing undoes it: writing the sync file records it as sent, so every later start replays it, also when the apply fails'>
	| aWorkSession aPlan theMarked |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aPlan := (aWorkSession actions detect: [ :each | each key = #syncChanges ])
			plan.
	theMarked := (aPlan steps select: [ :each | each isCommitPoint ])
			collect: [ :each | each label ].
	self assert: theMarked asArray equals: #('Write the changes').
	self
		assert: (aPlan steps first intent includesSubstring: 'every later start replays them').
	^ aPlan
]

{ #category : 'examples' }
GtLWorkbenchTransferExamples >> syncNeedsARunningImageGatherDoesNot [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 Gather and Sync are registry operations; Sync needs a running image, Gather reads the Epicea files from disk and is allowed on a stopped image'>
	| aWorkSession aGather |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aGather := aWorkSession gatherChanges.
	self assert: aGather isRefused not.
	self assert: (aWorkSession syncChangesAfter: nil) isRefused.
	self
		assert: (aWorkSession queue lastOperation summary beginsWith: 'Sync changes refused').
	^ aGather summary
]

{ #category : 'examples' }
GtLWorkbenchTransferExamples >> syncWithoutAReportFails [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.2 Sync: an image that applied nothing (no report) makes the sync fail, never a silent success'>
	| aWorkSession anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession environment
		epicea: GtLEpiceaTransferSessionExamples new epiceaLogWithThreeChanges.
	anOperation := aWorkSession syncChangesAfter: nil.
	self assert: anOperation isFailed.
	self
		assert: anOperation summary
		equals: 'Sync changes failed at Read the report: the image wrote no report for sync-1.ombu'.
	^ anOperation
]

{ #category : 'examples - records' }
GtLWorkbenchTransferExamples >> updateRefusesToWriteOverAnUnreadableSentRecord [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.4 an unreadable sent.json is never written over: the carry of an Update fails with the reason, the record keeps its bytes, and the row shows the problem'>
	| aWorkSession aRecord theBytes anUpdate |
	aWorkSession := self stoppedWorkSessionWithGatherableChanges.
	aRecord := aWorkSession directory / 'changes' / 'sent.json'.
	aRecord ensureDelete
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: '{"formatVersion":1,"files":[{"name":"start.ombu"},{"name":"sync-1.om' ].
	theBytes := aRecord contents.
	anUpdate := aWorkSession updateImage.
	self assert: anUpdate isFailed.
	self assert: anUpdate failedStep label equals: 'Carry the session''s own work'.
	self
		assert: (anUpdate failure messageText includesSubstring: 'sent.json is unreadable').
	self assert: aRecord contents equals: theBytes.
	self assert: (aWorkSession directory / 'changes' / 'carried-1.ombu') exists not.
	aWorkSession workbench monitor probe: aWorkSession.
	self
		assert: aWorkSession status state
		equals: GtLWorkSessionState descriptorProblem.
	self
		assert: (aWorkSession facts descriptorProblems
				anySatisfy: [ :each | each includesSubstring: 'sent.json is unreadable' ]).
	^ anUpdate
]

{ #category : 'fixtures' }
GtLWorkbenchTransferExamples >> workbenchWithThreeChanges [
	| aWorkbench |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench environment
		epicea: GtLEpiceaTransferSessionExamples new epiceaLogWithThreeChanges.
	^ aWorkbench
]
