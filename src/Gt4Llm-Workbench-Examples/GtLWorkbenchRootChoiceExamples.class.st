"
I test how the root of the image's workbench, the folder it keeps its work sessions in, is chosen ({{gtClass:GtLWorkbenchRootChoice}}).

The root is a folder the user enables in, `GTL_WORKBENCH_ROOT` at an image start, or the folder of a switch from one folder to another.

Every example uses an enablement of its own on a memory workbench ({{gtMethod:GtLWorkbenchRootChoiceExamples>>#enablementOn:}}), so the image's own workbench is never enabled. They cover:
- enabling in a folder makes it and keeps it as the image's choice, also across a disable and a plain enable ({{gtMethod:GtLWorkbenchRootChoiceExamples>>#enablingInAChosenFolderKeepsItAsTheImagesChoice}})
- a relative path, a file, or a folder inside a workbench's sessions or agents folder is refused with the reason ({{gtMethod:GtLWorkbenchRootChoiceExamples>>#aFolderThatMayNotBeARootIsRefusedWithTheReason}})
- `GTL_WORKBENCH_ROOT` at an image start wins over the choice, which stays chosen, and a refused one is skipped with its reason ({{gtMethod:GtLWorkbenchRootChoiceExamples>>#theEnvironmentVariableWinsOverTheChoice}})
- an image start on another folder stops the saved workbench and reads the machine again
- a switch disables the workbench on the current folder, enables it on the other one and reads the work sessions there, moving no file ({{gtMethod:GtLWorkbenchRootChoiceExamples>>#aSwitchReadsTheWorkSessionsOfAnExistingWorkbench}})
- a switch is refused while work sessions or operations run, or while another live workbench image holds the other folder
- a switch that fails after the disabling goes back to the old folder ({{gtMethod:GtLWorkbenchRootChoiceExamples>>#aSwitchThatFailsAfterTheDisablingGoesBack}})
- the Workbench folder… form of the Coder of {{gtClass:GtLWorkbenchActivation}} offers the folder in use and says what a typed folder holds ({{gtMethod:GtLWorkbenchRootChoiceExamples>>#theFolderFormOffersTheFolderAndSaysWhatItHolds}})
- each root has a workbench agent folder of its own, beside it ({{gtMethod:GtLWorkbenchRootChoiceExamples>>#eachRootHasItsOwnWorkbenchAgentFolder}})

{{gtExample:GtLWorkbenchRootChoiceExamples>>#aFolderThatMayNotBeARootIsRefusedWithTheReason|codeExpanded=false|previewExpanded=true|previewHeight=180}}
"
Class {
	#name : 'GtLWorkbenchRootChoiceExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Model',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Model'
}

{ #category : 'examples - switch' }
GtLWorkbenchRootChoiceExamples >> aFailedSwitchFromADisabledWorkbenchKeepsItsReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-16.3 a switch that fails once the workbench is disabled on its folder (another live workbench image took the new folder''s lease meanwhile, or the enabling fails) puts the old choice back, enables the workbench on the old folder again, and is refused with the reason'>
	| aWorkbench theHomes anEnablement aRefusal |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	theHomes := OrderedCollection new.
	anEnablement := GtLWorkbenchEnablementExamples new
			enablementOf: aWorkbench
			homes: theHomes.
	^ self
		release: anEnablement
		after: [ :theWorkbenches | 
			anEnablement
				enable;
				disable.
			theHomes add: Object new.
			aRefusal := self refusalOf: [ anEnablement enableIn: '/second' ].
			self
				assert: (aRefusal
						beginsWith: 'the workbench folder stays /workbench: enabling on /second failed: ').
			self assert: anEnablement isEnabled not.
			self assert: anEnablement chosenRoot isNil.
			self assert: anEnablement activation workbench == aWorkbench.
			self
				assert: aWorkbench deactivationReason
				equals: anEnablement disabledReason.
			self
				assert: (aWorkbench layout root fileSystem / 'second' / 'lease.lock') exists not.
			aRefusal ]
]

{ #category : 'examples' }
GtLWorkbenchRootChoiceExamples >> aFolderThatMayNotBeARootIsRefusedWithTheReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-16.4 a workbench folder is an absolute path of a folder, or one in the home (~/…), made when missing; a relative path, a file, and a folder inside the work sessions or agent folders of a workbench are refused with the reason, and nothing changes'>
	| aWorkSession aWorkbench anEnablement theEntries theRefusals aDescriptorFile |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	anEnablement := self enablementOn: aWorkbench.
	aDescriptorFile := aWorkbench layout descriptorFileIn: aWorkSession directory.
	theEntries := self entriesUnder: aWorkbench layout root fileSystem root.
	theRefusals := {'' -> 'no folder given'.
			'relative/folder'
				-> 'relative/folder is not an absolute path: a workbench folder starts with / or ~/'.
			aDescriptorFile fullName
				-> (aDescriptorFile fullName , ' is a file, not a folder').
			'/workbench/sessions'
				-> '/workbench/sessions is inside the work sessions or agent folders of the workbench at /workbench'.
			(aWorkSession directory / 'nested') fullName
				-> ((aWorkSession directory / 'nested') fullName
						, ' is inside the work sessions or agent folders of the workbench at /workbench').
			'/workbench/agents/some-agent'
				-> '/workbench/agents/some-agent is inside the work sessions or agent folders of the workbench at /workbench'}.
	theRefusals
		do: [ :each | 
			self
				assert: (self refusalOf: [ anEnablement enableIn: each key ])
				equals: each value ].
	self assert: anEnablement isEnabled not.
	self
		assert: (self entriesUnder: aWorkbench layout root fileSystem root)
		equals: theEntries.
	anEnablement environmentVariables: (Dictionary with: 'HOME' -> '/home/someone').
	self
		assert: (anEnablement rootChoice directoryOf: '~/gt/workbench-b') fullName
		equals: '/home/someone/gt/workbench-b'.
	self
		assert: (anEnablement rootChoice
				contentsTextOf: aWorkbench layout root fileSystem / 'new')
		equals: 'a new folder: it is made, and the workbench starts there with no work sessions'.
	^ theRefusals
]

{ #category : 'examples' }
GtLWorkbenchRootChoiceExamples >> aRefusedEnvironmentVariableLeavesTheFolderAsItWas [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-16.2 GTL_WORKBENCH_ROOT is judged like a typed folder (absolute or in the home, ~/…; not a file; not inside the work sessions or agent folders of a workbench): a refused one is not used, the chosen folder or the default decides, and the Enablement view and the folder form say why the variable is refused'>
	| aWorkSession aWorkbench anEnablement aVariable aDescriptorFile theRefusals aForm |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	anEnablement := self enablementOn: aWorkbench.
	aVariable := GtLWorkbenchRootChoice environmentVariableName.
	aDescriptorFile := aWorkbench layout descriptorFileIn: aWorkSession directory.
	theRefusals := {aWorkSession directory fullName
				-> (aWorkSession directory fullName
						, ' is inside the work sessions or agent folders of the workbench at /workbench').
			'relative/wb'
				-> 'relative/wb is not an absolute path: a workbench folder starts with / or ~/'.
			aDescriptorFile fullName
				-> (aDescriptorFile fullName , ' is a file, not a folder')}.
	theRefusals
		do: [ :each | 
			anEnablement environmentVariables: (Dictionary with: aVariable -> each key).
			self assert: anEnablement rootChoice root equals: aWorkbench layout root.
			self assert: anEnablement rootChoice environmentRoot isNil.
			self assert: anEnablement rootChoice environmentRefusal equals: each value.
			self
				assert: anEnablement folderText
				equals: '/workbench (the default folder; GTL_WORKBENCH_ROOT is refused: ' , each value
						, ')' ].
	self
		assert: ((GtLWorkbenchEnablementExamples new rowsOf: anEnablement) at: 'Folder')
		equals: anEnablement folderText.
	aForm := GtLWorkbenchRootFormElement enablement: anEnablement.
	self
		assert: (aForm shownTexts at: #inUse)
		equals: 'Folder: ' , anEnablement folderText.
	anEnablement
		environmentVariables: (Dictionary with: aVariable -> '~/wb' with: 'HOME' -> '/home/someone').
	self
		assert: anEnablement rootChoice root
		equals: aWorkbench layout root fileSystem / 'home' / 'someone' / 'wb'.
	self assert: anEnablement rootChoice environmentRefusal isNil.
	^ theRefusals
]

{ #category : 'examples' }
GtLWorkbenchRootChoiceExamples >> aSwitchIsRefusedWhileAWorkSessionRuns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-16.3 a switch is refused with the reason while work sessions of the current folder run (they keep the paths of that folder), naming them: the workbench stays enabled and active on its folder, nothing is chosen and the new folder is not made'>
	| aWorkSession aWorkbench anEnablement aRefusal |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	anEnablement := self enablementOn: aWorkbench.
	^ self
		release: anEnablement
		after: [ :theWorkbenches | 
			anEnablement enable.
			aRefusal := self refusalOf: [ anEnablement enableIn: '/other' ].
			self
				assert: aRefusal
				equals: 'work sessions of /workbench still run (' , aWorkSession name
						, '): shut them down before choosing another folder'.
			self assert: anEnablement isEnabled.
			self assert: anEnablement activation workbench == aWorkbench.
			self assert: aWorkbench monitor isRunning.
			self assert: anEnablement chosenRoot isNil.
			self assert: (aWorkbench layout root fileSystem / 'other') exists not.
			aRefusal ]
]

{ #category : 'examples' }
GtLWorkbenchRootChoiceExamples >> aSwitchIsRefusedWhileOperationsRun [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-16.3 a switch is refused with the reason while operations run, naming them, and nothing changes'>
	| aWorkSession aWorkbench anEnablement aScheduler aRefusal anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	anEnablement := self enablementOn: aWorkbench.
	aScheduler := aWorkbench system scheduler.
	^ self
		release: anEnablement
		after: [ :theWorkbenches | 
			[ anEnablement enable.
			aWorkbench system scheduler: GtLSteppedScheduler new.
			aWorkSession stopAgent.
			anOperation := aWorkSession submissions current.
			aRefusal := self refusalOf: [ anEnablement enableIn: '/other' ].
			self
				assert: (aRefusal beginsWith: 'operations run (' , anOperation label , ')').
			self assert: anEnablement isEnabled.
			self assert: anEnablement chosenRoot isNil.
			self assert: (aWorkbench layout root fileSystem / 'other') exists not.
			anOperation cancel.
			aWorkbench system scheduler runNext.
			self assert: anOperation isCancelled ]
				ensure: [ aWorkbench system scheduler: aScheduler ].
			aRefusal ]
]

{ #category : 'examples' }
GtLWorkbenchRootChoiceExamples >> aSwitchReadsTheWorkSessionsOfAnExistingWorkbench [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-16.3 choosing another folder while the workbench is enabled is a switch: the workbench is disabled on the current folder and enabled on the new one, whose workbench is read as usual, with its work sessions; the image''s workbench and the folder in use follow'>
	| aWorkSession aFileSystem aFresh anEnablement |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aFileSystem := aWorkSession workbench layout root fileSystem.
	aFresh := GtLWorkbench root: aFileSystem / 'fresh' system: aWorkSession system.
	anEnablement := self enablementOn: aFresh.
	^ self
		release: anEnablement
		after: [ :theWorkbenches | 
			| aSwitched |
			anEnablement enable.
			self assert: aFresh workSessions isEmpty.
			self
				assert: (anEnablement rootChoice contentsTextOf: aWorkSession workbench layout root)
				equals: 'a workbench with 1 work session'.
			aSwitched := anEnablement enableIn: '/workbench'.
			theWorkbenches add: aSwitched.
			self assert: aSwitched ~~ aFresh.
			self assert: aSwitched layout root equals: aWorkSession workbench layout root.
			self
				assert: (aSwitched workSessions collect: [ :each | each name ]) asArray
				equals: {aWorkSession name}.
			self assert: aSwitched monitor isRunning.
			self assert: aFresh monitor isRunning not.
			self assert: aFresh lease isWithdrawn.
			self assert: anEnablement activation workbench == aSwitched.
			self assert: anEnablement isEnabled.
			anEnablement ]
]

{ #category : 'examples' }
GtLWorkbenchRootChoiceExamples >> aSwitchThatFailsAfterTheDisablingGoesBack [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-16.3 a switch that fails once the workbench is disabled on its folder (another live workbench image took the new folder''s lease meanwhile, or the enabling fails) puts the old choice back, enables the workbench on the old folder again, and is refused with the reason'>
	| aWorkbench anEnablement anOther aRefusal |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anEnablement := self enablementOn: aWorkbench.
	anOther := GtLWorkbench
			root: aWorkbench layout root fileSystem / 'taken'
			system: aWorkbench system.
	^ [ self
		release: anEnablement
		after: [ :theWorkbenches | 
			anEnablement enable.
			aWorkbench announcer
				when: GtLWorkbenchDeactivated
				do: [ :anAnnouncement | anOther lease acquire ]
				for: self.
			aRefusal := [ self refusalOf: [ anEnablement enableIn: '/taken' ] ]
					ensure: [ aWorkbench announcer unsubscribe: self ].
			self
				assert: (aRefusal
						beginsWith: 'the workbench folder stays /workbench: enabling on /taken failed: ').
			self
				assert: (aRefusal includesSubstring: GtLWorkbenchLease anotherWorkbenchImageText).
			self assert: anEnablement isEnabled.
			self assert: anEnablement chosenRoot isNil.
			self assert: anEnablement activation workbench == aWorkbench.
			self assert: aWorkbench monitor isRunning.
			self assert: aWorkbench lease state equals: #held.
			aRefusal ] ] ensure: [ anOther lease release ]
]

{ #category : 'examples - switch' }
GtLWorkbenchRootChoiceExamples >> aToolThatFailsOnTheMoveDoesNotUndoTheSwitch [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-16.3 a switch that fails once the workbench is disabled on its folder (another live workbench image took the new folder''s lease meanwhile, or the enabling fails) puts the old choice back, enables the workbench on the old folder again, and is refused with the reason'>
	| aWorkbench anEnablement theDeactivations aNew |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anEnablement := self enablementOn: aWorkbench.
	theDeactivations := 0.
	^ self
		release: anEnablement
		after: [ :theWorkbenches | 
			anEnablement enable.
			aWorkbench announcer
				when: GtLWorkbenchDeactivated
				do: [ :anAnnouncement | 
					theDeactivations := theDeactivations + 1.
					theDeactivations = 2 ifTrue: [ Error signal: 'a tool failed' ] ]
				for: self.
			aNew := [ anEnablement enableIn: '/second' ]
					ensure: [ aWorkbench announcer unsubscribe: self ].
			self assert: theDeactivations equals: 2.
			self assert: anEnablement isEnabled.
			self assert: aNew layout root fullName equals: '/second'.
			self assert: aNew lease state equals: #held.
			self
				assert: (aWorkbench deactivationReason
						beginsWith: 'the image''s workbench moved to /second').
			aNew ]
]

{ #category : 'examples' }
GtLWorkbenchRootChoiceExamples >> anImageStartOnAnotherFolderStopsTheSavedWorkbench [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-16.2 an image start with GTL_WORKBENCH_ROOT naming another folder moves the image''s workbench there and deactivates the saved one: its monitor and lease renewal stop, its lease is withdrawn, and its open tools say where the image''s workbench went; a start without the variable goes back to the chosen folder the same way'>
	| aWorkbench anEnablement aFileSystem aChosen anOther aBack |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFileSystem := aWorkbench layout root fileSystem.
	anEnablement := self enablementOn: aWorkbench.
	^ self
		release: anEnablement
		after: [ :theWorkbenches | 
			aChosen := anEnablement enableIn: '/chosen'.
			theWorkbenches add: aChosen.
			self assert: aChosen monitor isRunning.
			anEnablement
				environmentVariables: (Dictionary with: GtLWorkbenchRootChoice environmentVariableName -> '/other').
			anOther := self startAgain: anEnablement.
			theWorkbenches add: anOther.
			self assert: anOther layout root equals: aFileSystem / 'other'.
			self assert: anOther monitor isRunning.
			self assert: anOther lease state equals: #held.
			self assert: aChosen monitor isRunning not.
			self assert: aChosen lease isWithdrawn.
			self assert: aChosen mayWrite not.
			self
				assert: aChosen deactivationReason
				equals: 'the image''s workbench moved to /other (named by GTL_WORKBENCH_ROOT at this image start): start the image without GTL_WORKBENCH_ROOT to choose this folder again'.
			self
				assert: (GtLWorkbenchActivation
						useEnablement: anEnablement
						during: [ aChosen rootOriginText ])
				equals: aChosen deactivationReason.
			anEnablement environmentVariables: Dictionary new.
			aBack := self startAgain: anEnablement.
			theWorkbenches add: aBack.
			self assert: aBack layout root equals: aFileSystem / 'chosen'.
			self assert: aBack monitor isRunning.
			self assert: anOther monitor isRunning not.
			self assert: anOther lease isWithdrawn.
			self
				assert: anOther deactivationReason
				equals: 'the image''s workbench moved to /chosen (chosen in this image): GtLWorkbenchActivation enableIn: ''/other'' switches back'.
			anEnablement ]
]

{ #category : 'examples - image start' }
GtLWorkbenchRootChoiceExamples >> anImageStartReadsTheMachineAgain [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-16.2 at an image start the workbench follows the folder decided then'>
	| aWorkbench anEnablement anEnvironment |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anEnablement := self enablementOn: aWorkbench.
	anEnvironment := aWorkbench system.
	^ self
		release: anEnablement
		after: [ :theWorkbenches | 
			anEnablement enable.
			anEnvironment
				fromThisMachine: #inheritedEnvironment
				read: [ Dictionary with: 'HOME' -> '/the/saving/machine' ].
			self startAgain: anEnablement.
			self
				assert: ((anEnvironment
						fromThisMachine: #inheritedEnvironment
						read: [ Dictionary with: 'HOME' -> '/this/machine' ]) at: 'HOME')
				equals: '/this/machine'.
			anEnvironment ]
]

{ #category : 'examples' }
GtLWorkbenchRootChoiceExamples >> anotherLiveWorkbenchImageOfTheNewFolderRefusesTheSwitch [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-16.3 a switch to a folder whose lease another live workbench image holds is refused with the usual reason (another GT image manages these work sessions), and nothing changes: the workbench stays enabled and active on its folder'>
	| aWorkbench anEnablement anOther aRefusal |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anEnablement := self enablementOn: aWorkbench.
	anOther := GtLWorkbench
			root: aWorkbench layout root fileSystem / 'taken'
			system: aWorkbench system.
	^ [ self
		release: anEnablement
		after: [ :theWorkbenches | 
			anEnablement enable.
			self assert: anOther lease acquire.
			aRefusal := self refusalOf: [ anEnablement enableIn: '/taken' ].
			self
				assert: (aRefusal beginsWith: GtLWorkbenchLease anotherWorkbenchImageText).
			self assert: anEnablement isEnabled.
			self assert: anEnablement activation workbench == aWorkbench.
			self assert: aWorkbench monitor isRunning.
			self assert: anEnablement chosenRoot isNil.
			aRefusal ] ] ensure: [ anOther lease release ]
]

{ #category : 'examples' }
GtLWorkbenchRootChoiceExamples >> eachRootHasItsOwnWorkbenchAgentFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-16.6 the workbench agent folder of a workbench on a chosen folder or on GTL_WORKBENCH_ROOT is beside that folder (Claude-workbench-<folder name>), not the shared default of the code''s layout: its .mcp.json names the port of its own workbench image. The root of the code''s layout keeps its folder (~/gt/Claude-workbench), and the setting workbenchAgentFolder still decides when it is set'>
	| aLayout aChosenLayout aFileSystem aFirst aSecond |
	aLayout := GtLWorkbenchLayout default.
	self assert: (aLayout withRoot: aLayout root) == aLayout.
	aChosenLayout := aLayout
			withRoot: FileSystem disk root / 'data' / 'workbench-b'.
	self
		assert: aChosenLayout workbenchAgentFolder
		equals: FileSystem disk root / 'data' / 'Claude-workbench-workbench-b'.
	self
		assert: aChosenLayout sessionsFolderName
		equals: aLayout sessionsFolderName.
	self
		assert: aLayout workbenchAgentFolder
		equals: FileLocator home asFileReference / 'gt' / 'Claude-workbench'.
	aFirst := GtLWorkbenchExamples new memoryWorkbench.
	aFileSystem := aFirst layout root fileSystem.
	aSecond := GtLWorkbench
			layout: (aFirst layout withRoot: aFileSystem / 'second')
			system: aFirst system.
	aFirst workbenchAgent prepareFolderForMcpPort: 8301.
	aSecond workbenchAgent prepareFolderForMcpPort: 8302.
	self
		assert: aSecond workbenchAgentFolder
		equals: aFileSystem / 'Claude-workbench-second'.
	self assert: aFirst workbenchAgentFolder ~= aSecond workbenchAgentFolder.
	{aFirst -> 8301.
		aSecond -> 8302}
		do: [ :each | 
			self
				assert: ((((STON fromString: (each key workbenchAgentFolder / '.mcp.json') contents)
						at: 'mcpServers') at: 'workbench') at: 'url')
				equals: 'http://127.0.0.1:' , each value printString , '/' ].
	aSecond
		changeSettingAt: #workbenchAgentFolder
		to: (aFileSystem / 'own-workbench-image') fullName.
	self
		assert: aSecond workbenchAgentFolder
		equals: aFileSystem / 'own-workbench-image'.
	^ aSecond
]

{ #category : 'support' }
GtLWorkbenchRootChoiceExamples >> enablementOn: aWorkbench [
	^ GtLWorkbenchEnablementExamples new enablementOf: aWorkbench homes: #()
]

{ #category : 'examples' }
GtLWorkbenchRootChoiceExamples >> enablingInAChosenFolderKeepsItAsTheImagesChoice [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-16.1 enabling in a chosen folder (GtLWorkbenchActivation enableIn:) makes the folder, activates the workbench there and keeps the folder as the image''s choice: disabling and enabling again, also with the plain enable, stay on it; without a choice the folder is the root of the code''s layout, and a chosen folder keeps the layout''s other names'>
	| aWorkbench anEnablement aChosen aClientLayout |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anEnablement := self enablementOn: aWorkbench.
	self assert: anEnablement rootChoice root equals: aWorkbench layout root.
	self assert: anEnablement chosenRoot isNil.
	aChosen := aWorkbench layout root fileSystem / 'chosen'.
	self assert: aChosen exists not.
	^ self
		release: anEnablement
		after: [ :theWorkbenches | 
			| aChosenWorkbench |
			aChosenWorkbench := anEnablement enableIn: '/chosen'.
			theWorkbenches add: aChosenWorkbench.
			self assert: aChosen isDirectory.
			self assert: aChosenWorkbench layout root equals: aChosen.
			self assert: aChosenWorkbench monitor isRunning.
			self assert: aChosenWorkbench lease state equals: #held.
			self assert: anEnablement chosenRoot equals: aChosen.
			self
				assert: (GtLWorkbenchActivation
						useEnablement: anEnablement
						during: [ GtLWorkbenchActivation root ])
				equals: aChosen.
			self assert: anEnablement folderText equals: '/chosen (chosen in this image)'.
			self
				assert: ((GtLWorkbenchEnablementExamples new rowsOf: anEnablement) at: 'Folder')
				equals: anEnablement folderText.
			self
				assert: (GtLWorkbenchActivation
						useEnablement: anEnablement
						during: [ aChosenWorkbench rootOriginText ])
				equals: 'chosen in this image'.
			anEnablement disable.
			self assert: anEnablement enable == aChosenWorkbench.
			self assert: aChosenWorkbench monitor isRunning.
			aClientLayout := (GtLWorkbenchLayout root: aWorkbench layout root)
					sessionsFolderName: 'client_sessions';
					yourself.
			anEnablement codeLayout: aClientLayout.
			self assert: anEnablement workbenchLayout root equals: aChosen.
			self
				assert: anEnablement workbenchLayout sessionsFolderName
				equals: 'client_sessions'.
			anEnablement ]
]

{ #category : 'support' }
GtLWorkbenchRootChoiceExamples >> entriesUnder: aDirectory [
	^ (aDirectory allChildren collect: [ :each | each fullName ]) asArray
]

{ #category : 'support' }
GtLWorkbenchRootChoiceExamples >> refusalOf: aBlock [
	^ [ aBlock value.
	nil ] on: GtLWorkbenchRootRefused do: [ :aRefusal | aRefusal messageText ]
]

{ #category : 'support' }
GtLWorkbenchRootChoiceExamples >> release: anEnablement after: aBlock [
	"Every workbench the enablement was on stops its monitor and releases its lease, also when aBlock fails."

	| theWorkbenches |
	theWorkbenches := OrderedCollection with: anEnablement activation workbench.
	^ [ aBlock value: theWorkbenches ]
		ensure: [ theWorkbenches add: anEnablement activation workbench.
			theWorkbenches
				do: [ :each | 
					each monitor stop.
					each lease release ] ]
]

{ #category : 'support' }
GtLWorkbenchRootChoiceExamples >> startAgain: anEnablement [
	"As a quit and an image start: the quit released the lease, the snapshot keeps the monitor process."

	anEnablement activation workbench lease release.
	anEnablement
		resetAfterImageStart;
		activateAtImageStart.
	^ anEnablement activation workbench
]

{ #category : 'examples' }
GtLWorkbenchRootChoiceExamples >> theEnvironmentVariableWinsOverTheChoice [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-16.2 GTL_WORKBENCH_ROOT at an image start names the workbench folder over the folder chosen in the image, which stays chosen: another folder is refused while the variable decides, with the reason, and an enabling without the variable goes back to the chosen folder'>
	| aWorkbench anEnablement aFileSystem aRefusal |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFileSystem := aWorkbench layout root fileSystem.
	anEnablement := self enablementOn: aWorkbench.
	^ self
		release: anEnablement
		after: [ :theWorkbenches | 
			theWorkbenches add: (anEnablement enableIn: '/chosen').
			anEnablement disable.
			anEnablement
				environmentVariables: (Dictionary
						with: GtLWorkbenchRootChoice environmentVariableName -> '/from-the-environment').
			self
				assert: anEnablement rootChoice root
				equals: aFileSystem / 'from-the-environment'.
			self
				assert: anEnablement folderText
				equals: '/from-the-environment (named by GTL_WORKBENCH_ROOT at this image start)'.
			theWorkbenches add: anEnablement enable.
			self
				assert: anEnablement activation workbench layout root
				equals: aFileSystem / 'from-the-environment'.
			self assert: anEnablement activation workbench monitor isRunning.
			self assert: anEnablement chosenRoot equals: aFileSystem / 'chosen'.
			aRefusal := self refusalOf: [ anEnablement enableIn: '/third' ].
			self
				assert: (aRefusal includesSubstring: 'GTL_WORKBENCH_ROOT names the workbench folder').
			self assert: (aFileSystem / 'third') exists not.
			self assert: anEnablement activation workbench monitor isRunning.
			anEnablement disable.
			anEnablement environmentVariables: Dictionary new.
			theWorkbenches add: anEnablement enable.
			self
				assert: anEnablement activation workbench layout root
				equals: aFileSystem / 'chosen'.
			anEnablement ]
]

{ #category : 'examples' }
GtLWorkbenchRootChoiceExamples >> theFolderFormOffersTheFolderAndSaysWhatItHolds [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-16.5 the Workbench folder… dropdown of the Coder of GtLWorkbenchActivation offers the folder in use (the default of the code when nothing is chosen), says what decided it and what a typed folder holds (a workbench and its number of work sessions, a new folder) or why it is refused, and enables there; while the workbench is enabled its button is Switch and its note says that a switch disables the workbench on the current folder and is refused while its work sessions or operations run'>
	| aWorkSession aWorkbench anEnablement anAction aForm aScripter |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	anEnablement := self enablementOn: aWorkbench.
	anAction := GtLWorkbenchActivation
			useEnablement: anEnablement
			during: [ GtLWorkbenchActivation gtWorkbenchFolderFor: GtPhlowAction noAction ].
	self assert: anAction label asString equals: 'Workbench folder…'.
	aForm := GtLWorkbenchRootFormElement enablement: anEnablement.
	aScripter := BlScripter new
			extent: 480 @ 260;
			element: aForm;
			yourself.
	^ self
		release: anEnablement
		after: [ :theWorkbenches | 
			aScripter pulseUntilReady.
			self
				assert: (aForm shownTexts at: #inUse)
				equals: 'Folder: ' , anEnablement folderText.
			self
				assert: (aForm shownTexts at: #contents)
				equals: 'the folder of this image: a workbench with 1 work session'.
			self assert: (aForm shownTexts at: #button) equals: 'Enable'.
			self assert: aForm button isEnabled.
			self type: '/workbench/sessions' intoFolderOf: aScripter.
			self
				assert: ((aForm shownTexts at: #contents)
						includesSubstring: 'is inside the work sessions').
			self assert: aForm button isEnabled not.
			self type: '/second' intoFolderOf: aScripter.
			self
				assert: (aForm shownTexts at: #contents)
				equals: 'a new folder: it is made, and the workbench starts there with no work sessions'.
			aScripter
				clickStep: [ :s | 
					s
						label: 'Enable on the typed folder';
						id: #'root-form-enable' ].
			aScripter pulseUntilReady.
			theWorkbenches add: anEnablement activation workbench.
			self assert: anEnablement isEnabled.
			self
				assert: anEnablement activation workbench layout root
				equals: aWorkbench layout root fileSystem / 'second'.
			self assert: (aForm shownTexts at: #result) equals: 'Enabled at /second'.
			self assert: (aForm shownTexts at: #button) equals: 'Switch'.
			self assert: aForm button isEnabled not.
			self
				assert: ((aForm shownTexts at: #note)
						beginsWith: 'Switch disables the workbench on /second and enables it on this folder').
			self
				assert: ((aForm shownTexts at: #note)
						includesSubstring: 'refused while work sessions or operations of the current folder run').
			self type: '/workbench' intoFolderOf: aScripter.
			self
				assert: (aForm shownTexts at: #contents)
				equals: 'a workbench with 1 work session'.
			self assert: aForm button isEnabled.
			GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
			aScripter ]
]

{ #category : 'examples' }
GtLWorkbenchRootChoiceExamples >> theLayoutShowsThePartsUnderItsRootAndTheWorkbenchTheAgentFolderItUses [
	"The layout's Folders view lists only what is under its root; the workbench agent folder is outside it and decided by the workbench (a setting, or a default on the root's file system), so the workbench's Layout view names it."

	<gtExample>
	<return: #GtLWorkbench>
	| aWorkbench theFolders theLayout |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	theFolders := (aWorkbench layout gtFoldersFor: GtPhlowEmptyView new)
			itemsProviderComputation value.
	self
		assert: (theFolders
				allSatisfy: [ :each | 
					each value = aWorkbench layout root
						or: [ aWorkbench layout root contains: each value ] ]).
	theLayout := (aWorkbench gtLayoutFor: GtPhlowEmptyView new)
			itemsProviderComputation value.
	self
		assert: (theLayout detect: [ :each | each key = 'Workbench agent folder' ]) value
		equals: aWorkbench workbenchAgentFolder.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchRootChoiceExamples >> theOldFolderStaysAsItWasAfterASwitch [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-16.3 a switch moves no file: once it is done the old workbench is stopped (its monitor stopped, its lease withdrawn) and its folder keeps its work sessions and their files, only lease.lock is removed; choosing it again reads them'>
	| aWorkSession aWorkbench anEnablement aRoot theBefore theAfter aSecond |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aRoot := aWorkbench layout root.
	anEnablement := self enablementOn: aWorkbench.
	^ self
		release: anEnablement
		after: [ :theWorkbenches | 
			anEnablement enable.
			theBefore := self entriesUnder: aRoot.
			aSecond := anEnablement enableIn: '/second'.
			theWorkbenches add: aSecond.
			self assert: aWorkbench monitor isRunning not.
			self assert: aWorkbench lease isWithdrawn.
			theAfter := self entriesUnder: aRoot.
			aSecond monitor tick.
			self assert: (self entriesUnder: aRoot) equals: theAfter.
			self
				assert: (theBefore copyWithoutAll: theAfter) asArray
				equals: {aWorkbench layout leaseFile fullName}.
			self assert: anEnablement chosenRoot equals: aRoot fileSystem / 'second'.
			theWorkbenches add: (anEnablement enableIn: '/workbench').
			self assert: anEnablement chosenRoot isNil.
			self
				assert: (anEnablement activation workbench workSessions collect: [ :each | each name ])
						asArray
				equals: {aWorkSession name}.
			theAfter ]
]

{ #category : 'support' }
GtLWorkbenchRootChoiceExamples >> type: aPath intoFolderOf: aScripter [
	aScripter
		clickStep: [ :s | 
			s
				label: 'Focus the folder';
				id: #'root-form-folder' ].
	aScripter
		doStep: [ :s | 
			s
				label: 'Select the folder';
				block: [ (aScripter element query // #'root-form-folder') anyOne editor selecter all
						select ] ].
	aScripter
		typeStep: [ :s | 
			s
				label: 'Type another folder over it';
				text: aPath ].
	aScripter pulseUntilReady
]
