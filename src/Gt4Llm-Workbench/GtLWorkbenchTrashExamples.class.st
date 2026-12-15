"
I am the examples of trash/: a delete or a refresh never stops for good between its commit point and its end, because what is in trash/ is finished by the lease holder's trash sweep, from the descriptor and the marker that moved with it, and never while one of its own operations still moves it.
"
Class {
	#name : 'GtLWorkbenchTrashExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchTrashExamples >> deleteInterruptedAfterTheRenameIsFinishedAtTheNextActivation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 agent-workbench/rule-13 after its commit point (the rename to trash) a delete only finishes; a delete interrupted there is finished at the next activation by the trash sweep, from the descriptor and the marker that moved with the folder'>
	| aWorkbench aWorkSession anAgentDirectory aDeletion anOperation aTrash aNext |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := GtLWorkbenchImageSourceExamples new stoppedCopyIn: aWorkbench.
	anAgentDirectory := aWorkSession agentFolder directory.
	self assert: aWorkSession agentFolder isCreatedByWorkbench.
	self assert: (aWorkSession directory contains: anAgentDirectory) not.
	aDeletion := GtLWorkSessionDeletion
			workSession: aWorkSession
			withAgentFolder: true.
	anOperation := GtLWorkSessionOperation
			kindKey: #deleteWithAgentFolder
			workSession: aWorkSession
			builder: [ :anOperationToBuild | 
				anOperationToBuild
					addStep: 'Check guards'
					do: [ :aStep | aDeletion checkGuards: aStep ].
				anOperationToBuild
					addStep: 'Move the folder to trash'
					do: [ :aStep | aDeletion moveToTrash: aStep ] ].
	anOperation run.
	self assert: anOperation isDone description: [ anOperation summary ].
	aTrash := aDeletion trashDirectory.
	self assert: (aTrash / 'session.json') exists.
	self assert: anAgentDirectory exists.
	aWorkbench lease release.
	self assert: aWorkbench layout leaseFile exists not.
	aNext := GtLWorkbench
			root: aWorkbench layout root
			environment: aWorkbench environment.
	[ aNext activate ] ensure: [ aNext monitor stop ].
	self assert: aTrash exists not.
	self assert: aNext layout trashDirectory children isEmpty.
	self assert: anAgentDirectory exists not.
	self assert: aNext monitor errors isEmpty.
	self
		assert: (aNext workSessions anySatisfy: [ :each | each name = aWorkSession name ]) not.
	^ aNext
]

{ #category : 'examples' }
GtLWorkbenchTrashExamples >> refreshEntriesAfterTheCommitRollForwardAndMyRunningOneIsLeftAlone [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 agent-workbench/client-3.9 an after-commit refresh entry is finished forward, but never while a kept part is still in it (it moves into the new image first); a before-commit entry of my own running operation is left alone'>
	| aWorkbench aWorkSession aTrash aCommitted aStillKept aRunning theProblems |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aWorkbench lease acquire.
	aWorkSession := GtLWorkbenchImageSourceExamples new stoppedCopyIn: aWorkbench.
	aTrash := aWorkbench layout trashDirectory ensureCreateDirectory.
	aCommitted := (aTrash / 'committed-image') ensureCreateDirectory.
	(aCommitted / 'GlamorousToolkit.image') ensureCreateFile.
	(GtLTrashEntry on: aCommitted)
		markRefreshFor: aWorkbench
			sessionDirectory: aWorkSession directory
			kept: #('pharo-local/iceberg');
		markCommitted;
		markInterrupted.
	aStillKept := (aTrash / 'kept-image') ensureCreateDirectory.
	(aStillKept / 'pharo-local' / 'extra') ensureCreateDirectory.
	aStillKept / 'pharo-local' / 'extra' / 'Work.st'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'kept work' ].
	(GtLTrashEntry on: aStillKept)
		markRefreshFor: aWorkbench
			sessionDirectory: aWorkSession directory
			kept: #('pharo-local/extra');
		markCommitted;
		markInterrupted.
	aRunning := (aTrash / 'running-image') ensureCreateDirectory.
	(GtLTrashEntry on: aRunning)
		markRefreshFor: aWorkbench
		sessionDirectory: aWorkSession directory
		kept: #().
	theProblems := aWorkbench sweepTrash.
	self assert: theProblems isEmpty description: [ theProblems printString ].
	self assert: aCommitted exists not.
	self assert: aStillKept exists not.
	self
		assert: (aWorkSession installation directory / 'pharo-local' / 'extra' / 'Work.st')
				contents
		equals: 'kept work'.
	self assert: aRunning exists.
	^ theProblems
]

{ #category : 'examples' }
GtLWorkbenchTrashExamples >> trashEntryAnEarlierRunOfTheSameManagerLeftIsFinished [
	"The manager quit while its Delete moved a folder to the trash; restarted, it has the same holder id but a new VM session: the entry is not its running operation's, so the sweep finishes it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 the trash marker names the run of its manager: an entry an earlier run left is swept'>
	| aWorkbench aTrash anEntry aMarker |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aWorkbench lease acquire.
	aTrash := aWorkbench layout trashDirectory ensureCreateDirectory.
	anEntry := (aTrash / 'deleted-1') ensureCreateDirectory.
	(GtLTrashEntry on: anEntry) markFor: aWorkbench withAgentFolder: false.
	aMarker := (GtLTrashEntry on: anEntry) markerContents.
	self assert: (aMarker at: 'vmSessionId') equals: aWorkbench lease vmSessionId.
	self assert: aWorkbench sweepTrash isEmpty.
	self assert: anEntry exists.
	aMarker at: 'vmSessionId' put: 'an earlier vm session'.
	(GtLAtomicFile on: (GtLTrashEntry on: anEntry) marker) writeJson: aMarker.
	self assert: aWorkbench sweepTrash isEmpty.
	self assert: anEntry exists not.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchTrashExamples >> trashEntryOfANewerManagerIsLeftWithAProblem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 trash-entry.json has a declared format: an entry whose marker a newer manager wrote stays in trash with a problem naming the format, never finished by rules this manager may not know; of its own format it is finished'>
	| aWorkbench aTrash anEntry aMarker theProblems |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aWorkbench lease acquire.
	aTrash := aWorkbench layout trashDirectory ensureCreateDirectory.
	anEntry := (aTrash / 'deleted-1') ensureCreateDirectory.
	(anEntry / 'GlamorousToolkit.image') ensureCreateFile.
	(GtLTrashEntry on: anEntry)
		markFor: aWorkbench withAgentFolder: false;
		markInterrupted.
	aMarker := (GtLTrashEntry on: anEntry) marker.
	self
		assert: ((GtLAtomicFile on: aMarker) readJson at: 'formatVersion')
		equals: 1.
	GtLFileFormatExamples new rewrite: aMarker asFormat: 2.
	theProblems := aWorkbench sweepTrash.
	self assert: anEntry exists.
	self
		assert: theProblems asArray
		equals: #('trash/deleted-1 is not finished: trash-entry.json format 2 is newer than 1: read-only').
	GtLFileFormatExamples new rewrite: aMarker asFormat: 1.
	self assert: aWorkbench sweepTrash isEmpty.
	self assert: anEntry exists not.
	^ theProblems
]

{ #category : 'examples' }
GtLWorkbenchTrashExamples >> trashSweepLeavesWhatItsOwnOperationMovesAndNamesWhatItCannotFinish [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 agent-workbench/rule-12 the sweep never takes an entry that a running operation of the same manager still moves; an entry it cannot finish stays and is a visible problem'>
	| aWorkbench aTrash aMoving aLeftover aBroken theProblems |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aWorkbench lease acquire.
	aTrash := aWorkbench layout trashDirectory ensureCreateDirectory.
	aMoving := (aTrash / 'moving-image-1') ensureCreateDirectory.
	(GtLTrashEntry on: aMoving) markFor: aWorkbench withAgentFolder: false.
	aLeftover := (aTrash / 'old-image-2') ensureCreateDirectory.
	(aLeftover / 'GlamorousToolkit.image') ensureCreateFile.
	aBroken := (aTrash / 'broken-3') ensureCreateDirectory.
	aBroken / 'session.json'
		writeStreamDo: [ :aStream | aStream nextPutAll: '{ not json' ].
	theProblems := aWorkbench sweepTrash.
	self assert: aMoving exists.
	self assert: aLeftover exists not.
	self assert: aBroken exists.
	self assert: theProblems size equals: 1.
	self assert: (theProblems first beginsWith: 'trash/broken-3 is not finished: ').
	(GtLTrashEntry on: aMoving) markInterrupted.
	self assert: aWorkbench sweepTrash size equals: 1.
	self assert: aMoving exists not.
	^ theProblems
]
