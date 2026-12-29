"
I test how the workbench tells which image processes run from an installation, and which of them is a work session's own.

Two questions are kept apart. ""May I spawn on this installation?"" is answered by any live claim on it: a lock, or a VM that the system shows with the installation's image or changes file open, or running in its folder with the image named relatively, as a GT started by hand ({{gtMethod:GtLProcessService>>#imageProcessesNaming:}}). ""Which VM is mine?"" is answered by the work session's own record, status file and lock; an action that stops or deletes asks only this one. The examples run on a memory workbench with fake processes ({{gtClass:GtLFakeWorkbenchProcesses}}) and cover:
- a VM started by hand, or one that writes no lock, blocks a start and a copy ({{gtMethod:GtLWorkbenchAgentImageIdentityExamples>>#vmStartedByHandFromItsFolderBlocksStartAndCopy}})
- the workbench's own queries of an installation (lsof, ps) are no image of it ({{gtMethod:GtLWorkbenchAgentImageIdentityExamples>>#ownQueriesOfTheInstallationAreNoImage}})
- on one installation shared by two work sessions, a Shut down or a Delete of one never touches the other's VM ({{gtMethod:GtLWorkbenchAgentImageIdentityExamples>>#shutdownOfOneWorkSessionOnASharedInstallationNeverKillsTheOther}})
- an earlier process with the same pid is not the image's, and a bootstrap failure without a start time ends the start at once ({{gtMethod:GtLWorkbenchAgentImageIdentityExamples>>#statusOfAnEarlierProcessWithTheSamePidIsNotReady}})

{{gtExample:GtLWorkbenchAgentImageIdentityExamples>>#copyingARunningInstallationIsRefused|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchAgentImageIdentityExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Image',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Image'
}

{ #category : 'examples' }
GtLWorkbenchAgentImageIdentityExamples >> bootstrapFailureWithoutAStartTimeEndsTheStartAtOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-17 the bootstrap reports a failure to load the workbench code without the start time; the start fails at once with that step, not after the image start timeout'>
	| aWorkSession aProcessService aStart aClock aBefore |
	aWorkSession := self workSessions stoppedWorkSession.
	aProcessService := aWorkSession system host processes.
	aProcessService imageBehavior: #failsLoadingTheCode.
	aClock := aWorkSession system clock.
	aBefore := aClock now.
	aStart := aWorkSession startImage.
	self assert: aStart isFailed.
	self assert: (aStart summary includesSubstring: 'startup failed').
	self assert: (aStart summary includesSubstring: 'Load the workbench code').
	self
		assert: aClock now - aBefore < aWorkSession workbench settings imageStartTimeout.
	^ aStart
]

{ #category : 'examples' }
GtLWorkbenchAgentImageIdentityExamples >> copyingARunningInstallationIsRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-8 agent-workbench/rule-6 the copy source asks the same query: validation reads the cached facts (a work session whose image runs from the folder), Plan the copy asks the OS again (a VM that writes nothing)'>
	| aWorkbench aProcessService aSourceWorkSession aRequest anOperation |
	aWorkbench := self workSessions memoryWorkbench.
	aProcessService := aWorkbench system host processes.
	aSourceWorkSession := (aWorkbench
			create: (GtLWorkbenchAgentImageSourceExamples new memoryCopyRequestIn: aWorkbench))
			workSession.
	self
		assert: aSourceWorkSession status state
		equals: GtLWorkSessionState running.
	aRequest := GtLWorkbenchAgentImageSourceExamples new
			copyRequestIn: aWorkbench
			from: aSourceWorkSession installation directory.
	self
		assert: (aRequest validate
				anySatisfy: [ :each | each text includesSubstring: 'runs from' ]).
	self assert: (aWorkbench create: aRequest) isRefused.
	self assert: aSourceWorkSession shutdown isDone.
	self assert: aRequest validate isEmpty.
	aProcessService imageBehavior: #startupPending.
	aProcessService spawnDetached: aSourceWorkSession imageController imageCommand.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isFailed.
	self assert: anOperation failedStep label equals: 'Plan the copy'.
	self assert: (anOperation summary includesSubstring: 'an image runs from').
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchAgentImageIdentityExamples >> deleteOfAWorkSessionOnASharedInstallationIgnoresTheOthersVm [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 agent-workbench/rule-14 the delete guards ask "which VM is mine"; a work session on a shared installation that is Stopped is deleted while the other work session runs, and the installation stays'>
	| aWorkbench aFirst aSecond aDelete |
	aWorkbench := self workSessions memoryWorkbench.
	(self twoWorkSessionsOnTheSharedInstallationOf: aWorkbench)
		in: [ :theWorkSessions | 
			aFirst := theWorkSessions first.
			aSecond := theWorkSessions second ].
	self assert: aFirst startImage isDone.
	aDelete := aSecond delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	self
		assert: (aFirst imageController identity isAliveIn: aWorkbench system host processes).
	self
		assert: (aWorkbench layout root fileSystem / 'images' / 'shared'
				/ 'GlamorousToolkit.image') exists.
	^ aDelete
]

{ #category : 'examples' }
GtLWorkbenchAgentImageIdentityExamples >> ownQueriesOfTheInstallationAreNoImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-8 a query the workbench runs about an installation (lsof and the child it forks, ps) names its .image but is no image of it: Create and Start are not refused for it, while a VM that names the image still is'>
	| aWorkSession aProcessService anImage aQuery aVm |
	aWorkSession := self workSessions stoppedWorkSession.
	aProcessService := aWorkSession system host processes.
	anImage := aWorkSession installation directory / 'GlamorousToolkit.image'.
	aQuery := GtLCommand
			executable: '/usr/sbin/lsof'
			arguments: {'-t'.
					'--'.
					anImage fullName.
					(anImage withExtension: 'changes') fullName}.
	aProcessService spawnDetached: aQuery.
	self assert: (aProcessService imageProcessesNaming: anImage) isEmpty.
	self assert: aWorkSession startImage isDone.
	self assert: aWorkSession stopImage isDone.
	aVm := GtLCommand
			executable: './GlamorousToolkit.app/Contents/MacOS/GlamorousToolkit-cli'
			arguments: {anImage fullName.
					'--interactive'}.
	aVm workingDirectory: aWorkSession installation directory.
	aProcessService imageBehavior: #startupPending.
	aProcessService spawnDetached: aVm.
	self assert: (aProcessService imageProcessesNaming: anImage) size equals: 1.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchAgentImageIdentityExamples >> shutdownOfOneWorkSessionOnASharedInstallationNeverKillsTheOther [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 agent-workbench/rule-8 destroying actions use only "which VM is mine"; the shutdown of one work session on a shared installation never stops the other''s VM'>
	| aWorkbench aProcessService aFirst aSecond aShutdown aFirstVm |
	aWorkbench := self workSessions memoryWorkbench.
	aProcessService := aWorkbench system host processes.
	(self twoWorkSessionsOnTheSharedInstallationOf: aWorkbench)
		in: [ :theWorkSessions | 
			aFirst := theWorkSessions first.
			aSecond := theWorkSessions second ].
	self assert: aSecond startImage isDone.
	self
		assert: (aSecond launch: (GtLAgentLaunch newConversationWith: 'Keep working')) isDone.
	aProcessService crash: aSecond imageController identity.
	self assert: aFirst startImage isDone.
	aFirstVm := aFirst imageController identity.
	aWorkbench monitor probeAll.
	self assert: aFirst status state equals: GtLWorkSessionState running.
	self
		assert: aSecond status state
		equals: GtLWorkSessionState imageDownAgentAlive.
	aShutdown := aSecond shutdown.
	self assert: aShutdown isDone description: [ aShutdown summary ].
	self assert: (aFirstVm isAliveIn: aProcessService).
	self assert: (aProcessService processesOfKind: #agent) isEmpty.
	aWorkbench monitor probeAll.
	self assert: aFirst status state equals: GtLWorkSessionState running.
	^ aShutdown
]

{ #category : 'examples' }
GtLWorkbenchAgentImageIdentityExamples >> statusOfAnEarlierProcessWithTheSamePidIsNotReady [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 the start waits for a status that names its VM by pid and start time; a ready status of an earlier process with the same pid does not count'>
	| aWorkSession aProcessService aStart |
	aWorkSession := self workSessions stoppedWorkSession.
	aProcessService := aWorkSession system host processes.
	aProcessService imageBehavior: #reportsAnEarlierProcessWithItsPid.
	aStart := aWorkSession startImage.
	self assert: aStart isFailed.
	self assert: aStart failedStep label equals: 'Wait until the image is ready'.
	self assert: (aStart summary includesSubstring: 'did not report ready').
	self assert: (aProcessService processesOfKind: #image) isEmpty.
	^ aStart
]

{ #category : 'private' }
GtLWorkbenchAgentImageIdentityExamples >> twoWorkSessionsOnTheSharedInstallationOf: aWorkbench [
	GtLFakeWorkbenchProcesses
		createInstallationIn: (aWorkbench layout root fileSystem / 'images' / 'shared') ensureCreateDirectory.
	^ #('First on shared' 'Second on shared')
		collect: [ :aTitle | 
			| aRequest anOperation |
			aRequest := (self workSessions requestIn: aWorkbench)
					title: aTitle;
					yourself.
			aRequest imageSource: (GtLExistingInstallationImageSource path: '/images/shared').
			anOperation := aWorkbench create: aRequest.
			self assert: anOperation isDone description: [ anOperation summary ].
			self assert: anOperation workSession shutdown isDone.
			anOperation workSession ]
]

{ #category : 'examples' }
GtLWorkbenchAgentImageIdentityExamples >> vmStartedByHandFromItsFolderBlocksStartAndCopy [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-8 an image runs from an installation when a process has its .image or .changes open, or runs in its folder and names the image relatively (GlamorousToolkit-cli GlamorousToolkit.image, as a GT started by hand): such a VM blocks a start and a copy; validation reads the monitor''s cached fact'>
	| aWorkSession aWorkbench aProcessService anInstallation aByHand aStart aRequest aCopy aSecond |
	aWorkSession := self workSessions stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aProcessService := aWorkSession system host processes.
	anInstallation := aWorkSession installation directory.
	aByHand := GtLCommand
			executable: './GlamorousToolkit.app/Contents/MacOS/GlamorousToolkit-cli'
			arguments: #('GlamorousToolkit.image' '--interactive').
	aByHand workingDirectory: anInstallation.
	aProcessService imageBehavior: #startupPending.
	aProcessService spawnDetached: aByHand.
	aProcessService imageBehavior: #ready.
	aWorkbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	aStart := aWorkSession startImage.
	self assert: aStart isFailed.
	self
		assert: aStart failedStep label
		equals: 'Check that no image of the installation runs'.
	self assert: (aProcessService processesOfKind: #image) size equals: 1.
	(aProcessService processesOfKind: #image) first openFiles: #().
	aRequest := GtLWorkbenchAgentImageSourceExamples new
			copyRequestIn: aWorkbench
			from: anInstallation.
	self
		assert: (aRequest validate
				anySatisfy: [ :each | each text includesSubstring: 'seen by the monitor' ])
				not.
	aWorkbench monitor probePortRangeInBackground.
	self
		assert: (aRequest validate
				anySatisfy: [ :each | each text includesSubstring: 'seen by the monitor' ]).
	aCopy := GtLCopyInstallationImageSource new
			freshRunningImageProblemIn: anInstallation
			with: aProcessService
			exceptPid: GtLHost current processes currentProcessId.
	self assert: (aCopy includesSubstring: 'an image runs from').
	aSecond := (aProcessService processesOfKind: #image) first.
	aProcessService
		signal: 'TERM'
		identity: (aProcessService identityOf: aSecond pid).
	self
		assert: (aProcessService imageProcessesNaming: anInstallation / 'GlamorousToolkit.image')
				isEmpty.
	aWorkbench monitor probePortRangeInBackground.
	self
		assert: aRequest validate isEmpty
		description: [ aRequest validate printString ].
	^ aStart summary
]

{ #category : 'examples' }
GtLWorkbenchAgentImageIdentityExamples >> vmThatWritesNoLockIsStillFoundBeforeASecondStart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-8 agent-workbench/rule-6 "may I spawn" also asks the OS for a VM whose arguments name the installation''s .image, so a VM that writes no lock and no status gets no twin'>
	| aWorkSession aProcessService aStart |
	aWorkSession := self workSessions stoppedWorkSession.
	aProcessService := aWorkSession system host processes.
	aProcessService imageBehavior: #startupPending.
	aProcessService spawnDetached: aWorkSession imageController imageCommand.
	aProcessService imageBehavior: #ready.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	aStart := aWorkSession startImage.
	self assert: aStart isFailed.
	self
		assert: aStart failedStep label
		equals: 'Check that no image of the installation runs'.
	self
		assert: (aStart summary includesSubstring: 'a VM running GlamorousToolkit.image').
	self assert: (aProcessService processesOfKind: #image) size equals: 1.
	^ aStart
]

{ #category : 'accessing' }
GtLWorkbenchAgentImageIdentityExamples >> workSessions [
	^ GtLWorkbenchExamples new
]
