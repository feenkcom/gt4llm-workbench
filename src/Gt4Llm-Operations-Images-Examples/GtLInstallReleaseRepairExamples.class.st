"
I test the safety rules of the installation actions this package ships, by failing them, cutting them half way and repeating them.

They cover:
- the marker rule of the unpack and the copy ({{gtClass:GtLMarkedFolderAction}}): a folder the action did not make, or that another operation runs on, is never touched, and an interrupted or failed run is cleaned up through its marker ({{gtMethod:GtLInstallReleaseRepairExamples>>#aFailedCopyIsUndoneThroughItsMarkerAndDoneAgain}})
- the copy and undo limits: a copy of a folder that was not finished is impossible, and an undo never deletes a folder that another operation made again
- deletes that stop half way, at a locked file, at a crash or on a full volume, stay marked and are finished by the next Undo or Plan again; a folder that cannot be marked is not deleted ({{gtMethod:GtLInstallReleaseRepairExamples>>#anUndoStoppedByALockedFileFinishesOnceTheFileCanGo}})
- the trash: a move never copies, a trashed folder is never moved back over a folder in its place, and once its delete from the trash started it is finished, never moved back ({{gtMethod:GtLInstallReleaseRepairExamples>>#aDeleteFromTheTrashThatFailedIsFinishedNeverMovedBack}})
- the download: it checks its sha256, keeps its checksum and cleans up its part, exit and process files, and it uses wget on a Linux without curl
- one download of a file at a time ({{gtClass:GtLMakeOnce}}): a waiter can be cancelled, and the command a gone owner left running is stopped, nothing else ({{gtMethod:GtLInstallReleaseRepairExamples>>#aDownloadStopsTheCommandAGoneOwnerLeftRunning}})
- the room check fails before anything changes
- repairs after a restart: the pending undo is read back from the journal, Plan again cleans up and finishes, and an Undo removes the half-unpacked folder once ({{gtMethod:GtLInstallReleaseRepairExamples>>#afterARestartPlanAgainCleansUpAndFinishes}})

The fakes that cut and fail are {{gtClass:GtLExampleInterruptingHost}}, {{gtClass:GtLExampleMoveFailingHost}}, {{gtClass:GtLExampleFailingCloneProcesses}} and {{gtClass:GtLExampleJudgedLock}}.

{{gtExample:GtLInstallReleaseRepairExamples>>#aFolderNotUnpackedByThisActionIsNeverTouched|codeExpanded=false|previewExpanded=true|previewHeight=250}}

{{gtExample:GtLInstallReleaseRepairExamples>>#afterARestartPlanAgainCleansUpAndFinishes|codeExpanded=false|previewExpanded=true|previewShow=#gtStepsFor:|previewHeight=250}}
"
Class {
	#name : 'GtLInstallReleaseRepairExamples',
	#superclass : 'GtLInstallReleaseExampleFixtures',
	#category : 'Gt4Llm-Operations-Images-Examples-Installations',
	#package : 'Gt4Llm-Operations-Images-Examples',
	#tag : 'Installations'
}

{ #category : 'examples - download' }
GtLInstallReleaseRepairExamples >> aCancelEndsTheWaitForAnotherDownload [
	"The wait for the download of another runner is a wait of the step: a cancel ends it, and the operation ends cancelled without downloading; the other's lock stays."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a download that waits for another download of the file ends at once when its operation is cancelled'>
	| anEnvironment aTarget aLock anOperation |
	anEnvironment := self forkingEnvironment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aLock := self holdTheDownloadLockOn: anEnvironment as: 'another runner'.
	GtLMakeOnce
		running: 'another runner'
		during: [ anOperation := anEnvironment runner submit: (self installPlanOn: aTarget).
			self
				waitUntil: [ anOperation stepRuns second message
						= 'another download of v1.1.84.zip is running' ].
			anOperation cancel.
			self waitForTheEndOf: anOperation ].
	self assert: anOperation state equals: #cancelled.
	self
		deny: (anEnvironment host changes
				anySatisfy: [ :each | (each at: 'intent') = 'downloadFile' ]).
	self assert: (aLock contents at: 'token') equals: 'another runner'.
	^ anOperation
]

{ #category : 'examples - marker rule' }
GtLInstallReleaseRepairExamples >> aCancelWhileACopyMeasuresItsSourceStartsNoCommand [
	"A cancel while the copy reads the bytes of its source: the copy starts no clone command after it, and ends cancelled."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a cancel before a copy command starts spawns none'>
	| aTarget anEnvironment aHost aGate isMeasuring anOperation |
	aTarget := self interruptingEnvironment.
	anEnvironment := aTarget environment.
	anEnvironment scheduler: GtLForkingScheduler new.
	aHost := anEnvironment host.
	aGate := Semaphore new.
	isMeasuring := false.
	aHost
		whenMeasuring: [ isMeasuring := true.
			aGate wait ].
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLCopyTreeAction
								source: (GtLLocation root: 'images' path: 'gt-1-copy')
								target: (GtLLocation root: 'images' path: 'gt-1-copy2')}).
	[ self waitUntil: [ isMeasuring ].
	aHost whenMeasuring: nil.
	anOperation cancel.
	aGate signal.
	self waitForTheEndOf: anOperation ] ensure: [ aGate signal ].
	self assert: anOperation state equals: #cancelled.
	self
		deny: (aHost processes commands anySatisfy: [ :each | each executable = '/bin/cp' ]).
	^ anOperation
]

{ #category : 'examples - download' }
GtLInstallReleaseRepairExamples >> aCancelledChecksumFetchLeavesNoFile [
	"A cancel while the published checksum is fetched: its part file, which the fetch wrote so far, goes when the operation ends, and so does its exit file."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a cancelled download leaves no part or exit file beside the file, also during its checksum fetch'>
	| anEnvironment aTarget anOperation aUrl aDownloads |
	anEnvironment := self
			environmentOn: GtLHost macOS
			processes: GtLFakeProcesses new
			vmSession: 'vm1'.
	anEnvironment scheduler: GtLForkingScheduler new.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aUrl := 'https://example.org/probe.zip'.
	aDownloads := GtLLocation root: 'downloads' path: ''.
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLDownloadAction
								url: aUrl
								checksumUrl: aUrl , '.sha256'
								file: aDownloads / 'probe.zip'}).
	[ self waitUntil: [ anEnvironment host processes runningProcesses notEmpty ].
	(anEnvironment host
		fileAt: aDownloads / ('probe.zip.sha256.part-' , anOperation id))
		writeStreamDo: [ :aStream | aStream nextPutAll: 'half a che' ].
	anOperation cancel.
	self waitForTheEndOf: anOperation ] ifCurtailed: [ anOperation cancel ].
	self assert: anOperation state equals: #cancelled.
	self
		assert: ((anEnvironment host childNamesOf: aDownloads)
				noneSatisfy: [ :each | (each includesSubstring: '.part-') or: [ each includesSubstring: '.exit-' ] ])
		description: [ (anEnvironment host childNamesOf: aDownloads) printString ].
	^ anOperation
]

{ #category : 'examples - marker rule' }
GtLInstallReleaseRepairExamples >> aChecksumThatCannotBeKeptLeavesNoPartFile [
	"The published checksum was fetched whole into its part file, but the volume is too full to keep it beside the file: the download fails, and the part file of the fetch, whose command had ended (so no undo stops it), is deleted as the operation ends."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a checksum fetch that cannot keep the checksum leaves no part or exit file beside the file'>
	| aTarget aHost aDownloads anOperation |
	aTarget := self interruptingEnvironment.
	aHost := aTarget environment host.
	aDownloads := GtLLocation root: 'downloads' path: ''.
	aHost
		serve: '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef  probe.zip'
		at: 'https://example.org/probe.zip.sha256'.
	aHost beFull: true.
	anOperation := aTarget environment runner
			submit: (self
					planOn: aTarget
					with: {GtLDownloadAction
								url: 'https://example.org/probe.zip'
								checksumUrl: 'https://example.org/probe.zip.sha256'
								file: aDownloads / 'probe.zip'}).
	aHost beFull: false.
	self assert: anOperation state equals: #failed.
	self
		assert: ((aHost childNamesOf: aDownloads)
				noneSatisfy: [ :each | (each includesSubstring: '.part-') or: [ each includesSubstring: '.exit-' ] ])
		description: [ (aHost childNamesOf: aDownloads) printString ].
	^ anOperation
]

{ #category : 'examples - interrupted delete' }
GtLInstallReleaseRepairExamples >> aCleanupOfAnInterruptedCopyCutHalfWayStaysMarked [
	"A copy whose earlier run was interrupted cleans its folder up first, as its undo deletes: marked as deleting by its operation before the first entry goes. When that cleanup stops half way (a locked file), the folder still says so, and the operation's Undo finishes it once the file can go."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 the cleanup of an interrupted run goes through the marker: cut half way, the folder stays marked as deleting by the operation that cleans it up, and its Undo finishes it'>
	| aTarget aHost aSource aCopy anOperation aMarker anUndo |
	aTarget := self interruptingEnvironment.
	aHost := aTarget environment host.
	aSource := GtLLocation root: 'images' path: 'gt-1'.
	aCopy := GtLLocation root: 'images' path: 'gt-1-copy'.
	(aHost fileAt: aSource) ensureCreateDirectory.
	(aHost fileAt: aSource / 'GlamorousToolkit.image')
		writeStreamDo: [ :aStream | aStream nextPutAll: 'image' ].
	(GtLFolderMarker
		inProgress: (GtLCopyTreeAction source: aSource target: aCopy) key
		operation: 'launcher-vm0-1') writeIn: (aHost fileAt: aCopy) on: aHost.
	aHost refuse: 'GlamorousToolkit.image' then: [  ].
	anOperation := aTarget environment runner
			submit: (self planOn: aTarget with: {GtLCopyTreeAction source: aSource target: aCopy}).
	aHost refuse: nil then: nil.
	self assert: anOperation state equals: #failed.
	self
		assert: anOperation stepRuns first check reason
		equals: 'a copy of this source was interrupted: it is cleaned up and done again'.
	aMarker := GtLFolderMarker in: (aHost fileAt: aCopy) on: aHost.
	self assert: aMarker isDeleting.
	self assert: aMarker operationId equals: anOperation id.
	anUndo := aTarget environment runner submit: (anOperation planUndoOn: aTarget).
	self assert: anUndo isDone description: [ anUndo summary ].
	self deny: (aHost exists: aCopy).
	^ anUndo
]

{ #category : 'examples - marker rule' }
GtLInstallReleaseRepairExamples >> aCopyNeverOverwritesAFolderItDidNotMake [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a copy never overwrites a folder it did not make'>
	| aTarget anEnvironment aCopy anOperation |
	aTarget := self installedImage.
	anEnvironment := aTarget environment.
	aCopy := GtLLocation root: 'images' path: 'gt-1-copy'.
	(anEnvironment host fileAt: aCopy) ensureCreateDirectory.
	(anEnvironment host fileAt: aCopy / 'notes.txt')
		writeStreamDo: [ :s | s nextPutAll: 'the user''s notes' ].
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLCopyTreeAction
								source: (GtLLocation root: 'images' path: 'gt-1')
								target: aCopy}).
	self assert: anOperation state equals: #failed.
	self
		assert: anOperation stepRuns first message
		equals: 'gt-1-copy exists and was not copied from this source: it is never overwritten'.
	self assert: (anEnvironment host childNamesOf: aCopy) equals: #('notes.txt').
	^ anOperation
]

{ #category : 'examples - marker rule' }
GtLInstallReleaseRepairExamples >> aCopyOfAFolderThatWasNotFinishedIsImpossible [
	"A source whose marker is still in progress (an unpack that was interrupted) is not whole: a copy of it would be marked complete, so it is refused and nothing is made."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a copy of a folder whose marker is not complete is impossible'>
	| aTarget anEnvironment aSource aCopy anOperation |
	aTarget := self installedImage.
	anEnvironment := aTarget environment.
	aSource := GtLLocation root: 'images' path: 'gt-1'.
	aCopy := GtLLocation root: 'images' path: 'gt-1-copy'.
	(GtLFolderMarker inProgress: 'installation.unpack' operation: 'launcher-vm0-7')
		writeIn: (anEnvironment host fileAt: aSource)
		on: anEnvironment host.
	anOperation := anEnvironment runner
			submit: (self planOn: aTarget with: {GtLCopyTreeAction source: aSource target: aCopy}).
	self assert: anOperation state equals: #failed.
	self
		assert: anOperation stepRuns first message
		equals: '<images>/gt-1 was not finished by launcher-vm0-7: a copy of it would not be whole'.
	self deny: (anEnvironment host exists: aCopy).
	^ anOperation
]

{ #category : 'examples - interrupted delete' }
GtLInstallReleaseRepairExamples >> aDeleteFromTheTrashCutAfterItsLastEntryIsDoneByPlanAgain [
	"The image dies once the delete from the trash removed the trashed folder, before the step's end is journaled: read back after the restart, Plan again finds the folder gone from where the move put it, and is done, with nothing left to delete."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 a delete from the trash cut after its last entry went is done by Plan again after a restart'>
	| aTarget aHost anOperation aReadBack aRepair |
	aTarget := self interruptingEnvironment.
	aHost := aTarget environment host.
	aHost
		afterDelete: [ :aFile | 
			(aFile basename beginsWith: 'gt-1-copy-')
				ifTrue: [ aTarget journal writePolicy: [ 'this image is gone' ] ] ].
	anOperation := self deleteOfTheCopyOn: aTarget.
	aHost afterDelete: nil.
	self
		assert: (aHost childNamesOf: (GtLLocation root: 'images' path: 'trash')) isEmpty.
	aReadBack := self readBack: anOperation afterACutOf: aTarget.
	self assert: aReadBack key states equals: #(#done #interrupted).
	aRepair := aReadBack value environment runner
			submit: (aReadBack key planAgainOn: aReadBack value).
	self assert: aRepair isDone description: [ aRepair summary ].
	self assert: aRepair states equals: #(#skipped #skipped).
	self
		assert: aRepair stepRuns last message
		equals: 'gt-1-copy-' , anOperation id , ' is gone from the trash'.
	^ aRepair
]

{ #category : 'examples - interrupted delete' }
GtLInstallReleaseRepairExamples >> aDeleteFromTheTrashCutHalfWayIsFinishedByPlanAgain [
	"The image dies while it deletes a folder from the trash: read back after the restart, the move's undo can never run (the folder is marked as deleting), so the Undo is refused with that reason, and Plan again finishes the delete."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 a delete from the trash cut half way is finished by Plan again after a restart, never moved back'>
	| aTarget aHost anOperation aReadBack aRepair anUndo |
	aTarget := self interruptingEnvironment.
	aHost := aTarget environment host.
	aHost
		refuse: 'GlamorousToolkit.image'
		then: [ aTarget journal writePolicy: [ 'this image is gone' ] ].
	anOperation := self deleteOfTheCopyOn: aTarget.
	aHost refuse: nil then: nil.
	aReadBack := self readBack: anOperation afterACutOf: aTarget.
	self assert: aReadBack key isInterrupted.
	anUndo := aReadBack value environment runner
			submit: (aReadBack key planUndoOn: aReadBack value).
	self assert: anUndo isRefused.
	self
		assert: anUndo reason
		equals: 'nothing of ' , aReadBack key label
				, ' can be undone: <images>/trash/gt-1-copy-' , anOperation id
				, ' is being deleted from the trash: its delete can only be finished'.
	self deny: (aHost exists: (GtLLocation root: 'images' path: 'gt-1-copy')).
	aRepair := aReadBack value environment runner
			submit: (aReadBack key planAgainOn: aReadBack value).
	self assert: aRepair isDone description: [ aRepair summary ].
	self
		assert: (aHost childNamesOf: (GtLLocation root: 'images' path: 'trash')) isEmpty.
	^ aRepair
]

{ #category : 'examples - interrupted delete' }
GtLInstallReleaseRepairExamples >> aDeleteFromTheTrashThatFailedIsFinishedNeverMovedBack [
	"A delete from the trash stops at a locked file: the trashed folder is marked as deleting before its first entry went, so the undo of the move can never bring a half-deleted folder back, and the Undo is refused with that reason; Plan again, once the file can go, finishes the delete."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 once a delete from the trash started, its folder is never moved back: Plan again finishes it'>
	| aTarget aHost anOperation aRepair |
	aTarget := self interruptingEnvironment.
	aHost := aTarget environment host.
	aHost refuse: 'GlamorousToolkit.image' then: [  ].
	anOperation := self deleteOfTheCopyOn: aTarget.
	self assert: anOperation states equals: #(#done #failed).
	self
		assert: anOperation stepRuns first undoText
		equals: 'Move <images>/gt-1-copy back from the trash (impossible)'.
	self
		assert: (anOperation planUndoOn: aTarget) refusal
		equals: 'nothing of ' , anOperation label , ' can be undone: <images>/trash/gt-1-copy-'
				, anOperation id
				, ' is being deleted from the trash: its delete can only be finished'.
	self deny: (aHost exists: (GtLLocation root: 'images' path: 'gt-1-copy')).
	aHost refuse: nil then: nil.
	aRepair := aTarget environment runner
			submit: (anOperation planAgainOn: aTarget).
	self assert: aRepair isDone description: [ aRepair summary ].
	self assert: aRepair states equals: #(#skipped #done).
	self
		assert: (aHost childNamesOf: (GtLLocation root: 'images' path: 'trash')) isEmpty.
	^ aRepair
]

{ #category : 'examples - interrupted delete' }
GtLInstallReleaseRepairExamples >> aDeleteOfAFolderWithoutAMarkerOnAFullVolumeIsDone [
	"A folder in the trash that no action made holds no marker. On a volume too full for the temporary file of an atomic write, its deleting marker is written in place as a new file, and the folder is deleted."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 a delete from the trash on a full volume marks a folder without a marker in place and deletes it'>
	| aTarget aHost anOperation |
	aTarget := self interruptingEnvironment.
	aHost := aTarget environment host.
	aHost
		deleteTree: (GtLLocation root: 'images' path: 'gt-1-copy/' , GtLFolderMarker fileName).
	aHost beFull: true.
	anOperation := self deleteOfTheCopyOn: aTarget.
	aHost beFull: false.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOperation states equals: #(#done #done).
	self
		assert: (aHost childNamesOf: (GtLLocation root: 'images' path: 'trash')) isEmpty.
	^ anOperation
]

{ #category : 'examples - trash' }
GtLInstallReleaseRepairExamples >> aDeleteOfAnAbsentFolderIsDone [
	"A Delete folder of a folder that is gone already has nothing to do: the move to the trash is satisfied, and so is the delete from the trash."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 a delete of a folder that is gone already is done, with nothing to do'>
	| aTarget anOperation |
	aTarget := self interruptingEnvironment.
	aTarget environment host
		deleteTree: (GtLLocation root: 'images' path: 'gt-1-copy').
	anOperation := self deleteOfTheCopyOn: aTarget.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOperation states equals: #(#skipped #skipped).
	self
		assert: (anOperation stepRuns collect: [ :each | each message ]) asArray
		equals: {'<images>/gt-1-copy is absent'.
				'gt-1-copy-' , anOperation id , ' is gone from the trash'}.
	^ anOperation
]

{ #category : 'examples - repair' }
GtLInstallReleaseRepairExamples >> aDoneOperationHasNothingToUndo [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 a done operation has nothing to undo'>
	| anEnvironment aTarget anOperation aRefused |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := anEnvironment runner submit: (self installPlanOn: aTarget).
	self assert: anOperation isDone.
	self assert: anOperation pendingUndo actions isEmpty.
	aRefused := anEnvironment runner submit: (anOperation planUndoOn: aTarget).
	self assert: aRefused isRefused.
	self
		assert: aRefused reason
		equals: 'nothing of ' , anOperation label , ' is left to repair: it ended done'.
	self
		assert: (anEnvironment host exists: (GtLLocation root: 'images' path: 'gt-1')).
	^ aRefused
]

{ #category : 'examples - marker rule' }
GtLInstallReleaseRepairExamples >> aDownloadCutWhileItsCommandRunsLeavesTheProcessFileThatNamesIt [
	"The image dies while curl downloads: beside the part file, the process file names the command by its pid and start time, so the next owner of the file stops that process (aDownloadStopsTheCommandAGoneOwnerLeftRunning)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a download names its running command by pid and start time in a process file beside its part file, which an image that dies leaves for the next owner of the file'>
	| anEnvironment aTarget aDownloads aProcessFile anOperation aWrapper aRecord |
	anEnvironment := self
			environmentOn: GtLHost macOS
			processes: GtLFakeProcesses new
			vmSession: 'vm1'.
	anEnvironment scheduler: GtLForkingScheduler new.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aDownloads := GtLLocation root: 'downloads' path: ''.
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLDownloadAction
								url: self releaseUrl
								sha256: self archiveSha
								file: aDownloads / 'v1.1.84.zip'}).
	aProcessFile := aDownloads / ('v1.1.84.zip.process-' , anOperation id).
	[ self
		waitUntil: [ anOperation isEnded or: [ anEnvironment host exists: aProcessFile ] ].
	aTarget journal writePolicy: [ 'this image is gone' ].
	anOperation keepOwnedProcesses.
	anOperation terminate.
	self waitForTheEndOf: anOperation ] ifCurtailed: [ anOperation cancel ].
	aWrapper := anEnvironment host processes runningProcesses first.
	aRecord := anEnvironment host readJson: aProcessFile.
	anEnvironment host processes runningProcesses do: [ :each | each kill ].
	self assert: (aRecord at: 'pid') equals: aWrapper pid.
	self assert: (aRecord at: 'startTime') equals: aWrapper startTime.
	^ aRecord
]

{ #category : 'examples - download' }
GtLInstallReleaseRepairExamples >> aDownloadDeletesThePartFilesOfOperationsThatNoLongerRun [
	"Each operation downloads into a part file of its own; the part and exit files of an operation that no longer runs (a crash) are deleted by the next download of the file."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a download writes a part file of its own operation and deletes the ones operations that no longer run left'>
	| anEnvironment aTarget theLeft anOperation |
	anEnvironment := self environment.
	theLeft := #('v1.1.84.zip.part-launcher-vm0-7' 'v1.1.84.zip.exit-launcher-vm0-7').
	theLeft
		do: [ :each | 
			(anEnvironment host fileAt: (GtLLocation root: 'downloads' path: each))
				writeStreamDo: [ :s | s nextPutAll: 'left by a crash' ] ].
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := anEnvironment runner submit: (self installPlanOn: aTarget).
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (anEnvironment host changes
				anySatisfy: [ :each | 
					(each at: 'intent') = 'downloadFile'
						and: [ (each at: 'native') endsWith: 'v1.1.84.zip.part-' , anOperation id ] ]).
	self
		assert: (anEnvironment host childNamesOf: (GtLLocation root: 'downloads' path: ''))
		equals: #('v1.1.84.zip').
	^ anOperation
]

{ #category : 'examples - download' }
GtLInstallReleaseRepairExamples >> aDownloadLockOfAnImageThatIsGoneIsTakenOver [
	"A lock whose owner is a VM of another session that no longer runs (its pid is not alive) is stale: the download takes it over, downloads and removes the lock."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 the lock of a download whose owner image is gone never blocks the next download'>
	| anEnvironment aTarget aLock anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aLock := GtLLockFile
			on: (anEnvironment host
					fileAt: (GtLLocation root: 'downloads' path: 'v1.1.84.zip.lock')).
	aLock file parent ensureCreateDirectory.
	aLock
		createWith: (OrderedDictionary new
				at: 'vmSessionId' put: 'a VM session that ended';
				at: 'pid' put: 999999;
				at: 'startTime' put: 'Wed Dec  2 10:00:00 2026';
				at: 'token' put: 'its install';
				yourself).
	anOperation := anEnvironment runner submit: (self installPlanOn: aTarget).
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aLock exists not.
	self
		assert: (anEnvironment host changes
				anySatisfy: [ :each | (each at: 'intent') = 'downloadFile' ]).
	^ anOperation
]

{ #category : 'examples - marker rule' }
GtLInstallReleaseRepairExamples >> aDownloadNeverSignalsAProcessThatOnlyNamesTheFilesAGoneOwnerLeft [
	"A viewer of the exit file an owner that is gone left (a tail -f, an agent's shell) names that file in its arguments, and the pid in the owner's process file is another program's now. Neither is the owner's command, so neither is signalled: the download deletes what the owner left and downloads."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a download stops only the command an owner that is gone recorded by pid and start time: a process whose arguments name that owner''s files, or that has the recorded pid since, is never signalled'>
	| anEnvironment aTarget aDownloads aFile anExitFile aViewer anOther anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aDownloads := GtLLocation root: 'downloads' path: ''.
	aFile := anEnvironment host fileAt: aDownloads / 'v1.1.84.zip'.
	aFile parent ensureCreateDirectory.
	anExitFile := aFile parent / 'v1.1.84.zip.exit-launcher-vm0-7'.
	aFile parent / 'v1.1.84.zip.part-launcher-vm0-7'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'half a release' ].
	anExitFile writeStreamDo: [ :aStream | aStream nextPutAll: '143' ].
	aViewer := anEnvironment host processes
			add: 'tail'
			arguments: '/usr/bin/tail -f ' , anExitFile fullName.
	anOther := anEnvironment host processes reusePid: 4711 name: 'another program'.
	aFile parent / 'v1.1.84.zip.process-launcher-vm0-7'
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: (STONJSON
						toString: (GtLProcessIdentity pid: 4711 startTime: 'Wed Dec  2 10:00:00 2026')
								asDictionary) ].
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLDownloadAction
								url: self releaseUrl
								sha256: self archiveSha
								file: aDownloads / 'v1.1.84.zip'}).
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aViewer signals isEmpty.
	self assert: anOther signals isEmpty.
	self assert: aViewer isRunning.
	self
		assert: (anEnvironment host childNamesOf: aDownloads) asArray
		equals: #('v1.1.84.zip').
	^ anOperation
]

{ #category : 'examples - marker rule' }
GtLInstallReleaseRepairExamples >> aDownloadStopsTheCommandAGoneOwnerLeftRunning [
	"An image died while its curl downloaded: the command runs on, beside its part file, and the process file of that download names it by pid and start time. The next download of the file, under its lock, stops that process before it deletes what the owner left. The shell writes its exit file as its command is stopped: it is deleted too, once the command ended, and no second download runs beside the first."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a download stops the command an owner that is gone left running, by the pid and start time its process file names, before it deletes its part, exit and process files, also the exit file its shell writes as it is stopped'>
	| anEnvironment aTarget aDownloads aFile anOrphan anOperation |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aDownloads := GtLLocation root: 'downloads' path: ''.
	aFile := anEnvironment host fileAt: aDownloads / 'v1.1.84.zip'.
	aFile parent ensureCreateDirectory.
	aFile parent / 'v1.1.84.zip.part-launcher-vm0-7'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'half a release' ].
	anOrphan := (anEnvironment host processes
			add: 'sh'
			arguments: '/bin/sh -c /usr/bin/curl -o '
					, (aFile parent / 'v1.1.84.zip.part-launcher-vm0-7') fullName
					, '; echo $? > '''
					, (aFile parent / 'v1.1.84.zip.exit-launcher-vm0-7') fullName , '''')
			exitCodeFile: aFile parent / 'v1.1.84.zip.exit-launcher-vm0-7';
			yourself.
	aFile parent / 'v1.1.84.zip.process-launcher-vm0-7'
		writeStreamDo: [ :aStream | 
			aStream
				nextPutAll: (STONJSON
						toString: (GtLProcessIdentity pid: anOrphan pid startTime: anOrphan startTime)
								asDictionary) ].
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLDownloadAction
								url: self releaseUrl
								sha256: self archiveSha
								file: aDownloads / 'v1.1.84.zip'}).
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOrphan gotTerm.
	self assert: anOrphan isRunning not.
	self
		assert: (anEnvironment host childNamesOf: aDownloads) asArray
		equals: #('v1.1.84.zip').
	^ anOperation
]

{ #category : 'examples - download' }
GtLInstallReleaseRepairExamples >> aDownloadWithAnotherSha256IsNotKept [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a download whose sha256 is not the release''s is not kept, and nothing is unpacked'>
	| anEnvironment aTarget anOperation |
	anEnvironment := self environment.
	anEnvironment host
		serve: '{"files":{"GlamorousToolkit.image":"another image"}}'
		at: self releaseUrl.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := anEnvironment runner submit: (self installPlanOn: aTarget).
	self assert: anOperation state equals: #failed.
	self
		assert: anOperation states
		equals: #(#done #failed #notRun #notRun #notRun).
	self
		assert: (anOperation reason endsWith: 'the download does not have the expected sha256')
		description: [ anOperation reason ].
	self
		assert: (anEnvironment host childNamesOf: (GtLLocation root: 'downloads' path: ''))
				isEmpty.
	self
		assert: (anEnvironment host childNamesOf: (GtLLocation root: 'images' path: '')) isEmpty.
	^ anOperation
]

{ #category : 'examples - marker rule' }
GtLInstallReleaseRepairExamples >> aFailedCopyIsUndoneThroughItsMarkerAndDoneAgain [
	"The clone ends with exit code 1 after one entry, as cp does when the volume fills up: the partial copy holds the copy's in-progress marker, so its undo deletes it, and the same copy runs again whole."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a failed copy is undone through its in-progress marker and the same copy is done again'>
	| theProcesses anEnvironment aTarget aCopy anOperation aRetry |
	theProcesses := GtLExampleFailingCloneProcesses new
			playFileCommands;
			yourself.
	anEnvironment := self
			environmentOn: GtLHost macOS
			processes: theProcesses
			vmSession: 'vm1'.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	self
		assert: (anEnvironment runner submit: (self installPlanOn: aTarget)) isDone.
	aCopy := GtLLocation root: 'images' path: 'gt-1-copy'.
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLCopyTreeAction
								source: (GtLLocation root: 'images' path: 'gt-1')
								target: aCopy}).
	self assert: anOperation state equals: #failed.
	self
		assert: (anOperation reason endsWith: 'the copy failed with exit code 1')
		description: [ anOperation reason ].
	self
		assert: (anOperation stepRuns first undoText
				beginsWith: 'Delete <images>/gt-1-copy (done)').
	self deny: (anEnvironment host exists: aCopy).
	theProcesses stopFailing.
	aRetry := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLCopyTreeAction
								source: (GtLLocation root: 'images' path: 'gt-1')
								target: aCopy}).
	self assert: aRetry isDone description: [ aRetry summary ].
	self assert: (anEnvironment host exists: aCopy / 'GlamorousToolkit.image').
	^ aRetry
]

{ #category : 'examples - download' }
GtLInstallReleaseRepairExamples >> aFailedDownloadKeepsTheChecksumAndDeletesTheFileThatFailedIt [
	"The cached file no longer has its published sha256, and the network is down: the download fails, but the checksum kept beside the file stays (it is written over only once a new one was fetched whole), and the file that failed its check is deleted, so it never passes as downloaded. Once the network is back, the next download is verified."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a download that fails keeps the published checksum and never keeps a file that failed it'>
	| anEnvironment aHost aTarget aFile aChecksum aUrl anAction anOperation |
	anEnvironment := self environment.
	aHost := anEnvironment host.
	aUrl := 'https://example.org/probe.zip'.
	aHost serve: 'the good contents' at: aUrl.
	aHost
		serve: (SHA256 hashMessage: 'the good contents' asByteArray) hex , '  probe.zip'
		at: aUrl , '.sha256'.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aFile := GtLLocation root: 'downloads' path: 'probe.zip'.
	aChecksum := GtLLocation root: 'downloads' path: 'probe.zip.sha256'.
	anAction := [ GtLDownloadAction
			url: aUrl
			checksumUrl: aUrl , '.sha256'
			file: aFile ].
	self
		assert: (anEnvironment runner submit: (self planOn: aTarget with: {anAction value}))
				isDone.
	(aHost fileAt: aFile)
		ensureDelete;
		writeStreamDo: [ :aStream | aStream nextPutAll: 'corrupted contents' ].
	aHost
		stopServing: aUrl;
		stopServing: aUrl , '.sha256'.
	anOperation := anEnvironment runner
			submit: (self planOn: aTarget with: {anAction value}).
	self assert: anOperation state equals: #failed.
	self
		assert: (aHost childNamesOf: (GtLLocation root: 'downloads' path: ''))
		equals: #('probe.zip.sha256').
	aHost serve: 'the good contents' at: aUrl.
	anOperation := anEnvironment runner
			submit: (self planOn: aTarget with: {anAction value}).
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (anOperation stepRuns first message beginsWith: 'verified ')
		description: [ anOperation stepRuns first message printString ].
	self assert: (aHost fileAt: aFile) contents equals: 'the good contents'.
	^ anOperation
]

{ #category : 'examples - repair' }
GtLInstallReleaseRepairExamples >> aFailedUndoStaysPending [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 a failed undo stays pending'>
	| anInterrupted aTarget anOperation anUndo aReadBack |
	anInterrupted := self interruptedInstallReadBackAfterARestart.
	aTarget := anInterrupted value.
	anOperation := anInterrupted key.
	aTarget environment host
		writeJson: (Dictionary new
				at: 'key' put: 'another archive';
				at: 'state' put: 'complete';
				yourself)
		to: (GtLLocation root: 'images' path: 'gt-1/' , GtLFolderMarker fileName).
	anUndo := aTarget environment runner submit: (anOperation planUndoOn: aTarget).
	self assert: anUndo state equals: #failed.
	aReadBack := self readBack: anOperation on: aTarget.
	self assert: aReadBack repairedBy isNil.
	self
		assert: (aReadBack pendingUndo actions collect: [ :each | each value label ]) asArray
		equals: #('Delete <images>/gt-1').
	self
		assert: (aTarget environment runner submit: (anOperation planUndoOn: aTarget)) isRefused
				not.
	^ aReadBack
]

{ #category : 'examples - commit' }
GtLInstallReleaseRepairExamples >> aFailedUnpackIsUndoneThroughItsMarkerAndTheDownloadIsKept [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a failed unpack is undone through its marker and the download is kept'>
	| anEnvironment aTarget anOperation |
	anEnvironment := self environment.
	anEnvironment host failUnpackAfter: 1.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := anEnvironment runner submit: (self installPlanOn: aTarget).
	self assert: anOperation state equals: #failed.
	self assert: anOperation states equals: #(#done #done #done #failed #notRun).
	self
		assert: (anOperation stepRuns fourth undoText
				beginsWith: 'Delete <images>/gt-1 (done), Stop ''/usr/bin/ditto''').
	self
		deny: (anEnvironment host
				exists: (GtLLocation root: 'images' path: 'gt-1.unpack-exit')).
	self
		deny: (anEnvironment host exists: (GtLLocation root: 'images' path: 'gt-1')).
	self
		assert: (anEnvironment host exists: (GtLLocation root: 'downloads' path: 'v1.1.84.zip')).
	^ anOperation
]

{ #category : 'examples - download' }
GtLInstallReleaseRepairExamples >> aFlightsOwnNewLockIsNeverJudgedStaleInThisImage [
	"A flight's token is in flight before it tries the lock: another flight of this image that judges the new lock right after it was created (as when the owner is preempted there) finds its owner live and does not take it over."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 the lock of a running download is never taken over by another download of the same image'>
	| anEnvironment aFile aLock aFlight anotherFlight theJudgements |
	anEnvironment := self environment.
	aFile := anEnvironment host
			fileAt: (GtLLocation root: 'downloads' path: 'v1.1.84.zip.lock').
	aFile parent ensureCreateDirectory.
	theJudgements := OrderedCollection new.
	anotherFlight := GtLMakeOnce
			lock: (GtLLockFile on: aFile)
			host: anEnvironment host
			subject: 'download of v1.1.84.zip'.
	aLock := GtLExampleJudgedLock
			on: aFile
			judgedBy: [ :theContents | theJudgements add: (anotherFlight isStale: theContents) ].
	aFlight := GtLMakeOnce
			lock: aLock
			host: anEnvironment host
			subject: 'download of v1.1.84.zip'.
	self
		assert: (aFlight
				run: [ theJudgements add: #work ]
				unless: [ false ]
				step: nil
				timeout: 1 second).
	self assert: theJudgements asArray equals: #(false #work).
	self deny: aLock exists.
	^ aFlight
]

{ #category : 'examples - marker rule' }
GtLInstallReleaseRepairExamples >> aFolderNotUnpackedByThisActionIsNeverTouched [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a folder not unpacked by this action is never touched'>
	| anEnvironment aTarget aFolder anOperation |
	anEnvironment := self environment.
	aFolder := GtLLocation root: 'images' path: 'gt-1'.
	(anEnvironment host fileAt: aFolder) ensureCreateDirectory.
	(anEnvironment host fileAt: aFolder / 'GlamorousToolkit.image')
		writeStreamDo: [ :s | s nextPutAll: 'the user''s own image' ].
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := anEnvironment runner submit: (self installPlanOn: aTarget).
	self assert: anOperation state equals: #failed.
	self assert: anOperation states equals: #(#done #done #done #failed #notRun).
	self
		assert: anOperation stepRuns fourth message
		equals: 'gt-1 exists and was not unpacked from this archive: it is never overwritten'.
	self
		assert: (anEnvironment host fileAt: aFolder / 'GlamorousToolkit.image') contents
		equals: 'the user''s own image'.
	self
		assert: (anEnvironment host childNamesOf: aFolder)
		equals: #('GlamorousToolkit.image').
	^ anOperation
]

{ #category : 'examples - interrupted delete' }
GtLInstallReleaseRepairExamples >> aFolderThatCannotBeMarkedIsNotDeleted [
	"A delete from the trash that cannot write the deleting marker into the folder, neither as an atomic write nor in place, deletes nothing of it: it fails with both possible causes, and the Undo moves the folder back whole."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 a folder that cannot be marked as being deleted is not deleted: the delete fails, naming a full volume or a folder that cannot be written'>
	| aTarget aHost anOperation |
	aTarget := self interruptingEnvironment.
	aHost := aTarget environment host.
	aHost beReadOnly: true.
	anOperation := self deleteOfTheCopyOn: aTarget.
	aHost beReadOnly: false.
	self assert: anOperation state equals: #failed.
	self
		assert: (anOperation reason
				includesSubstring: ' as being deleted, so nothing of it was deleted (the volume may be full, or the folder may not be writable)')
		description: [ anOperation reason ].
	self
		assert: ((aHost childNamesOf: (GtLLocation root: 'images' path: 'gt-1-copy'))
				asSortedCollection asArray copyWithout: GtLFolderMarker fileName)
		equals: #('GlamorousToolkit.changes' 'GlamorousToolkit.image').
	^ anOperation
]

{ #category : 'examples - download' }
GtLInstallReleaseRepairExamples >> aLinuxHostWithoutCurlDownloadsWithWget [
	"A Linux without curl (a minimal Debian or Ubuntu) downloads with wget -O; the fake host plays it as the system would."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a Linux host downloads with curl where it is installed, else with wget'>
	| anEnvironment aTarget anOperation theDownloads |
	anEnvironment := self environmentOn: GtLHost linux vmSession: 'vm1'.
	anEnvironment host withoutProgram: '/usr/bin/curl'.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := anEnvironment runner submit: (self installPlanOn: aTarget).
	self assert: anOperation isDone description: [ anOperation summary ].
	theDownloads := anEnvironment host processes commands
			select: [ :each | each executable = '/usr/bin/wget' ].
	self assert: theDownloads size equals: 1.
	self assert: (theDownloads first arguments first: 2) equals: #('-q' '-O').
	self
		assert: (anEnvironment host fileAt: (GtLLocation root: 'downloads' path: 'v1.1.84.zip'))
				contents
		equals: self archiveContents.
	^ anOperation
]

{ #category : 'examples - download' }
GtLInstallReleaseRepairExamples >> aLinuxHostWithoutCurlOrWgetSaysWhatToInstall [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a Linux host with neither curl nor wget fails the download with what to install, and nothing is unpacked'>
	| anEnvironment aTarget anOperation |
	anEnvironment := self environmentOn: GtLHost linux vmSession: 'vm1'.
	anEnvironment host
		withoutProgram: '/usr/bin/curl';
		withoutProgram: '/usr/bin/wget'.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := anEnvironment runner submit: (self installPlanOn: aTarget).
	self assert: anOperation state equals: #failed.
	self
		assert: (anOperation reason
				includesSubstring: 'Downloading on Linux needs curl or wget: install one of them')
		description: [ anOperation reason ].
	self
		assert: (anEnvironment host childNamesOf: (GtLLocation root: 'images' path: '')) isEmpty.
	^ anOperation
]

{ #category : 'examples - restart' }
GtLInstallReleaseRepairExamples >> aLiveUnpackOfAnotherOperationIsNeverCleanedUp [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a live unpack of another operation is never cleaned up'>
	| anEnvironment aTarget aGate anOperation anOther aPlan aSecond |
	anEnvironment := self environment
			scheduler: GtLForkingScheduler new;
			yourself.
	aGate := Semaphore new.
	anEnvironment host unpackGate: aGate.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := anEnvironment runner submit: (self installPlanOn: aTarget).
	self
		waitUntil: [ (anEnvironment host
				fileAt: (GtLLocation root: 'images' path: 'gt-1/GlamorousToolkit.changes'))
				exists ].
	anOther := GtLImageOperationTarget
			id: 'workSession:shares-gt-1'
			environment: anEnvironment
			journal: (GtLJournal
					file: (anEnvironment host
							fileAt: (GtLLocation root: 'journals' path: 'shares-gt-1.jsonl')))
			factSource: (self factSourceIn: anEnvironment).
	anOther
		imageController: (GtLExampleLauncherImageController
				folder: (GtLLocation root: 'images' path: 'gt-1')
				environment: anEnvironment).
	aPlan := GtLExampleLauncherPlanner new
			planFor: (self installRequest: 'gt-1')
			on: anOther.
	aSecond := anEnvironment runner submit: aPlan.
	aSecond waitWithin: 3 seconds.
	self assert: aSecond state equals: #failed.
	self
		assert: aSecond reason
		equals: 'gt-1 is being unpacked by ' , anOperation id , ', which still runs'.
	anEnvironment host unpackGate: nil.
	aGate signal.
	self waitForTheEndOf: anOperation.
	self assert: anOperation isDone.
	^ aSecond
]

{ #category : 'examples - markers' }
GtLInstallReleaseRepairExamples >> aMarkerOfANewerFormatLeavesItsFolderUnmarked [
	"A marker is written with its format's version; one that a newer workbench wrote is no marker for this one, so its folder counts as unmarked: it is never deleted nor overwritten, and the marker is left in place."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 every JSON file the workbench writes declares its format: a folder marker carries its version, and a marker of a newer format leaves its folder unmarked'>
	| aTarget aHost aFolder aRecord |
	aTarget := self installedImage.
	aHost := aTarget environment host.
	aFolder := aHost fileAt: (GtLLocation root: 'images' path: 'gt-1').
	(GtLFolderMarker complete: 'installation.unpack' operation: 'launcher-vm0-7')
		writeIn: aFolder
		on: aHost.
	aRecord := aHost readJson: aFolder / GtLFolderMarker fileName.
	self assert: (aRecord at: 'formatVersion') equals: 1.
	self
		assert: ((GtLFolderMarker in: aFolder on: aHost) isOf: 'installation.unpack').
	aRecord at: 'formatVersion' put: 2.
	aHost writeJson: aRecord to: aFolder / GtLFolderMarker fileName.
	self assert: (GtLFolderMarker in: aFolder on: aHost) isNil.
	self assert: (aHost exists: aFolder / GtLFolderMarker fileName).
	^ aRecord
]

{ #category : 'examples - trash' }
GtLInstallReleaseRepairExamples >> aMoveToTheTrashThatDidNotHappenFails [
	"A move to a trash on another volume, or out of a folder it may not write, is refused by the system (one rename, which never copies): the move to the trash fails and names both causes, and the folder stays where it was."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a move to the trash that did not move the folder fails, and says that the trash must be on the volume of the folder'>
	| aHost anEnvironment aTarget anOperation |
	aHost := GtLExampleMoveFailingHost
			on: GtLHost macOS
			processes: GtLFakeProcesses new.
	anEnvironment := self exampleEnvironmentOn: aHost vmSession: 'vm1'.
	anEnvironment noteLeaseHolder: 'vm1'.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	(aHost fileAt: (GtLLocation root: 'images' path: 'gt-1/GlamorousToolkit.image'))
		ensureCreateFile.
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLMoveToTrashAction
								folder: (GtLLocation root: 'images' path: 'gt-1')
								trash: (GtLLocation root: 'images' path: 'trash')}).
	self assert: anOperation state equals: #failed.
	self
		assert: (anOperation reason
				includesSubstring: '<images>/gt-1 was not moved into the trash <images>/trash: the system refused the rename. A move never copies: the trash must be on the volume of the folder, and the folder''s parent and the trash must be writable (')
		description: [ anOperation reason ].
	self
		assert: (aHost exists: (GtLLocation root: 'images' path: 'gt-1/GlamorousToolkit.image')).
	^ anOperation
]

{ #category : 'examples - interrupted delete' }
GtLInstallReleaseRepairExamples >> aPlanAgainAfterACutRightAfterTheMoveDeletesFromTheTrash [
	"The image dies right after it moved the folder into the trash, before it journaled the move's output: Plan again finds the folder that the operation it repairs put into the trash, as the move's output, and deletes it from there."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 Plan again of a Delete cut right after its move to the trash deletes the folder from the trash'>
	| aTarget aHost anOperation aReadBack aRepair |
	aTarget := self interruptingEnvironment.
	aHost := aTarget environment host.
	aHost afterRename: [ aTarget journal writePolicy: [ 'this image is gone' ] ].
	anOperation := self deleteOfTheCopyOn: aTarget.
	aHost afterRename: nil.
	aReadBack := self readBack: anOperation afterACutOf: aTarget.
	self assert: aReadBack key isInterrupted.
	self
		assert: (aHost childNamesOf: (GtLLocation root: 'images' path: 'trash'))
		equals: {'gt-1-copy-' , anOperation id}.
	aRepair := aReadBack value environment runner
			submit: (aReadBack key planAgainOn: aReadBack value).
	self assert: aRepair isDone description: [ aRepair summary ].
	self assert: aRepair states equals: #(#skipped #done).
	self
		assert: aRepair stepRuns first check reason
		equals: '<images>/gt-1-copy is in the trash as <images>/trash/gt-1-copy-'
				, anOperation id , ', where the operation this one repairs moved it'.
	self
		assert: (aHost childNamesOf: (GtLLocation root: 'images' path: 'trash')) isEmpty.
	^ aRepair
]

{ #category : 'examples - download' }
GtLInstallReleaseRepairExamples >> aRunningDownloadShowsTheMegabytesItGotSoFar [
	"While curl downloads, the step shows the megabytes of its part file so far: the size of the release is known only once it ended."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a running download shows the megabytes it got so far'>
	| anEnvironment aTarget anOperation aDownloads aStep |
	anEnvironment := self
			environmentOn: GtLHost macOS
			processes: GtLFakeProcesses new
			vmSession: 'vm1'.
	anEnvironment scheduler: GtLForkingScheduler new.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aDownloads := GtLLocation root: 'downloads' path: ''.
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLDownloadAction
								url: self releaseUrl
								sha256: self archiveSha
								file: aDownloads / 'v1.1.84.zip'}).
	aStep := anOperation stepRuns first.
	[ self waitUntil: [ anEnvironment host processes runningProcesses notEmpty ].
	(anEnvironment host fileAt: aDownloads / ('v1.1.84.zip.part-' , anOperation id))
		writeStreamDo: [ :aStream | aStream nextPutAll: (String new: 3 * 1048576 withAll: $z) ].
	self waitUntil: [ aStep progressText = '3 MB' ] ]
		ensure: [ anOperation cancel.
			self waitForTheEndOf: anOperation ].
	^ anOperation
]

{ #category : 'examples - trash' }
GtLInstallReleaseRepairExamples >> aTrashedFolderIsNeverMovedBackOverAFolderInItsPlace [
	"gt-1 went to the trash, and a later step made a folder of that name again before the operation failed: the undo does not move the trashed folder over it, so both stay, and the undo stays pending."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 the undo of a move to the trash never moves the folder back over a folder in its place'>
	| aTarget anEnvironment anImage anOperation |
	aTarget := self installedImage.
	anEnvironment := aTarget environment.
	anImage := GtLLocation root: 'images' path: 'gt-1'.
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLMoveToTrashAction
								folder: anImage
								trash: (GtLLocation root: 'images' path: 'trash').
							GtLBlockAction
								label: 'Another gt-1 is made'
								do: [ :aStep | 
									aStep host ensureFolder: (aStep fileAt: anImage).
									aStep host
										writeJson: Dictionary new
										to: (aStep fileAt: anImage / 'other.json') ].
							GtLExampleFailAction reason: 'the image did not start'}).
	self assert: anOperation state equals: #failed.
	self
		assert: (anOperation stepRuns first undoText
				beginsWith: 'Move <images>/gt-1 back from the trash (impossible')
		description: [ anOperation stepRuns first undoText ].
	self assert: (anEnvironment host childNamesOf: anImage) equals: #('other.json').
	self
		assert: (anEnvironment host
				exists: (GtLLocation
						root: 'images'
						path: 'trash/gt-1-' , anOperation id , '/GlamorousToolkit.image')).
	self assert: anOperation pendingUndo actions size equals: 1.
	^ anOperation
]

{ #category : 'examples - download' }
GtLInstallReleaseRepairExamples >> aWaitForADownloadEndsWhenItsOwnerIsGone [
	"The owner of a download's lock went away without removing it (its image died during the wait): the poller judges the lock again about once a second, finds its owner stale, takes the lock over and downloads, without waiting for the timeout."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a download that waits for another download of the file takes the lock over once its owner is gone'>
	| anEnvironment aTarget aLock anOperation |
	anEnvironment := self forkingEnvironment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aLock := self holdTheDownloadLockOn: anEnvironment as: 'a runner that stops'.
	[ GtLMakeOnce
		running: 'a runner that stops'
		during: [ anOperation := anEnvironment runner submit: (self installPlanOn: aTarget).
			self
				waitUntil: [ anOperation stepRuns second message
						= 'another download of v1.1.84.zip is running' ] ].
	self waitForTheEndOf: anOperation ]
		ifCurtailed: [ anOperation ifNotNil: [ anOperation cancel ] ].
	self assert: anOperation isDone description: [ anOperation summary ].
	self deny: aLock exists.
	self
		assert: (anEnvironment host changes
				anySatisfy: [ :each | (each at: 'intent') = 'downloadFile' ]).
	^ anOperation
]

{ #category : 'examples - repair' }
GtLInstallReleaseRepairExamples >> afterARestartPlanAgainCleansUpAndFinishes [
	"The half-unpacked folder holds a file the archive does not have (a file the cut left half written): Plan again cleans the folder up before it unpacks again, so the installation holds only the release."

	<gtExample>
	<return: #GtLOperation>
	<gtLRequirement: 'agent-workbench/request-17.2 after a restart plan again cleans up and finishes'>
	| anInterrupted aTarget aPlan anOperation aFolder |
	anInterrupted := self interruptedInstallReadBackAfterARestart.
	aTarget := anInterrupted value.
	aFolder := GtLLocation root: 'images' path: 'gt-1'.
	(aTarget environment host fileAt: aFolder / 'half-written.tmp')
		writeStreamDo: [ :s | s nextPutAll: 'cut' ].
	aPlan := anInterrupted key planAgainOn: aTarget.
	self deny: aPlan id = anInterrupted key id.
	anOperation := aTarget environment runner submit: aPlan.
	self assert: anOperation isDone.
	self assert: anOperation states equals: #(#done #skipped #done #done #done).
	self
		assert: anOperation stepRuns fourth check reason
		equals: 'an unpack of this archive was interrupted: it is cleaned up and done again'.
	self
		assert: (aTarget environment host childNamesOf: aFolder)
		equals: {GtLFolderMarker fileName.
				'GlamorousToolkit.changes'.
				'GlamorousToolkit.image'.
				'installation.json'}.
	^ anOperation
]

{ #category : 'examples - repair' }
GtLInstallReleaseRepairExamples >> afterARestartUndoRemovesTheHalfUnpackedFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 after a restart undo removes the half unpacked folder'>
	| anInterrupted aTarget anUndoPlan anUndo |
	anInterrupted := self interruptedInstallReadBackAfterARestart.
	aTarget := anInterrupted value.
	anUndoPlan := anInterrupted key planUndoOn: aTarget.
	self
		assert: (anUndoPlan steps collect: [ :each | each label ]) asArray
		equals: #('Undo: Delete <images>/gt-1').
	anUndo := aTarget environment runner submit: anUndoPlan.
	self assert: anUndo isDone.
	self assert: anUndo states equals: #(#done).
	self
		deny: (aTarget environment host exists: (GtLLocation root: 'images' path: 'gt-1')).
	self
		assert: (aTarget environment host
				exists: (GtLLocation root: 'downloads' path: 'v1.1.84.zip')).
	^ anUndo
]

{ #category : 'examples - interrupted delete' }
GtLInstallReleaseRepairExamples >> anUndoCutWhileItDeletesIsFinishedAfterARestart [
	"The image dies while the undo of a copy deletes it: the copy is half deleted, but marked as deleting by its operation, so the Undo of the next VM session finishes it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a delete through the marker cut half way is finished by the Undo after a restart'>
	| aTarget aHost anEnvironment anOperation aReadBack anUndo aCopy |
	aTarget := self interruptingEnvironment.
	anEnvironment := aTarget environment.
	aHost := anEnvironment host.
	aCopy := GtLLocation root: 'images' path: 'gt-1-copy2'.
	aHost
		refuse: 'GlamorousToolkit.image'
		then: [ aTarget journal writePolicy: [ 'this image is gone' ] ].
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLCopyTreeAction
								source: (GtLLocation root: 'images' path: 'gt-1-copy')
								target: aCopy.
							GtLExampleFailAction reason: 'the image did not start'}).
	aHost refuse: nil then: nil.
	aReadBack := self readBack: anOperation afterACutOf: aTarget.
	self assert: aReadBack key isInterrupted.
	self
		assert: (aHost childNamesOf: aCopy)
		equals: {GtLFolderMarker fileName.
				'GlamorousToolkit.image'}.
	anUndo := aReadBack value environment runner
			submit: (aReadBack key planUndoOn: aReadBack value).
	self assert: anUndo isDone description: [ anUndo summary ].
	self deny: (aHost exists: aCopy).
	^ anUndo
]

{ #category : 'examples - repair' }
GtLInstallReleaseRepairExamples >> anUndoNeverDeletesAFolderUnpackedAgainByAnotherOperation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 an undo never deletes a folder unpacked again by another operation'>
	| anInterrupted aTarget anOperation theUndo aRepair aLateUndo |
	anInterrupted := self interruptedInstallReadBackAfterARestart.
	aTarget := anInterrupted value.
	anOperation := anInterrupted key.
	theUndo := anOperation pendingUndo actions
			collect: [ :each | each value ]
			thenSelect: [ :each | each class = GtLDeleteMarkedFolderAction ].
	aRepair := aTarget environment runner
			submit: (anOperation planAgainOn: aTarget).
	self assert: aRepair isDone.
	aLateUndo := aTarget environment runner
			submit: (self planOn: aTarget with: theUndo).
	self assert: aLateUndo isDone.
	self assert: aLateUndo states equals: #(#skipped).
	self
		assert: aLateUndo stepRuns first check reason
		equals: 'gt-1 was made again by ' , aRepair id printString
				, ': it is not this undo''s to delete'.
	self
		assert: (aTarget environment host
				exists: (GtLLocation root: 'images' path: 'gt-1/GlamorousToolkit.image')).
	^ aLateUndo
]

{ #category : 'examples - repair' }
GtLInstallReleaseRepairExamples >> anUndoRunsOnceAndIsNotUndone [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 an undo runs once and is not undone'>
	| anInterrupted aTarget anOperation anUndo aSecond anUndoOfTheUndo |
	anInterrupted := self interruptedInstallReadBackAfterARestart.
	aTarget := anInterrupted value.
	anOperation := anInterrupted key.
	anUndo := aTarget environment runner submit: (anOperation planUndoOn: aTarget).
	self assert: anUndo isDone.
	self assert: anUndo plan repairs equals: anOperation id.
	self
		assert: (self readBack: anOperation on: aTarget) pendingUndo actions isEmpty.
	aSecond := aTarget environment runner submit: (anOperation planUndoOn: aTarget).
	self
		assert: aSecond reason
		equals: anOperation label , ' was repaired by ' , anUndo label , ' (' , anUndo id , ')'.
	anUndoOfTheUndo := aTarget environment runner
			submit: (anUndo planUndoOn: aTarget).
	self
		assert: anUndoOfTheUndo reason
		equals: anUndo label , ' is a repair: repair ' , anOperation label , ' instead'.
	^ aSecond
]

{ #category : 'examples - interrupted delete' }
GtLInstallReleaseRepairExamples >> anUndoStoppedByALockedFileFinishesOnceTheFileCanGo [
	"The undo of a copy stops at a locked file: the copy keeps its marker, written as deleting before the first entry went (the marker goes last), so a second Undo, once the file can go, finishes the delete."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a delete through the marker that stops half way leaves the folder marked, so another Undo finishes it'>
	| aTarget aHost anEnvironment anOperation aMarker anUndo aCopy |
	aTarget := self interruptingEnvironment.
	anEnvironment := aTarget environment.
	aHost := anEnvironment host.
	aCopy := GtLLocation root: 'images' path: 'gt-1-copy2'.
	aHost refuse: 'GlamorousToolkit.image' then: [  ].
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLCopyTreeAction
								source: (GtLLocation root: 'images' path: 'gt-1-copy')
								target: aCopy.
							GtLExampleFailAction reason: 'the image did not start'}).
	self assert: anOperation state equals: #failed.
	self
		assert: (anOperation stepRuns first undoText
				beginsWith: 'Delete ' , aCopy printString , ' (failed')
		description: [ anOperation stepRuns first undoText ].
	aMarker := GtLFolderMarker in: (aHost fileAt: aCopy) on: aHost.
	self assert: aMarker isDeleting.
	self assert: aMarker operationId equals: anOperation id.
	aHost refuse: nil then: nil.
	anUndo := anEnvironment runner submit: (anOperation planUndoOn: aTarget).
	self assert: anUndo isDone description: [ anUndo summary ].
	self deny: (aHost exists: aCopy).
	self
		assert: (aHost
				exists: (GtLLocation root: 'images' path: 'gt-1-copy/GlamorousToolkit.image')).
	^ anUndo
]

{ #category : 'fixtures' }
GtLInstallReleaseRepairExamples >> deleteOfTheCopyOn: aTarget [
	^ aTarget environment runner
		submit: (GtLExampleTrashPlanner new
				planFor: (Dictionary new
						at: 'folder' put: 'gt-1-copy';
						yourself)
				on: aTarget)
]

{ #category : 'examples - repair' }
GtLInstallReleaseRepairExamples >> interruptedOperationReadBackShowsItsPendingUndo [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 agent-workbench/request-4.8 an operation read back interrupted shows the states of its steps and its pending undo'>
	| anInterrupted anOperation |
	anInterrupted := self interruptedInstallReadBackAfterARestart.
	anOperation := anInterrupted key.
	self assert: anOperation state equals: #interrupted.
	self
		assert: anOperation states
		equals: #(#done #skipped #done #interrupted #notRun).
	self
		assert: (anOperation pendingUndo actions collect: [ :each | each value class ]) asArray
		equals: {GtLDeleteMarkedFolderAction}.
	^ anOperation
]

{ #category : 'fixtures' }
GtLInstallReleaseRepairExamples >> interruptingEnvironment [
	"vm1 on a fake host that can stop a delete half way or act after a rename (GtLExampleInterruptingHost), whose processes play the files commands, with the planners of the example launcher; <images>/gt-1-copy holds a complete copy."

	| aHost anEnvironment aTarget aCopy |
	aHost := GtLExampleInterruptingHost
			on: GtLHost macOS
			processes: (GtLFakeProcesses new
					playFileCommands;
					yourself).
	anEnvironment := self exampleEnvironmentOn: aHost vmSession: 'vm1'.
	anEnvironment noteLeaseHolder: 'vm1'.
	anEnvironment
		register: GtLExampleLauncherPlanner new;
		register: GtLExampleTrashPlanner new.
	aCopy := aHost fileAt: (GtLLocation root: 'images' path: 'gt-1-copy').
	aCopy ensureCreateDirectory.
	(GtLFolderMarker complete: 'installation.copyTree' operation: 'launcher-vm0-1')
		writeIn: aCopy
		on: aHost.
	aCopy / 'GlamorousToolkit.changes'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'changes' ].
	aCopy / 'GlamorousToolkit.image'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'image' ].
	aTarget := self installation: 'gt-1' in: anEnvironment.
	^ aTarget
]

{ #category : 'examples - marker rule' }
GtLInstallReleaseRepairExamples >> oneDownloadOfAFileRunsAtATime [
	"While another runner of this image holds the download of the file (the make-once on its lock), the download step waits; it then finds the file verified and downloads nothing."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 one download of a file runs at a time across the runners and images that share its folder: a download that waited for another finds the file verified and downloads nothing'>
	| anEnvironment aTarget aLock anOperation |
	anEnvironment := self forkingEnvironment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aLock := self holdTheDownloadLockOn: anEnvironment as: 'another runner'.
	GtLMakeOnce
		running: 'another runner'
		during: [ anOperation := anEnvironment runner submit: (self installPlanOn: aTarget).
			self
				waitUntil: [ anOperation stepRuns second message
						= 'another download of v1.1.84.zip is running' ].
			self cacheTheReleaseOn: anEnvironment host.
			aLock deleteIf: [ :theOwner | true ] ].
	self waitForTheEndOf: anOperation.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		deny: (anEnvironment host changes
				anySatisfy: [ :each | (each at: 'intent') = 'downloadFile' ]).
	^ anOperation
]

{ #category : 'examples - repair' }
GtLInstallReleaseRepairExamples >> planAgainOfAKindNoPlannerReadsIsARefusedPlan [
	"Plan again of an operation whose kind no planner of this image reads (a client kind whose package is not loaded) answers a plan refused with that reason, as an Undo or Accept as is that cannot run does; submitted, the runner refuses it with the same text."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 Plan again of a kind no planner reads is a refused plan'>
	| anInterrupted aTarget anOperation aPlan aRefused |
	anInterrupted := self interruptedInstallReadBackAfterARestart.
	aTarget := anInterrupted value.
	anOperation := anInterrupted key.
	anOperation plan kindKey: 'example.kindOfAPackageNotLoaded'.
	aPlan := anOperation planAgainOn: aTarget.
	self
		assert: aPlan refusal
		equals: 'no planner reads the kind ''example.kindOfAPackageNotLoaded'' in this image'.
	self assert: aPlan repairs equals: anOperation id.
	aRefused := aTarget environment runner submit: aPlan.
	self assert: aRefused isRefused.
	self assert: aRefused reason equals: aPlan refusal.
	^ aPlan
]

{ #category : 'examples - repair' }
GtLInstallReleaseRepairExamples >> planAgainRepairsSoUndoIsRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.2 plan again repairs so undo is refused'>
	| anInterrupted aTarget anOperation aRepair aReadBack aRefused |
	anInterrupted := self interruptedInstallReadBackAfterARestart.
	aTarget := anInterrupted value.
	anOperation := anInterrupted key.
	aRepair := aTarget environment runner
			submit: (anOperation planAgainOn: aTarget).
	self assert: aRepair isDone.
	aReadBack := self readBack: anOperation on: aTarget.
	self assert: aReadBack repairedBy id equals: aRepair id.
	self assert: aReadBack pendingUndo actions isEmpty.
	aRefused := aTarget environment runner
			submit: (anOperation planUndoOn: aTarget).
	self assert: aRefused isRefused.
	self
		assert: aRefused reason
		equals: anOperation label , ' was repaired by ' , aRepair label , ' (' , aRepair id
				, ')'.
	self
		assert: (aTarget environment host
				exists: (GtLLocation root: 'images' path: 'gt-1/GlamorousToolkit.image')).
	^ aRefused
]

{ #category : 'fixtures' }
GtLInstallReleaseRepairExamples >> readBack: anOperation afterACutOf: aTarget [
	"The operation as vm2 reads it back from the journal, once vm1 is gone, and vm2's target."

	| aSecond aRestarted |
	aSecond := self secondImageOn: aTarget environment.
	aSecond noteLeaseHolder: 'vm2'.
	aSecond register: GtLExampleTrashPlanner new.
	aRestarted := self installation: 'gt-1' in: aSecond.
	^ (aRestarted journal operationAt: anOperation id) -> aRestarted
]

{ #category : 'fixtures' }
GtLInstallReleaseRepairExamples >> readBackOf: anAction cutWhileItsCommandRuns: aBlock [
	"vm1 runs anAction on processes that do not play its command, and dies while the command runs, once the stop of the command is journaled, in the journal file too (record: adds a line to the operation's events before it writes its bytes); aBlock (the host and the operation) then plays what the orphaned command did before it ended. <images>/gt-1 holds an image. Answers the operation as vm2 reads it back, and vm2's target."

	| anEnvironment aTarget anOperation |
	anEnvironment := self
			environmentOn: GtLHost macOS
			processes: GtLFakeProcesses new
			vmSession: 'vm1'.
	anEnvironment scheduler: GtLForkingScheduler new.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	(anEnvironment host fileAt: (GtLLocation root: 'images' path: 'gt-1'))
		ensureCreateDirectory.
	(anEnvironment host
		fileAt: (GtLLocation root: 'images' path: 'gt-1/GlamorousToolkit.image'))
		writeStreamDo: [ :aStream | aStream nextPutAll: 'image' ].
	anOperation := anEnvironment runner
			submit: (self planOn: aTarget with: {anAction}).
	[ self
		waitUntil: [ (anOperation pendingUndo ownActions
				anySatisfy: [ :each | each value stopsProcessTree ])
				and: [ (self undosOf: anOperation inTheJournalOf: aTarget)
						= (anOperation events count: [ :each | each name = #undoRecorded ]) ] ].
	aTarget journal writePolicy: [ 'this image is gone' ].
	anOperation terminate.
	self waitForTheEndOf: anOperation ] ifCurtailed: [ anOperation cancel ].
	aBlock value: anEnvironment host value: anOperation.
	anEnvironment host processes runningProcesses do: [ :each | each kill ].
	^ self readBack: anOperation afterACutOf: aTarget
]

{ #category : 'examples - marker rule' }
GtLInstallReleaseRepairExamples >> theUndoOfACommandReadBackAfterARestartNeverSignalsAGroupByItsGonePid [
	"The image died while cp copied, and the wrapper of the command ended since. After the restart a process group whose id is the wrapper's pid cannot be told from another program's (the OS gives a free pid to the leader of a new group, whose members outlive it): the Undo read back stops only processes it confirms by pid and start time, and leaves that group alone."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 the undo of a long command read back after a restart never signals a process group by the pid of its gone wrapper: it stops only processes confirmed by pid and start time'>
	| aReadBack aHost aStop anOther anUndo aCopy |
	aCopy := GtLLocation root: 'images' path: 'gt-1-copy'.
	aReadBack := self
			readBackOf: (GtLCopyTreeAction
					source: (GtLLocation root: 'images' path: 'gt-1')
					target: aCopy)
			cutWhileItsCommandRuns: [ :theHost :anOperation | (theHost fileAt: aCopy) ensureCreateDirectory ].
	aHost := aReadBack value environment host.
	aStop := (aReadBack key pendingUndo actions
			detect: [ :each | each value stopsProcessTree ]) value.
	anOther := (aHost processes add: 'mds' arguments: '/usr/libexec/mds')
			processGroup: aStop pid;
			yourself.
	anUndo := aReadBack value environment runner
			submit: (aReadBack key planUndoOn: aReadBack value).
	self assert: anUndo isDone description: [ anUndo summary ].
	self assert: anOther signals isEmpty.
	self assert: anOther isRunning.
	self deny: (aHost exists: aCopy).
	^ anUndo
]

{ #category : 'examples - marker rule' }
GtLInstallReleaseRepairExamples >> theUndoOfACopyCutWhileItRanDeletesTheCopyAndItsExitFile [
	"The image died while cp copied; the orphaned command finished the copy, and its shell wrote the exit file beside the copy. The Undo read back after the restart deletes the copy through its marker, and its exit file with it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 the undo of a folder made under the marker rule deletes the exit file of its command too'>
	| aReadBack aHost anUndo aSource aCopy |
	aSource := GtLLocation root: 'images' path: 'gt-1'.
	aCopy := GtLLocation root: 'images' path: 'gt-1-copy'.
	aReadBack := self
			readBackOf: (GtLCopyTreeAction source: aSource target: aCopy)
			cutWhileItsCommandRuns: [ :theHost :anOperation | 
				(theHost fileAt: aCopy / 'GlamorousToolkit.image')
					writeStreamDo: [ :aStream | aStream nextPutAll: 'image' ].
				(theHost
					fileAt: (GtLLocation root: 'images' path: 'gt-1-copy.copyTree-exit'))
					writeStreamDo: [ :aStream | aStream print: 0 ] ].
	aHost := aReadBack value environment host.
	anUndo := aReadBack value environment runner
			submit: (aReadBack key planUndoOn: aReadBack value).
	self assert: anUndo isDone description: [ anUndo summary ].
	self
		assert: (aHost childNamesOf: (GtLLocation root: 'images' path: ''))
		equals: #('gt-1').
	^ anUndo
]

{ #category : 'examples - interrupted delete' }
GtLInstallReleaseRepairExamples >> theUndoOfACopyOnAFullVolumeDeletesIt [
	"The copy is done when its volume fills up, and the next step fails: its undo cannot write the deleting marker through a temporary file, so it writes it over the marker in place, then deletes the copy."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a delete through the marker that stops half way leaves the folder marked, so another Undo finishes it'>
	| aTarget aHost anOperation aCopy |
	aTarget := self interruptingEnvironment.
	aHost := aTarget environment host.
	aCopy := GtLLocation root: 'images' path: 'gt-1-copy2'.
	GtLExampleHookAction
		hook: 'theUndoOfACopyOnAFullVolumeDeletesIt'
		do: [ :aStep | aHost beFull: true ].
	[ anOperation := aTarget environment runner
			submit: (self
					planOn: aTarget
					with: {GtLCopyTreeAction
								source: (GtLLocation root: 'images' path: 'gt-1-copy')
								target: aCopy.
							GtLExampleHookAction
								hook: 'theUndoOfACopyOnAFullVolumeDeletesIt'
								undo: nil.
							GtLExampleFailAction reason: 'the image did not start'}) ]
		ensure: [ GtLExampleHookAction hooks
				removeKey: 'theUndoOfACopyOnAFullVolumeDeletesIt'
				ifAbsent: [  ] ].
	self assert: anOperation state equals: #failed.
	self
		assert: anOperation stepRuns last message
		equals: 'the image did not start'.
	self assert: aHost isFull.
	self
		assert: (anOperation stepRuns first undoText
				beginsWith: 'Delete ' , aCopy printString , ' (done')
		description: [ anOperation stepRuns first undoText ].
	self deny: (aHost exists: aCopy).
	^ anOperation
]

{ #category : 'examples - download' }
GtLInstallReleaseRepairExamples >> theUndoOfADownloadCutWhileItRanDeletesItsPartAndExitFiles [
	"The image died while curl downloaded; the orphaned command went on, wrote some more of its part file, and its shell wrote the exit file as it ended. The Undo read back after the restart deletes the part, exit and process files, which the stop of the command names."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 the undo of a download cut while it ran deletes its part, exit and process files'>
	| aReadBack aHost anUndo aDownloads |
	aDownloads := GtLLocation root: 'downloads' path: ''.
	aReadBack := self
			readBackOf: (GtLDownloadAction
					url: self releaseUrl
					sha256: self archiveSha
					file: aDownloads / 'v1.1.84.zip')
			cutWhileItsCommandRuns: [ :theHost :anOperation | 
				(theHost fileAt: aDownloads / ('v1.1.84.zip.part-' , anOperation id))
					writeStreamDo: [ :aStream | aStream nextPutAll: 'half a release' ].
				(theHost fileAt: aDownloads / ('v1.1.84.zip.exit-' , anOperation id))
					writeStreamDo: [ :aStream | aStream print: 143 ] ].
	aHost := aReadBack value environment host.
	self assert: aReadBack key isInterrupted.
	anUndo := aReadBack value environment runner
			submit: (aReadBack key planUndoOn: aReadBack value).
	self assert: anUndo isDone description: [ anUndo summary ].
	self
		assert: ((aHost childNamesOf: aDownloads)
				noneSatisfy: [ :each | 
					(each includesSubstring: '.part-')
						or: [ (each includesSubstring: '.exit-') or: [ each includesSubstring: '.process-' ] ] ])
		description: [ (aHost childNamesOf: aDownloads) printString ].
	^ anUndo
]

{ #category : 'examples - room' }
GtLInstallReleaseRepairExamples >> tooLittleRoomFailsTheGuardBeforeAnythingChanges [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 too little room on the volume fails the room check, the guard, before anything changes'>
	| anEnvironment aTarget anOperation |
	anEnvironment := self environment.
	anEnvironment host freeBytes: 1024 * 1024.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := anEnvironment runner submit: (self installPlanOn: aTarget).
	self assert: anOperation state equals: #failed.
	self
		assert: anOperation states
		equals: #(#failed #notRun #notRun #notRun #notRun).
	self
		assert: (anOperation reason
				includesSubstring: 'not enough disk space for an image: 1 MB free under')
		description: [ anOperation reason ].
	self
		assert: (anEnvironment host changes
				allSatisfy: [ :each | (each at: 'intent') = 'replaceFile' ]).
	self
		assert: (anEnvironment host childNamesOf: (GtLLocation root: 'images' path: '')) isEmpty.
	^ anOperation
]

{ #category : 'private' }
GtLInstallReleaseRepairExamples >> undosOf: anOperation inTheJournalOf: aTarget [
	"How many undoRecorded lines of anOperation the journal file of aTarget holds: what a restart reads back."

	^ aTarget journal events
		count: [ :each | each operationId = anOperation id and: [ each name = #undoRecorded ] ]
]
