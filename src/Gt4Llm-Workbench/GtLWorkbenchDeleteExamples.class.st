"
I am the examples of Delete and Delete unused: the guards on fresh state, the folder through trash, what the last delete removes from a user's agent folder, and the refusals that keep work that exists nowhere else.
"
Class {
	#name : 'GtLWorkbenchDeleteExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples - delete' }
GtLWorkbenchDeleteExamples >> deleteAfterAGatherThatWasNotAppliedListsTheChanges [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 agent-workbench/client-10.3 gathered is not kept, because the gathered file lies inside the session folder; only the changes an Apply brought into the manager are safe from Delete, so after a Gather that was never applied the Delete plan says what it loses and the MCP Delete refuses'>
	| aWorkSession aPlan aStepLosingWork aTools aCall |
	aWorkSession := GtLWorkbenchTransferExamples new stoppedWorkSessionWithGatherableChanges.
	aWorkSession submitOperation: #gatherChanges.
	self assert: aWorkSession latestGatheredChanges entries size equals: 3.
	aPlan := (aWorkSession actions detect: [ :each | each key = #delete ]) plan.
	aStepLosingWork := aPlan steps detect: [ :each | each losesWork ] ifNone: [ nil ].
	self assert: aStepLosingWork notNil.
	self
		assert: (aStepLosingWork intent
				includesSubstring: '3 own Epicea changes never applied in the manager (the last Gather is inside this folder)').
	aTools := GtLWorkbenchManagerToolsExamples new.
	aCall := aTools
			call: (GtLDeleteWorkSessionTool deleteOne workbench: aWorkSession workbench)
			with: {'workSessionId' -> aWorkSession id} asDictionary.
	self assert: aCall result isGtLlmErrorResult.
	self
		assert: ((aTools jsonOf: aCall) at: 'errorMessage')
		equals: 'Delete refused: it would lose work that exists nowhere else: 3 own Epicea changes never applied in the manager (the last Gather is inside this folder)'.
	self assert: aWorkSession directory exists.
	aWorkSession submitOperation: #applyGatheredChanges.
	self assert: aWorkSession operations last isDone.
	aPlan := (aWorkSession actions detect: [ :each | each key = #delete ]) plan.
	self assert: (aPlan steps noneSatisfy: [ :each | each losesWork ]).
	^ aPlan
]

{ #category : 'examples - delete' }
GtLWorkbenchDeleteExamples >> deleteGoesThroughTrash [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 delete: guards, then the folder is renamed to trash/<name>-<id>, then deleted with the monitor''s measurements of it; a late writer (the monitor, an operation) cannot bring the folder back'>
	| aWorkSession aWorkbench aDirectory aDelete aMeasurements |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aDirectory := aWorkSession directory.
	aMeasurements := (aWorkbench monitor measurementsDirectoryOf: aWorkSession)
			ensureCreateDirectory.
	aMeasurements / 'disk.txt'
		writeStreamDo: [ :aStream | aStream nextPutAll: '42' ].
	aDelete := aWorkSession delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	self
		assert: (aDelete steps collect: [ :each | each label ]) asArray
		equals: #('Check guards' 'Move the folder to trash' 'Remove trust' 'Agent folder' 'Delete the trashed folder').
	self
		assert: ((aDelete steps detect: [ :each | each label = 'Move the folder to trash' ])
				message
				includesSubstring: 'trash/' , aWorkSession name , '-' , aWorkSession id).
	self assert: aDirectory exists not.
	self assert: aMeasurements exists not.
	self assert: aWorkbench layout trashDirectory children isEmpty.
	aWorkSession writeDescriptor.
	self assert: aDirectory exists not.
	self assert: aWorkbench refresh isEmpty.
	^ aDelete
]

{ #category : 'examples - delete' }
GtLWorkbenchDeleteExamples >> deleteLeavesAWorkbenchJournalLine [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-24 a deleted work session''s journal goes with its folder, so the workbench journal keeps one line of the delete: which work session, its title, how its last operation ended and who asked; the workbench Journal shows it'>
	| aWorkSession aWorkbench aName aLine |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aName := aWorkSession name.
	aWorkSession queue
		submit: ((aWorkSession actions detect: [ :each | each key = #delete ]) plan
				requestedBy: 'actions menu';
				yourself).
	self assert: aWorkbench workSessions isEmpty.
	aLine := aWorkbench journalLines
			detect: [ :each | (each value at: 'event') = 'workSessionDeleted' ].
	self assert: aLine key equals: aName.
	self assert: (aLine value at: 'title') equals: aWorkSession title.
	self assert: (aLine value at: 'requestedBy') equals: 'actions menu'.
	self assert: (aLine value at: 'lastOutcome') notNil.
	self assert: (aLine value at: 'kind') equals: 'delete'.
	self
		assert: (GtLWorkSessionJournal whatOf: aLine value)
		equals: 'deleted, asked by actions menu; its last operation: ' , (aLine value at: 'lastOutcome').
	^ aLine
]

{ #category : 'examples - delete' }
GtLWorkbenchDeleteExamples >> deleteRefusedWhileTheImageLivesOnFreshState [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 the delete guards read fresh state: an image started since the last probe stops the delete before anything is moved'>
	| aWorkSession aRunner aDelete |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aRunner := aWorkSession environment processRunner.
	aRunner spawnDetached: aWorkSession imageCommand.
	self assert: (aWorkSession status allows: #delete).
	aDelete := aWorkSession delete.
	self assert: aDelete isFailed.
	self assert: aDelete failedStep label equals: 'Check guards'.
	self assert: aWorkSession directory exists.
	self assert: (aWorkSession workbench workSessions includes: aWorkSession).
	^ aDelete
]

{ #category : 'examples' }
GtLWorkbenchDeleteExamples >> deleteUnusedSinceKeepsARecentlyUsedWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.3 deleteUnusedSince: deletes what nobody used since the date: a stopped work session created long ago but whose agent ran recently stays'>
	| aWorkSession aWorkbench aLaunched theOperations |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aWorkbench environment clock advance: 2 hours.
	self assert: aWorkSession startImage isDone.
	aLaunched := aWorkSession
			launch: (GtLAgentLaunch newConversationWith: 'One more question').
	self assert: aLaunched isDone description: [ aLaunched summary ].
	self assert: aWorkSession shutdown isDone.
	self assert: (aWorkSession status allows: #delete).
	self assert: aWorkSession lastUsed equals: aWorkSession created + 2 hours.
	self
		assert: (aWorkbench deleteUnusedSince: aWorkSession created + 1 hour) isEmpty.
	self assert: aWorkSession directory exists.
	theOperations := aWorkbench deleteUnusedSince: aWorkSession lastUsed + 1 minute.
	self assert: theOperations size equals: 1.
	self
		assert: theOperations first isDone
		description: [ theOperations first summary ].
	^ theOperations
]

{ #category : 'work sessions' }
GtLWorkbenchDeleteExamples >> deleteWhileLaunchingIsRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-4 agent-workbench/rule-14 delete during a launch is refused (busy)'>
	| aWorkSession aScheduler aLaunch aDelete |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aScheduler := GtLSteppedScheduler new.
	aWorkSession environment scheduler: aScheduler.
	aLaunch := aWorkSession startImage.
	self assert: aWorkSession isBusy.
	aDelete := aWorkSession delete.
	self assert: aDelete isRefused.
	self assert: (aDelete summary includesSubstring: 'busy with Start image').
	aScheduler runNext.
	self assert: aLaunch isDone.
	self assert: aWorkSession isBusy not.
	^ aDelete
]

{ #category : 'examples - configuration' }
GtLWorkbenchDeleteExamples >> deleteWithAgentFolderRemovesItsConfigurationBackups [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-6.2 agent-workbench/request-7.2 Delete with agent folder deletes the configuration backups next to the agent folder with it; nothing of the agent folder is left behind'>
	| aWorkbench aWorkSession aFolder aBackup aDelete |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := (aWorkbench create: (GtLWorkbenchExamples new requestIn: aWorkbench)) workSession.
	aFolder := aWorkSession agentFolder.
	aBackup := aFolder backupsDirectory / 'configuration-1' / 'CLAUDE.md'.
	aBackup parent ensureCreateDirectory.
	aBackup writeStreamDo: [ :aStream | aStream nextPutAll: '# old' ].
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aDelete := aWorkSession deleteWithAgentFolder.
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: aFolder directory exists not.
	self assert: aFolder backupsDirectory exists not.
	^ aDelete
]

{ #category : 'examples - operations' }
GtLWorkbenchDeleteExamples >> deletedUnusedWorkSessions [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.3 agent-workbench/rule-14 deleteUnusedSince: deletes only work sessions whose gate allows Delete and that nobody used since the date'>
	| aWorkSession aWorkbench theOperations |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	self assert: (aWorkbench deleteUnusedSince: aWorkSession created) isEmpty.
	theOperations := aWorkbench deleteUnusedSince: aWorkSession created + 1 minute.
	self assert: theOperations size equals: 1.
	self
		assert: theOperations first isDone
		description: [ theOperations first summary ].
	self assert: aWorkSession directory exists not.
	self assert: aWorkbench workSessions isEmpty.
	^ theOperations
]

{ #category : 'work sessions' }
GtLWorkbenchDeleteExamples >> deletedWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 agent-workbench/client-3.10 delete with the agent folder: files, trust and ports go, nothing else'>
	| aWorkSession aWorkbench aSessionDirectory anAgentDirectory aTrustFile |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aSessionDirectory := aWorkSession directory.
	anAgentDirectory := aWorkSession agentFolder directory.
	aTrustFile := GtLClaudeTrustFile on: aWorkSession agentHome / '.claude.json'.
	self assert: (aTrustFile isTrusted: anAgentDirectory).
	self assert: aWorkSession deleteWithAgentFolder isDone.
	self assert: aSessionDirectory exists not.
	self assert: anAgentDirectory exists not.
	self assert: (aTrustFile isTrusted: anAgentDirectory) not.
	self assert: aWorkbench workSessions isEmpty.
	self assert: aWorkbench portAllocator reservations isEmpty.
	self assert: aWorkbench layout downloadsDirectory exists not.
	^ aWorkbench
]

{ #category : 'examples - delete' }
GtLWorkbenchDeleteExamples >> lastDeleteCleansTheUsersAgentFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-7.2 the last delete of a work session on a user''s own agent folder removes what the manifest lists as ours (our hooks, the manifest) and keeps the user''s files and settings'>
	| aWorkbench aFolder aRequest aWorkSession aDelete theSettings |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFolder := (aWorkbench layout root parent / 'Claude-8082')
			ensureCreateDirectory.
	aFolder / 'CLAUDE.md'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'My own instructions' ].
	(aFolder / '.claude') ensureCreateDirectory.
	aFolder / '.claude' / 'settings.json'
		writeStreamDo: [ :aStream | aStream nextPutAll: '{"permissions":{"allow":["Bash(ls)"]}}' ].
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			title: 'Reuse my folder';
			agentFolderPolicy: (GtLExistingAgentFolderPolicy new path: aFolder fullName);
			yourself.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aDelete := aWorkSession delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	self assert: aFolder exists.
	self assert: (aFolder / 'CLAUDE.md') contents equals: 'My own instructions'.
	theSettings := (GtLAtomicFile on: aFolder / '.claude' / 'settings.json')
			readJson.
	self assert: (theSettings at: 'permissions') notNil.
	self assert: (theSettings includesKey: 'hooks') not.
	self assert: (aFolder / '.gtl-workbench.json') exists not.
	^ aDelete
]

{ #category : 'examples' }
GtLWorkbenchDeleteExamples >> problemRowWithAVmStartedByHandRefusesDelete [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-14 agent-workbench/client-1.3 a descriptor without a spec is a problem row whose Delete is guarded; without an installation record the folder''s image files are asked from the OS, so a VM started by hand in the old folder refuses the delete'>
	| aWorkbench aDirectory anImage aRunner aByHand aRow aDelete aSecondDelete |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aDirectory := (aWorkbench layout sessionsDirectory / 'old-one')
			ensureCreateDirectory.
	(GtLAtomicFile on: aDirectory / 'session.json')
		writeJson: (OrderedDictionary new
				at: 'formatVersion' put: 1;
				at: 'title' put: 'Old session';
				yourself).
	anImage := GtLFakeProcessRunner
			createInstallationIn: (aDirectory / 'image') ensureCreateDirectory.
	anImage / 'GlamorousToolkit.image'
		writeStreamDo: [ :s | s nextPutAll: 'image' ].
	aRunner := aWorkbench environment processRunner.
	aByHand := GtLCommand
			executable: './GlamorousToolkit.app/Contents/MacOS/GlamorousToolkit-cli'
			arguments: #('GlamorousToolkit.image' '--interactive').
	aByHand workingDirectory: anImage.
	aRunner imageBehavior: #startupPending.
	aRunner spawnDetached: aByHand.
	aRunner imageBehavior: #ready.
	aWorkbench refresh.
	aRow := aWorkbench workSessionNamed: 'old-one'.
	self assert: aRow status state equals: GtLWorkSessionState descriptorProblem.
	self assert: aRow status allowedOperations equals: #(#delete #openFolder).
	aDelete := aRow delete.
	self assert: aDelete isFailed.
	self
		assert: (aDelete failure messageText includesSubstring: 'the image process is alive').
	self assert: aDirectory exists.
	aRunner signal: 'TERM' pid: (aRunner processesOfKind: #image) first pid.
	aSecondDelete := aRow delete.
	self assert: aSecondDelete isDone description: [ aSecondDelete summary ].
	self assert: aDirectory exists not.
	^ aDelete
]
