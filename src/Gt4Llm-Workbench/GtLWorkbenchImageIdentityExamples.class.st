"
I am the examples of the two questions about image processes: """"may I spawn on this installation?"""" (any live claim: a lock, a VM the OS shows running the .image) and """"which VM is mine?"""" (my record, my status file, a lock naming my folder). Destroying actions ask only the second.
"
Class {
	#name : 'GtLWorkbenchImageIdentityExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchImageIdentityExamples >> bootstrapFailureWithoutAStartTimeEndsTheStartAtOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-17 the bootstrap reports a failure to load the workbench code without the start time; the start fails at once with that step, not after the image start timeout'>
	| aWorkSession aRunner aStart aClock aBefore |
	aWorkSession := self workSessions stoppedWorkSession.
	aRunner := aWorkSession environment processRunner.
	aRunner imageBehavior: #failsLoadingTheCode.
	aClock := aWorkSession environment clock.
	aBefore := aClock now.
	aStart := aWorkSession startImage.
	self assert: aStart isFailed.
	self assert: (aStart summary includesSubstring: 'startup failed').
	self assert: (aStart summary includesSubstring: 'Load the workbench code').
	self assert: aClock now - aBefore < aWorkSession workbench settings imageStartTimeout.
	^ aStart
]

{ #category : 'examples' }
GtLWorkbenchImageIdentityExamples >> copyingARunningInstallationIsRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-8 agent-workbench/rule-6 the copy source asks the same query: validation reads the cached facts (a work session whose image runs from the folder), Plan the copy asks the OS again (a VM that writes nothing)'>
	| aWorkbench aRunner aSourceWorkSession aRequest anOperation |
	aWorkbench := self workSessions memoryWorkbench.
	aRunner := aWorkbench environment processRunner.
	aSourceWorkSession := (aWorkbench
			create: (GtLWorkbenchImageSourceExamples new memoryCopyRequestIn: aWorkbench))
			workSession.
	self
		assert: aSourceWorkSession status state
		equals: GtLWorkSessionState running.
	aRequest := GtLWorkbenchImageSourceExamples new
			copyRequestIn: aWorkbench
			from: aSourceWorkSession installation directory.
	self
		assert: (aRequest validate
				anySatisfy: [ :each | each text includesSubstring: 'runs from' ]).
	self assert: (aWorkbench create: aRequest) isRefused.
	self assert: aSourceWorkSession shutdown isDone.
	self assert: aRequest validate isEmpty.
	aRunner imageBehavior: #startupPending.
	aRunner spawnDetached: aSourceWorkSession imageCommand.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isFailed.
	self assert: anOperation failedStep label equals: 'Plan the copy'.
	self assert: (anOperation summary includesSubstring: 'an image runs from').
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchImageIdentityExamples >> deleteOfAWorkSessionOnASharedInstallationIgnoresTheOthersVm [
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
		assert: (aFirst imageIdentity isAliveIn: aWorkbench environment processRunner).
	self
		assert: (aWorkbench layout root fileSystem / 'images' / 'shared'
				/ 'GlamorousToolkit.image') exists.
	^ aDelete
]

{ #category : 'examples' }
GtLWorkbenchImageIdentityExamples >> ownQueriesOfTheInstallationAreNoImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-8 a query the workbench runs about an installation (lsof and the child it forks, ps) names its .image but is no image of it: Create and Start are not refused for it, while a VM that names the image still is'>
	| aWorkSession aRunner anImage aQuery aVm |
	aWorkSession := self workSessions stoppedWorkSession.
	aRunner := aWorkSession environment processRunner.
	anImage := aWorkSession installation directory / 'GlamorousToolkit.image'.
	aQuery := GtLCommand
			executable: '/usr/sbin/lsof'
			arguments: {'-t'.
					'--'.
					anImage fullName.
					(anImage withExtension: 'changes') fullName}.
	aRunner spawnDetached: aQuery.
	self assert: (aRunner imageProcessesNaming: anImage) isEmpty.
	self assert: aWorkSession startImage isDone.
	self assert: aWorkSession stopImage isDone.
	aVm := GtLCommand
			executable: './GlamorousToolkit.app/Contents/MacOS/GlamorousToolkit-cli'
			arguments: {anImage fullName.
					'--interactive'}.
	aVm workingDirectory: aWorkSession installation directory.
	aRunner imageBehavior: #startupPending.
	aRunner spawnDetached: aVm.
	self assert: (aRunner imageProcessesNaming: anImage) size equals: 1.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchImageIdentityExamples >> shutdownOfOneWorkSessionOnASharedInstallationNeverKillsTheOther [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 agent-workbench/rule-8 destroying actions use only "which VM is mine"; the shutdown of one work session on a shared installation never stops the other''s VM'>
	| aWorkbench aRunner aFirst aSecond aShutdown aFirstVm |
	aWorkbench := self workSessions memoryWorkbench.
	aRunner := aWorkbench environment processRunner.
	(self twoWorkSessionsOnTheSharedInstallationOf: aWorkbench)
		in: [ :theWorkSessions | 
			aFirst := theWorkSessions first.
			aSecond := theWorkSessions second ].
	self assert: aSecond startImage isDone.
	self
		assert: (aSecond launch: (GtLAgentLaunch newConversationWith: 'Keep working')) isDone.
	aRunner crash: aSecond imageIdentity.
	self assert: aFirst startImage isDone.
	aFirstVm := aFirst imageIdentity.
	aWorkbench monitor probeAll.
	self assert: aFirst status state equals: GtLWorkSessionState running.
	self
		assert: aSecond status state
		equals: GtLWorkSessionState imageDownAgentAlive.
	aShutdown := aSecond shutdown.
	self assert: aShutdown isDone description: [ aShutdown summary ].
	self assert: (aFirstVm isAliveIn: aRunner).
	self assert: (aRunner processesOfKind: #agent) isEmpty.
	aWorkbench monitor probeAll.
	self assert: aFirst status state equals: GtLWorkSessionState running.
	^ aShutdown
]

{ #category : 'examples' }
GtLWorkbenchImageIdentityExamples >> statusOfAnEarlierProcessWithTheSamePidIsNotReady [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 the start waits for a status that names its VM by pid and start time; a ready status of an earlier process with the same pid does not count'>
	| aWorkSession aRunner aStart |
	aWorkSession := self workSessions stoppedWorkSession.
	aRunner := aWorkSession environment processRunner.
	aRunner imageBehavior: #reportsAnEarlierProcessWithItsPid.
	aStart := aWorkSession startImage.
	self assert: aStart isFailed.
	self assert: aStart failedStep label equals: 'Wait until the image is ready'.
	self assert: (aStart summary includesSubstring: 'did not report ready').
	self assert: (aRunner processesOfKind: #image) isEmpty.
	^ aStart
]

{ #category : 'private' }
GtLWorkbenchImageIdentityExamples >> twoWorkSessionsOnTheSharedInstallationOf: aWorkbench [
	GtLFakeProcessRunner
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
GtLWorkbenchImageIdentityExamples >> vmStartedByHandFromItsFolderBlocksStartAndCopy [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-8 an image runs from an installation when a process has its .image or .changes open, or runs in its folder and names the image relatively (GlamorousToolkit-cli GlamorousToolkit.image, as a GT started by hand): such a VM blocks a start and a copy; validation reads the monitor''s cached fact'>
	| aWorkSession aWorkbench aRunner anInstallation aByHand aStart aRequest aCopy aSecond |
	aWorkSession := self workSessions stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aRunner := aWorkSession environment processRunner.
	anInstallation := aWorkSession installation directory.
	aByHand := GtLCommand
			executable: './GlamorousToolkit.app/Contents/MacOS/GlamorousToolkit-cli'
			arguments: #('GlamorousToolkit.image' '--interactive').
	aByHand workingDirectory: anInstallation.
	aRunner imageBehavior: #startupPending.
	aRunner spawnDetached: aByHand.
	aRunner imageBehavior: #ready.
	aWorkbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	aStart := aWorkSession startImage.
	self assert: aStart isFailed.
	self
		assert: aStart failedStep label
		equals: 'Check that no image of the installation runs'.
	self assert: (aRunner processesOfKind: #image) size equals: 1.
	(aRunner processesOfKind: #image) first openFiles: #().
	aRequest := GtLWorkbenchImageSourceExamples new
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
			with: aRunner
			exceptPid: GtLPlatform current currentProcessId.
	self assert: (aCopy includesSubstring: 'an image runs from').
	aSecond := (aRunner processesOfKind: #image) first.
	aRunner signal: 'TERM' pid: aSecond pid.
	self
		assert: (aRunner imageProcessesNaming: anInstallation / 'GlamorousToolkit.image')
				isEmpty.
	aWorkbench monitor probePortRangeInBackground.
	self
		assert: aRequest validate isEmpty
		description: [ aRequest validate printString ].
	^ aStart summary
]

{ #category : 'examples' }
GtLWorkbenchImageIdentityExamples >> vmThatWritesNoLockIsStillFoundBeforeASecondStart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-8 agent-workbench/rule-6 "may I spawn" also asks the OS for a VM whose arguments name the installation''s .image, so a VM that writes no lock and no status gets no twin'>
	| aWorkSession aRunner aStart |
	aWorkSession := self workSessions stoppedWorkSession.
	aRunner := aWorkSession environment processRunner.
	aRunner imageBehavior: #startupPending.
	aRunner spawnDetached: aWorkSession imageCommand.
	aRunner imageBehavior: #ready.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	aStart := aWorkSession startImage.
	self assert: aStart isFailed.
	self
		assert: aStart failedStep label
		equals: 'Check that no image of the installation runs'.
	self
		assert: (aStart summary includesSubstring: 'a VM running GlamorousToolkit.image').
	self assert: (aRunner processesOfKind: #image) size equals: 1.
	^ aStart
]

{ #category : 'accessing' }
GtLWorkbenchImageIdentityExamples >> workSessions [
	^ GtLWorkbenchExamples new
]
