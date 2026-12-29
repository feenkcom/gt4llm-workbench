"
I test that a launcher can be written on the operation core alone, with the actions this package ships.

The launcher writes only its own planner, image controller, record action and fact source; it installs GT images into folders of a fake host and starts and stops them ({{gtClass:GtLExampleLauncherPlanner}}, {{gtClass:GtLExampleLauncherImageController}}, {{gtClass:GtLExampleRecordInstallationAction}}). The examples cover:
- the install: it installs an image, an install again downloads and unpacks nothing, and no file is left beside the user's folders ({{gtMethod:GtLLauncherExamples>>#launcherInstallsAnImageWithItsOwnPlannerControllerAndFactSource}})
- the install's limits: the room check looks at the volume of the images root, and the generic actions ask the host only generic intents
- the start with the generic image controller ({{gtClass:GtLImageController}}): it takes the installation lock, refuses a second image of the installation, and fails when its process ends at once, also without an installation lock ({{gtMethod:GtLLauncherExamples>>#launcherStartsAndQuitsItsImageWithTheGenericController}})
- the stop: a quit sends TERM, and a kill goes only to a confirmed image
- the copy: it holds its own marker, puts each entry at its relative path and shows the bytes it copied while its command runs
- undo: a copy and a move to the trash are undone when a later step fails, and the move back is one rename ({{gtMethod:GtLLauncherExamples>>#copyAndTrashAreUndoneWhenALaterStepFails}})
- long commands: a failed liveness read is read again, a command that ends without its exit code fails at once, and a killed wrapper's process group is stopped before the step fails

{{gtExample:GtLLauncherExamples>>#launcherInstallsAnImageWithItsOwnPlannerControllerAndFactSource|codeExpanded=false|previewExpanded=true|previewShow=#gtStepsFor:|previewHeight=250}}

{{gtExample:GtLLauncherExamples>>#copyAndTrashAreUndoneWhenALaterStepFails|codeExpanded=false|previewExpanded=true|previewShow=#gtStepsFor:|previewHeight=250}}
"
Class {
	#name : 'GtLLauncherExamples',
	#superclass : 'GtLInstallReleaseExampleFixtures',
	#category : 'Gt4Llm-Operations-Images-Examples-Images',
	#package : 'Gt4Llm-Operations-Images-Examples',
	#tag : 'Images'
}

{ #category : 'examples' }
GtLLauncherExamples >> aCopyHoldsItsOwnMarkerNotTheSources [
	"The copy clones the source's entries but its marker: the copy's marker names the copy, so its undo deletes only the copy, and the source's undo only the source."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a copy holds its own marker: the source''s marker is not copied'>
	| aTarget anEnvironment aCopy anOperation aMarker |
	aTarget := self installedImage.
	anEnvironment := aTarget environment.
	aCopy := GtLLocation root: 'images' path: 'gt-1-copy'.
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLCopyTreeAction
								source: (GtLLocation root: 'images' path: 'gt-1')
								target: aCopy}).
	self assert: anOperation isDone description: [ anOperation summary ].
	aMarker := GtLFolderMarker
			in: (anEnvironment fileAt: aCopy)
			on: anEnvironment host.
	self assert: aMarker isComplete.
	self assert: aMarker key equals: anOperation plan steps first action key.
	self assert: aMarker operationId equals: anOperation id.
	self
		assert: (anEnvironment host childNamesOf: aCopy)
		equals: (anEnvironment host childNamesOf: (GtLLocation root: 'images' path: 'gt-1')).
	self
		assert: (anEnvironment host childNamesOf: (GtLLocation root: 'images' path: ''))
		equals: #('gt-1' 'gt-1-copy').
	^ anOperation
]

{ #category : 'examples' }
GtLLauncherExamples >> aCopyOfSomeEntriesPutsEachAtItsRelativePath [
	"A copy of some entries of a folder: each entry, also one deeper in the source, lands at its relative path in the copy, with one clone command per folder that receives entries."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 a copy of chosen entries puts each at its relative path'>
	| aTarget anEnvironment aSource aCopy anOperation theClones |
	aTarget := self installedImage.
	anEnvironment := aTarget environment.
	aSource := GtLLocation root: 'images' path: 'gt-1'.
	aCopy := GtLLocation root: 'images' path: 'gt-1-copy'.
	(anEnvironment host fileAt: aSource / 'pharo-local' / 'iceberg')
		ensureCreateDirectory.
	(anEnvironment host fileAt: aSource / 'pharo-local' / 'iceberg' / 'HEAD')
		writeStreamDo: [ :s | s nextPutAll: 'a repository' ].
	(anEnvironment host fileAt: aSource / 'pharo-local' / 'package-cache')
		ensureCreateDirectory.
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLCopyTreeAction
								source: aSource
								target: aCopy
								entries: #('GlamorousToolkit.image' 'pharo-local/iceberg')}).
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (anEnvironment host childNamesOf: aCopy) asSortedCollection asArray
		equals: {'.folder-marker.json'.
				'GlamorousToolkit.image'.
				'pharo-local'}.
	self
		assert: (anEnvironment host childNamesOf: aCopy / 'pharo-local')
		equals: #('iceberg').
	self
		assert: (anEnvironment host fileAt: aCopy / 'pharo-local' / 'iceberg' / 'HEAD') contents
		equals: 'a repository'.
	theClones := anEnvironment host processes commands
			select: [ :each | each executable = '/bin/cp' ].
	self assert: theClones size equals: 2.
	^ anOperation
]

{ #category : 'examples' }
GtLLauncherExamples >> aCopyShowsTheBytesItCopiedWhileItsCommandRuns [
	"While the clone command of a copy runs, the copy's step shows the bytes its target holds so far against the bytes of the source's entries, so a plain copy of a large file shows how far it got. The fake processes here do not play the command: the example writes the target as cp would, then the exit code."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.1 while the copy command of an installation runs, its step shows the bytes copied so far'>
	| anEnvironment aTarget aSource aCopy anOperation aStep aCopiedImage |
	anEnvironment := self
			environmentOn: GtLHost macOS
			processes: GtLFakeProcesses new
			vmSession: 'vm1'.
	anEnvironment scheduler: GtLForkingScheduler new.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aSource := GtLLocation root: 'images' path: 'gt-1'.
	aCopy := GtLLocation root: 'images' path: 'gt-1-copy'.
	(anEnvironment host fileAt: aSource) ensureCreateDirectory.
	(GtLFolderMarker complete: 'installation.unpack' operation: 'launcher-vm0-1')
		writeIn: (anEnvironment host fileAt: aSource)
		on: anEnvironment host.
	(anEnvironment host fileAt: aSource / 'GlamorousToolkit.image')
		writeStreamDo: [ :aStream | aStream nextPutAll: (String new: 600 withAll: $i) ].
	(anEnvironment host fileAt: aSource / 'GlamorousToolkit.changes')
		writeStreamDo: [ :aStream | aStream nextPutAll: (String new: 400 withAll: $c) ].
	anOperation := anEnvironment runner
			submit: (self planOn: aTarget with: {GtLCopyTreeAction source: aSource target: aCopy}).
	aStep := anOperation stepRuns first.
	[ self
		waitUntil: [ anEnvironment host processes commands
				anySatisfy: [ :each | each executable = '/bin/cp' ] ].
	aCopiedImage := anEnvironment host fileAt: aCopy / 'GlamorousToolkit.image'.
	aCopiedImage
		writeStreamDo: [ :aStream | aStream nextPutAll: (String new: 250 withAll: $i) ].
	self waitUntil: [ aStep fraction = 0.25 ].
	self deny: anOperation isEnded.
	aCopiedImage
		ensureDelete;
		writeStreamDo: [ :aStream | aStream nextPutAll: (String new: 600 withAll: $i) ].
	self waitUntil: [ aStep fraction = 0.6 ].
	(anEnvironment host fileAt: aCopy / 'GlamorousToolkit.changes')
		writeStreamDo: [ :aStream | aStream nextPutAll: (String new: 400 withAll: $c) ].
	(anEnvironment host
		fileAt: (GtLLocation root: 'images' path: 'gt-1-copy.copyTree-exit'))
		writeStreamDo: [ :aStream | aStream print: 0 ] ]
		ifCurtailed: [ anOperation cancel ].
	self waitForTheEndOf: anOperation.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aStep fraction equals: 1.0.
	^ anOperation
]

{ #category : 'examples' }
GtLLauncherExamples >> aLivenessReadThatFailsIsReadAgain [
	"The ps that asks whether the wrapper of a long command lives fails once: that is no answer, so the step looks again, and ends with the exit code its command writes. The command writes it only once the step has looked again after the failed read."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 a liveness read of a long command that fails is no answer: the step looks again and is never failed by it'>
	| anEnvironment aTarget aSource aCopy anAction anOperation aWrapper aReads |
	anEnvironment := self
			environmentOn: GtLHost macOS
			processes: GtLFakeProcesses new
			vmSession: 'vm1'.
	anEnvironment scheduler: GtLForkingScheduler new.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aSource := GtLLocation root: 'images' path: 'gt-1'.
	aCopy := GtLLocation root: 'images' path: 'gt-1-copy'.
	(anEnvironment host fileAt: aSource) ensureCreateDirectory.
	(anEnvironment host fileAt: aSource / 'GlamorousToolkit.image')
		writeStreamDo: [ :aStream | aStream nextPutAll: 'image' ].
	anAction := GtLCopyTreeAction source: aSource target: aCopy.
	anOperation := anEnvironment runner
			submit: (self planOn: aTarget with: {anAction}).
	[ self waitUntil: [ anEnvironment host processes runningProcesses notEmpty ].
	aWrapper := anEnvironment host processes runningProcesses first.
	aReads := aWrapper livenessReads.
	aWrapper failLivenessReads: 1.
	self
		waitUntil: [ aWrapper livenessReads >= (aReads + 2) or: [ anOperation isEnded ] ].
	(anEnvironment host fileAt: anAction exitFileLocation)
		writeStreamDo: [ :aStream | aStream print: 0 ].
	self waitForTheEndOf: anOperation ] ifCurtailed: [ anOperation cancel ].
	self assert: anOperation isDone description: [ anOperation summary ].
	^ anOperation
]

{ #category : 'examples' }
GtLLauncherExamples >> aLongCommandThatEndsWithoutItsExitCodeFailsAtOnce [
	"A long command that ends without writing its exit code (a full disk refused the file, or it was killed) fails its step at once, not after its timeout: the wait asks the host about once a second whether the process still lives. Here the fake process of the copy is killed before it wrote its exit code."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 a long command that ended without writing its exit code fails its step at once'>
	| anEnvironment aTarget aSource aCopy anOperation |
	anEnvironment := self
			environmentOn: GtLHost macOS
			processes: GtLFakeProcesses new
			vmSession: 'vm1'.
	anEnvironment scheduler: GtLForkingScheduler new.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aSource := GtLLocation root: 'images' path: 'gt-1'.
	aCopy := GtLLocation root: 'images' path: 'gt-1-copy'.
	(anEnvironment host fileAt: aSource) ensureCreateDirectory.
	(anEnvironment host fileAt: aSource / 'GlamorousToolkit.image')
		writeStreamDo: [ :aStream | aStream nextPutAll: 'image' ].
	anOperation := anEnvironment runner
			submit: (self planOn: aTarget with: {GtLCopyTreeAction source: aSource target: aCopy}).
	[ self waitUntil: [ anEnvironment host processes runningProcesses notEmpty ].
	anEnvironment host processes runningProcesses do: [ :each | each kill ].
	self waitForTheEndOf: anOperation ] ifCurtailed: [ anOperation cancel ].
	self assert: anOperation state equals: #failed.
	self
		assert: (anOperation reason
				includesSubstring: '/bin/cp ended without writing its exit code: the disk may be full, or the command was killed')
		description: [ anOperation reason ].
	self deny: (anEnvironment host exists: aCopy).
	^ anOperation
]

{ #category : 'examples' }
GtLLauncherExamples >> aLongCommandWhoseWrapperAloneWasKilledStopsItsGroupBeforeItFails [
	"The wrapper of a long command is killed while its cp, in the wrapper's process group, copies on: before the step fails, the rest of the group is stopped (TERM, then KILL after the timeout), so the undo that deletes the copy never races a command that still writes into it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 a long command whose wrapper alone was killed stops the rest of its process group before its step fails, and only then its undo runs'>
	| anEnvironment aTarget aSource aCopy anOperation aWrapper aChild |
	anEnvironment := self
			environmentOn: GtLHost macOS
			processes: GtLFakeProcesses new
			vmSession: 'vm1'.
	anEnvironment scheduler: GtLForkingScheduler new.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	aSource := GtLLocation root: 'images' path: 'gt-1'.
	aCopy := GtLLocation root: 'images' path: 'gt-1-copy'.
	(anEnvironment host fileAt: aSource) ensureCreateDirectory.
	(anEnvironment host fileAt: aSource / 'GlamorousToolkit.image')
		writeStreamDo: [ :aStream | aStream nextPutAll: 'image' ].
	anOperation := anEnvironment runner
			submit: (self planOn: aTarget with: {GtLCopyTreeAction source: aSource target: aCopy}).
	[ self waitUntil: [ anEnvironment host processes runningProcesses notEmpty ].
	aWrapper := anEnvironment host processes runningProcesses first.
	aChild := (anEnvironment host processes add: 'cp' arguments: '/bin/cp -c -R')
			processGroup: aWrapper pid;
			yourself.
	aWrapper kill.
	self waitForTheEndOf: anOperation ] ifCurtailed: [ anOperation cancel ].
	self assert: anOperation state equals: #failed.
	self
		assert: (anOperation reason
				includesSubstring: '/bin/cp ended without writing its exit code: the disk may be full, or the command was killed; 1 of its process group still ran: ended after TERM')
		description: [ anOperation reason ].
	self assert: aChild gotTerm.
	self assert: aChild isRunning not.
	self deny: (anEnvironment host exists: aCopy).
	^ anOperation
]

{ #category : 'examples' }
GtLLauncherExamples >> aStartFailsWhenItsImageProcessEndsAtOnce [
	"The launcher runs the VM where the release layout of its host places it, on the image, which stays up (-- --no-quit); a VM that cannot run (here its program is missing) ends right after its spawn, and the generic Start fails and leaves no installation lock."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 the generic Start fails when the image process it spawned is gone at once, and releases the installation lock'>
	| aTarget anEnvironment aController aVm aStart |
	aTarget := self installedImage.
	anEnvironment := aTarget environment.
	aController := aTarget imageController.
	aVm := (aController imageCommandIn: nil) executable.
	self
		assert: (aVm endsWith: 'gt-1/GlamorousToolkit.app/Contents/MacOS/GlamorousToolkit-cli').
	self
		assert: ((aController imageCommandIn: nil) arguments collect: [ :each | (each substrings: '/') last ])
		equals: #('GlamorousToolkit.image' '--' '--no-quit').
	anEnvironment host withoutProgram: aVm.
	aStart := anEnvironment runner
			submit: (self planOn: aTarget with: {GtLStartImageAction new}).
	self assert: aStart state equals: #failed.
	self
		assert: (aStart reason includesSubstring: 'ended right after its start')
		description: [ aStart reason ].
	self assert: aController installationLock contents isNil.
	self deny: aController isImageAlive.
	^ aStart
]

{ #category : 'examples' }
GtLLauncherExamples >> aStartWithoutAnInstallationLockFailsWhenItsImageProcessEndsAtOnce [
	"An image controller that keeps no installation lock, as a work session's image without an installation of its own: a VM that cannot run fails the generic Start with the reason, as with a lock."

	<gtExample>
	<return: #GtLOperation>
	<gtLRequirement: 'agent-workbench/rule-16 the generic Start of an image controller that keeps no installation lock fails with the reason when the image process it spawned is gone at once'>
	| aTarget anEnvironment aController aStart |
	aTarget := self installedImage.
	anEnvironment := aTarget environment.
	aController := GtLExampleUnlockedLauncherImageController
			folder: (GtLLocation root: 'images' path: 'gt-1')
			environment: anEnvironment.
	aTarget imageController: aController.
	self assert: aController installationLock isNil.
	anEnvironment host withoutProgram: (aController imageCommandIn: nil) executable.
	aStart := anEnvironment runner
			submit: (self planOn: aTarget with: {GtLStartImageAction new}).
	self assert: aStart state equals: #failed.
	self
		assert: (aStart reason includesSubstring: 'ended right after its start')
		description: [ aStart reason ].
	self deny: aController isImageAlive.
	^ aStart
]

{ #category : 'examples' }
GtLLauncherExamples >> aTrashedFolderIsDeletedFromTheTrash [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 the delete from the trash of Gt4Llm-Operations-Images deletes the folder that the move to the trash of its plan put there, read as that step''s output'>
	| aTarget anEnvironment anOperation aCopy aTrash anImage |
	aTarget := self installedImage.
	anEnvironment := aTarget environment.
	anImage := GtLLocation root: 'images' path: 'gt-1'.
	aCopy := GtLLocation root: 'images' path: 'gt-1-copy'.
	aTrash := GtLLocation root: 'images' path: 'trash'.
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLCopyTreeAction source: anImage target: aCopy.
							GtLMoveToTrashAction folder: aCopy trash: aTrash.
							GtLDeleteFromTrashAction
								trashed: (GtLOutputReference step: 2 key: 'trashed')}).
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (anOperation stepRuns last message beginsWith: '5 entries deleted').
	self deny: (anEnvironment host exists: aCopy).
	self assert: (anEnvironment host childNamesOf: aTrash) isEmpty.
	self assert: (anEnvironment host exists: anImage / 'GlamorousToolkit.image').
	^ anOperation
]

{ #category : 'examples' }
GtLLauncherExamples >> anInstallLeavesNoFileBesideTheFoldersOfTheUser [
	"The exit files of the long commands are deleted once read, and the part file is renamed: the images and downloads folders hold only what the user sees."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 an install leaves no exit file or part file beside the folders it made'>
	| anOperation aHost |
	anOperation := self
			launcherInstallsAnImageWithItsOwnPlannerControllerAndFactSource.
	aHost := anOperation environment host.
	self
		assert: (aHost childNamesOf: (GtLLocation root: 'images' path: ''))
		equals: #('gt-1').
	self
		assert: (aHost childNamesOf: (GtLLocation root: 'downloads' path: ''))
		equals: #('v1.1.84.zip').
	^ anOperation
]

{ #category : 'examples' }
GtLLauncherExamples >> anInstallationLockSaysWhichVmHoldsIt [
	"The Summary of an installation lock says whether it is held, by which VM and who spawned it; once released, that it is not held."

	<gtExample>
	| aController aLock anIdentity theRows |
	aController := self installedImage imageController.
	aLock := aController installationLock.
	anIdentity := GtLProcessIdentity
			pid: 4242
			startTime: 'Tue Dec 29 10:00:02 2026'.
	self
		assert: (aLock
				acquireFor: anIdentity
				owner: aController lockOwner
				ifStale: [ :anOwner | false ]).
	theRows := Dictionary newFrom: aLock summaryRows.
	self assert: (theRows at: 'Held') equals: 'yes'.
	self
		assert: (theRows at: 'VM')
		equals: 'pid 4242 (started Tue Dec 29 10:00:02 2026)'.
	self assert: (theRows at: 'Spawned by') equals: aController lockOwner fullName.
	self assertView: #gtSummaryFor: of: aLock.
	self assert: (aLock releaseFor: anIdentity).
	theRows := Dictionary newFrom: aLock summaryRows.
	self assert: (theRows at: 'Held') equals: 'no'.
	^ aLock
]

{ #category : 'examples' }
GtLLauncherExamples >> copyAndTrashAreUndoneWhenALaterStepFails [
	<gtExample>
	<return: #GtLOperation>
	<gtLRequirement: 'agent-workbench/rule-16 the copy and the move to the trash of Gt4Llm-Operations-Images journal their undos before they act: when a later step fails, the copy deletes only its marked copy and the trash moves the folder back'>
	| aTarget anEnvironment anOperation theUndos aCopy aTrash anImage |
	aTarget := self installedImage.
	anEnvironment := aTarget environment.
	anImage := GtLLocation root: 'images' path: 'gt-1'.
	aCopy := GtLLocation root: 'images' path: 'gt-1-copy'.
	aTrash := GtLLocation root: 'images' path: 'trash'.
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLCopyTreeAction source: anImage target: aCopy.
							GtLMoveToTrashAction folder: anImage trash: aTrash.
							GtLExampleFailAction reason: 'the image did not start'}).
	self assert: anOperation state equals: #failed.
	self assert: anOperation states equals: #(#done #done #failed).
	theUndos := anOperation stepRuns collect: [ :each | each undoText ].
	self
		assert: (theUndos first
				beginsWith: 'Delete ' , aCopy printString , ' (done), Stop ''/bin/cp''').
	self
		assert: theUndos second
		equals: 'Move <images>/gt-1 back from the trash (done)'.
	self assert: (anEnvironment host exists: anImage / 'GlamorousToolkit.image').
	self deny: (anEnvironment host exists: aCopy).
	self assert: (anEnvironment host childNamesOf: aTrash) isEmpty.
	^ anOperation
]

{ #category : 'examples' }
GtLLauncherExamples >> launcherInstallsAgainWithoutDownloadingOrUnpacking [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 an install run again checks first: the download with the expected sha256 and the folder with the complete marker of the same unpack are satisfied and skipped'>
	| aFirst anOperation |
	aFirst := self launcherInstallsAnImageWithItsOwnPlannerControllerAndFactSource.
	anOperation := aFirst target environment runner
			submit: (GtLExampleLauncherPlanner new planFor: (self installRequest: 'gt-1') on: aFirst target).
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: ((anOperation stepRuns collect: [ :each | each state ]) asArray copyFrom: 2 to: 4)
		equals: #(#skipped #done #skipped).
	^ anOperation
]

{ #category : 'examples' }
GtLLauncherExamples >> launcherInstallsAnImageWithItsOwnPlannerControllerAndFactSource [
	<gtExample>
	<return: #GtLOperation>
	<gtLRequirement: 'agent-workbench/rule-16 a launcher writes only its planner, its image controller and its fact source: Install image runs the room check, the download, the live image check, the unpack under a marker and the record of the installation with the actions of the framework'>
	| anEnvironment aTarget anOperation aMarker |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	anOperation := anEnvironment runner
			submit: (GtLExampleLauncherPlanner new
					planFor: (self installRequest: 'gt-1')
					on: aTarget).
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (anOperation stepRuns collect: [ :each | each label ]) asArray
		equals: #('Check disk space' 'Download v1.1.84.zip' 'Check that no image of the installation runs' 'Unpack v1.1.84.zip into <images>/gt-1' 'Record the installation <images>/gt-1').
	self
		assert: (anOperation stepRuns collect: [ :each | each state ]) asArray
		equals: #(#done #done #done #done #done).
	self
		assert: (anEnvironment host
				exists: (GtLLocation root: 'images' path: 'gt-1/GlamorousToolkit.image')).
	aMarker := GtLFolderMarker
			in: (anEnvironment fileAt: (GtLLocation root: 'images' path: 'gt-1'))
			on: anEnvironment host.
	self assert: aMarker isComplete.
	self assert: aMarker operationId equals: anOperation id.
	self
		assert: ((anEnvironment host
				readJson: (GtLLocation root: 'images' path: 'gt-1/installation.json'))
				at: 'release')
		equals: 'v1.1.84'.
	self
		assert: ((anEnvironment host changes collect: [ :each | each at: 'intent' ])
				includesAll: #('spawnDetached' 'downloadFile' 'unpackArchive')).
	^ anOperation
]

{ #category : 'examples - images' }
GtLLauncherExamples >> launcherKillsOnlyAConfirmedImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 a launcher kills its image only by a confirmed identity, with the generic image controller'>
	| aTarget anEnvironment aController anIdentity aKill aProcess |
	aTarget := self installedImage.
	anEnvironment := aTarget environment.
	aController := aTarget imageController.
	self
		assert: (anEnvironment runner
				submit: (self planOn: aTarget with: {GtLStartImageAction new})) isDone.
	anIdentity := aController identity.
	aProcess := anEnvironment host processWithPid: anIdentity pid.
	aKill := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLKillImageAction identity: anIdentity.
							GtLWaitForImageExitAction identity: anIdentity}).
	self assert: aKill isDone description: [ aKill summary ].
	self assert: (aProcess signals includes: 'KILL').
	self assert: aController identity isNil.
	self
		assert: ([ aController kill: nil.
			nil ] on: Error do: [ :anError | anError messageText ])
		equals: 'the image identity is not confirmed alive'.
	^ aKill
]

{ #category : 'examples - images' }
GtLLauncherExamples >> launcherStartsAndQuitsItsImageWithTheGenericController [
	"The launcher's image controller writes only where its image runs from and how it holds the identity: the start (with the installation lock), the refusal of a second image of the installation, the quit by TERM and the wait for the exit (which releases the lock) are the generic image controller's."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 a launcher starts, refuses a second image of an installation, quits and waits for the exit of its image with the generic image controller of Gt4Llm-Operations-Images'>
	| aTarget anEnvironment aController aStart anIdentity aRefusal aStop |
	aTarget := self installedImage.
	anEnvironment := aTarget environment.
	aController := aTarget imageController.
	aStart := anEnvironment runner
			submit: (self planOn: aTarget with: {GtLStartImageAction new}).
	self assert: aStart isDone description: [ aStart summary ].
	anIdentity := aController identity.
	self assert: aController isImageAlive.
	self assert: (aController installationLock identity isSameProcessAs: anIdentity).
	self
		assert: (aController installationLock namesOwner: aController installationFolder).
	aRefusal := [ (GtLExampleLauncherImageController
			folder: (GtLLocation root: 'images' path: 'gt-1')
			environment: anEnvironment) checkNoLiveImage.
		nil ] on: Error do: [ :anError | anError messageText ].
	self
		assert: aRefusal
		equals: 'an image process of this installation is alive: ' , anIdentity printString
				, ' (from the installation lock)'.
	aStop := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLQuitImageAction identity: anIdentity reason: nil.
							GtLWaitForImageExitAction identity: anIdentity}).
	self assert: aStop isDone description: [ aStop summary ].
	self
		assert: aStop stepRuns first message
		equals: 'sent TERM to ' , anIdentity printString.
	self deny: (anIdentity isAliveIn: anEnvironment host processes).
	self assert: aController identity isNil.
	self assert: aController installationLock contents isNil.
	^ aStop
]

{ #category : 'examples' }
GtLLauncherExamples >> theGenericActionsAskOnlyGenericIntents [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 steps ask the host for an intent, never a command'>
	| theActions theIntents |
	theActions := GtLAction withAllSubclasses
			select: [ :each | 
				(#('Gt4Llm-Operations' 'Gt4Llm-Operations-Images') includes: each package name)
					and: [ each hostIntent notNil ] ].
	theIntents := (theActions collect: [ :each | each hostIntent ]) asSet.
	self
		assert: (theIntents
				includesAll: #(#startImage #stopImage #killImage #downloadFile #unpackArchive #cloneTree #runCommand #terminateTree)).
	self
		assert: (theIntents allSatisfy: [ :each | GtLHost genericIntents includesKey: each ]).
	self assert: (GtLHost macOS refusalFor: #unpackArchive) isNil.
	self
		assert: (GtLHost windows refusalFor: #cloneTree)
		equals: 'Copying a folder tree is not built for Windows yet: it needs a shell and its commands'.
	^ theIntents
]

{ #category : 'examples' }
GtLLauncherExamples >> theMoveBackFromTheTrashIsOneRename [
	"The undo of a move to the trash moves the folder back by one rename of the host, as the move did: never a copy and a delete, which a trash on another volume would need and which a cut would leave half done."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 the move back from the trash is one rename, never a copy'>
	| aTarget anEnvironment anImage aTrash anOperation theRenamesBefore |
	aTarget := self installedImage.
	anEnvironment := aTarget environment.
	anImage := GtLLocation root: 'images' path: 'gt-1'.
	aTrash := GtLLocation root: 'images' path: 'trash'.
	theRenamesBefore := anEnvironment host changes
			select: [ :each | (each at: 'intent') = 'rename' ].
	anOperation := anEnvironment runner
			submit: (self
					planOn: aTarget
					with: {GtLMoveToTrashAction folder: anImage trash: aTrash.
							GtLExampleFailAction reason: 'the image did not start'}).
	self assert: anOperation states equals: #(#done #failed).
	self
		assert: anOperation stepRuns first undoText
		equals: 'Move <images>/gt-1 back from the trash (done)'.
	self
		assert: (anEnvironment host changes select: [ :each | (each at: 'intent') = 'rename' ])
				size
		equals: theRenamesBefore size + 2.
	self assert: (anEnvironment host exists: anImage / 'GlamorousToolkit.image').
	^ anOperation
]

{ #category : 'examples' }
GtLLauncherExamples >> theRoomCheckMeasuresTheVolumeOfTheImagesRoot [
	"The room check's folder is the root images itself (an empty path), never the root of the file system."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-16 a location with an empty path is the folder of its root: the room check of an install measures the volume of the images root'>
	| anOperation aHost theFolders |
	anOperation := self
			launcherInstallsAnImageWithItsOwnPlannerControllerAndFactSource.
	aHost := anOperation environment host.
	theFolders := (aHost calls
			select: [ :each | (each at: 'intent') = 'freeSpace' ])
			collect: [ :each | each at: 'native' ].
	self
		assert: theFolders asArray
		equals: {'freeSpace '
					, (aHost fileAt: (GtLLocation root: 'images' path: '')) printString}.
	self
		assert: (aHost fileAt: (GtLLocation root: 'images' path: ''))
		equals: (aHost fileAt: (GtLLocation root: 'images' path: 'gt-1')) parent.
	^ theFolders
]
