"
I test how the workbench finishes what a Delete or a Refresh left in the root's trash folder.

A Delete or a Refresh moves a folder into `trash/` at its commit point; past it, the operation only finishes. When it is cut there, the trash sweep of the image that holds the lease ({{gtMethod:GtLWorkbench>>#sweepTrash}}) finishes the entry from what moved with it (its descriptor and its trash marker, {{gtClass:GtLTrashEntry}}). The examples run on a memory workbench and cover:
- a Delete cut after its move to trash is finished at the next activation ({{gtMethod:GtLWorkbenchTrashExamples>>#deleteInterruptedAfterTheRenameIsFinishedAtTheNextActivation}})
- the sweep leaves an entry that a running operation of this workbench image still moves ({{gtMethod:GtLWorkbenchTrashExamples>>#trashSweepLeavesWhatItsOwnOperationMovesAndNamesWhatItCannotFinish}})
- the sweep finishes an entry that an earlier run of the same image left ({{gtMethod:GtLWorkbenchTrashExamples>>#trashEntryAnEarlierRunOfTheSameWorkbenchImageLeftIsFinished}})
- a Refresh's entry after its commit point is finished forward, never while a kept part is still in it ({{gtMethod:GtLWorkbenchTrashExamples>>#refreshEntriesAfterTheCommitRollForwardAndMyRunningOneIsLeftAlone}})
- an entry the sweep cannot finish, or whose marker a newer workbench image wrote, stays and is a problem the sweep answers ({{gtMethod:GtLWorkbenchTrashExamples>>#trashEntryOfANewerWorkbenchImageIsLeftWithAProblem}})
"
Class {
	#name : 'GtLWorkbenchTrashExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Operations',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Operations'
}

{ #category : 'examples' }
GtLWorkbenchTrashExamples >> deleteInterruptedAfterTheRenameIsFinishedAtTheNextActivation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 agent-workbench/rule-13 after its commit point (the rename to trash) a delete only finishes; a delete interrupted there is finished at the next activation by the trash sweep, from the descriptor and the marker that moved with the folder'>
	| aWorkbench aWorkSession anAgentDirectory anOperation aTrash aNext |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := GtLWorkbenchAgentImageSourceExamples new
			stoppedCopyIn: aWorkbench.
	anAgentDirectory := aWorkSession agentFolder directory.
	self assert: aWorkSession agentFolder isCreatedByWorkbench.
	self assert: (aWorkSession directory contains: anAgentDirectory) not.
	anOperation := GtLExampleStepsPlanner
			operationOf: #deleteWithAgentFolder
			in: aWorkSession
			steps: [ :aPlanner | 
				aPlanner
					addAction: (GtLCheckDeletableAction showing: #());
					addAction: (GtLMoveSessionToTrashAction of: aWorkSession withAgentFolder: true) ].
	self assert: anOperation prepareToSubmit isNil.
	anOperation run.
	self assert: anOperation isDone description: [ anOperation summary ].
	aTrash := aWorkbench operationEnvironment
			fileAt: (GtLLocation
					fromRecord: (anOperation outputOf: (GtLOutputReference step: 2 key: 'trashed'))).
	self assert: (aTrash / 'session.json') exists.
	self assert: anAgentDirectory exists.
	aWorkbench lease release.
	self assert: aWorkbench layout leaseFile exists not.
	aNext := GtLWorkbench root: aWorkbench layout root system: aWorkbench system.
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
	aWorkSession := GtLWorkbenchAgentImageSourceExamples new
			stoppedCopyIn: aWorkbench.
	aTrash := aWorkbench layout trashDirectory ensureCreateDirectory.
	aCommitted := (aTrash / 'committed-image') ensureCreateDirectory.
	(aCommitted / 'GlamorousToolkit.image') ensureCreateFile.
	(GtLTrashEntry on: aCommitted host: aWorkbench system host)
		markRefreshFor: aWorkbench
			sessionDirectory: aWorkSession directory
			kept: #('pharo-local/iceberg');
		markCommitted;
		markInterrupted.
	aStillKept := (aTrash / 'kept-image') ensureCreateDirectory.
	(aStillKept / 'pharo-local' / 'extra') ensureCreateDirectory.
	aStillKept / 'pharo-local' / 'extra' / 'Work.st'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'kept work' ].
	(GtLTrashEntry on: aStillKept host: aWorkbench system host)
		markRefreshFor: aWorkbench
			sessionDirectory: aWorkSession directory
			kept: #('pharo-local/extra');
		markCommitted;
		markInterrupted.
	aRunning := (aTrash / 'running-image') ensureCreateDirectory.
	(GtLTrashEntry on: aRunning host: aWorkbench system host)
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
GtLWorkbenchTrashExamples >> trashEntryAnEarlierRunOfTheSameWorkbenchImageLeftIsFinished [
	"The workbench image quit while its Delete moved a folder to the trash; restarted, it has the same holder id but a new VM session: the entry is not its running operation's, so the sweep finishes it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 the trash marker names the run of its workbench image: an entry an earlier run left is swept'>
	| aWorkbench aTrash anEntry aMarker |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aWorkbench lease acquire.
	aTrash := aWorkbench layout trashDirectory ensureCreateDirectory.
	anEntry := (aTrash / 'deleted-1') ensureCreateDirectory.
	(GtLTrashEntry on: anEntry host: aWorkbench system host)
		markFor: aWorkbench
		withAgentFolder: false.
	aMarker := (GtLTrashEntry on: anEntry host: aWorkbench system host)
			markerContents.
	self assert: (aMarker at: 'vmSessionId') equals: aWorkbench lease vmSessionId.
	self assert: aWorkbench sweepTrash isEmpty.
	self assert: anEntry exists.
	aMarker at: 'vmSessionId' put: 'an earlier vm session'.
	GtLCanonicalJson
		write: aMarker
		toFile: (GtLTrashEntry on: anEntry host: aWorkbench system host) marker.
	self assert: aWorkbench sweepTrash isEmpty.
	self assert: anEntry exists not.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchTrashExamples >> trashEntryOfANewerWorkbenchImageIsLeftWithAProblem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 trash-entry.json has a declared format: an entry whose marker a newer workbench image wrote stays in trash with a problem naming the format, never finished by rules this workbench image may not know; of its own format it is finished'>
	| aWorkbench aTrash anEntry aMarker theProblems |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aWorkbench lease acquire.
	aTrash := aWorkbench layout trashDirectory ensureCreateDirectory.
	anEntry := (aTrash / 'deleted-1') ensureCreateDirectory.
	(anEntry / 'GlamorousToolkit.image') ensureCreateFile.
	(GtLTrashEntry on: anEntry host: aWorkbench system host)
		markFor: aWorkbench withAgentFolder: false;
		markInterrupted.
	aMarker := (GtLTrashEntry on: anEntry host: aWorkbench system host) marker.
	self
		assert: ((GtLCanonicalJson readFile: aMarker) at: 'formatVersion')
		equals: 1.
	GtLFileFormatExamples new rewrite: aMarker asFormat: 2.
	theProblems := aWorkbench sweepTrash.
	self assert: anEntry exists.
	self
		assert: theProblems asArray
		equals: #('trash/deleted-1 is not finished: trash-entry.json format 2 was written by a newer or an unreleased workbench (this one reads format 1): read-only').
	GtLFileFormatExamples new rewrite: aMarker asFormat: 1.
	self assert: aWorkbench sweepTrash isEmpty.
	self assert: anEntry exists not.
	^ theProblems
]

{ #category : 'examples' }
GtLWorkbenchTrashExamples >> trashEntryOfANewerWorkbenchImageIsNeverRewritten [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 trash-entry.json has a declared format: a marker that a newer workbench image wrote is never written over: marking its entry interrupted is refused with a problem that names the format, and the marker stays as it was'>
	| aWorkbench anEntry aTrashEntry aProblem |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anEntry := (aWorkbench layout trashDirectory ensureCreateDirectory
			/ 'deleted-1') ensureCreateDirectory.
	aTrashEntry := GtLTrashEntry on: anEntry host: aWorkbench system host.
	aTrashEntry markFor: aWorkbench withAgentFolder: false.
	GtLFileFormatExamples new rewrite: aTrashEntry marker asFormat: 2.
	aProblem := [ aTrashEntry markInterrupted.
		nil ] on: Error do: [ :anError | anError messageText ].
	self
		assert: aProblem
		equals: 'trash-entry.json is not written over: trash-entry.json format 2 was written by a newer or an unreleased workbench (this one reads format 1): read-only'.
	self assert: (aTrashEntry markerContents at: 'formatVersion') equals: 2.
	self assert: (aTrashEntry markerContents at: 'state') equals: 'running'.
	^ aTrashEntry
]

{ #category : 'examples' }
GtLWorkbenchTrashExamples >> trashSweepLeavesWhatItsOwnOperationMovesAndNamesWhatItCannotFinish [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 agent-workbench/rule-12 the sweep never takes an entry that a running operation of the same workbench image still moves; an entry it cannot finish stays and is a visible problem'>
	| aWorkbench aTrash aMoving aLeftover aBroken theProblems |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aWorkbench lease acquire.
	aTrash := aWorkbench layout trashDirectory ensureCreateDirectory.
	aMoving := (aTrash / 'moving-image-1') ensureCreateDirectory.
	(GtLTrashEntry on: aMoving host: aWorkbench system host)
		markFor: aWorkbench
		withAgentFolder: false.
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
	(GtLTrashEntry on: aMoving host: aWorkbench system host) markInterrupted.
	self assert: aWorkbench sweepTrash size equals: 1.
	self assert: aMoving exists not.
	^ theProblems
]
