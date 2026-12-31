"
I test that the same lifecycle of a work session (Create, Stop, Refresh, Delete) runs on macOS and Linux and is refused on Windows, each on a fake host of that system.

Each host is a {{gtClass:GtLFakeHost}} of the system whose processes are the workbench's fake ones, and its fake installations are laid out as that system has them (the `.app` VM on macOS, `bin/` on Linux), so a Create on Linux finds its VM where Linux has it ({{gtMethod:GtLWorkbenchHostMatrixExamples>>#workbenchOn:}}). The examples cover:
- macOS and Linux run the lifecycle with each operation done ({{gtMethod:GtLWorkbenchHostMatrixExamples>>#macOSRunsTheLifecycle}}, and linuxRunsTheLifecycle)
- Windows refuses Create, the stops, Kill, Refresh and both Deletes when their plan is made, with the text of the first action whose host intent it has not built, and nothing runs ({{gtMethod:GtLWorkbenchHostMatrixExamples>>#windowsRefusesTheLifecycleWithItsText}})
- Windows refuses a launch of the agent the same way ({{gtMethod:GtLWorkbenchHostMatrixExamples>>#windowsRefusesALaunchWhenItsPlanIsMade}})

{{gtExample:GtLWorkbenchHostMatrixExamples>>#windowsRefusesTheLifecycleWithItsText|codeExpanded=false|previewExpanded=true|previewHeight=200}}
"
Class {
	#name : 'GtLWorkbenchHostMatrixExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Model',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Model'
}

{ #category : 'examples' }
GtLWorkbenchHostMatrixExamples >> aLinuxLaunchThatTimesOutNamesTheTerminalLog [
	"The terminal opens, but no agent process writes its pid file: the timed-out launch says where the terminal's output went."

	<gtExample>
	<return: #GtLWorkSessionOperation>
	<gtLRequirement: 'agent-workbench/request-9.7 a launch on Linux that times out names the terminal''s log'>
	| aWorkbench aRequest anOperation |
	aWorkbench := self workbenchOn: (GtLHost named: 'Linux' architecture: 'x86_64').
	aWorkbench system host imagePath: '/usr/bin'.
	aWorkbench system host processes agentBehavior: #noPidFile.
	aRequest := GtLWorkSessionRequest
			workbench: aWorkbench
			profile: (aWorkbench profileNamed: 'Fake installation of the host').
	aRequest title: 'On the host'.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isFailed.
	self
		assert: anOperation workSession agent latestRun outcome kind
		equals: #timedOut.
	self
		assert: (anOperation summary includesSubstring: 'logs/terminal.log of the work session')
		description: [ anOperation summary ].
	^ anOperation
]

{ #category : 'private' }
GtLWorkbenchHostMatrixExamples >> createdOn: aHost [
	| aWorkbench anOperation |
	aWorkbench := self workbenchOn: aHost.
	anOperation := aWorkbench create: (self requestIn: aWorkbench).
	self assert: anOperation isDone description: [ anOperation summary ].
	^ anOperation workSession
]

{ #category : 'private' }
GtLWorkbenchHostMatrixExamples >> installationSourceOn: aHost [
	"A source that lays out a fake installation as aHost does."

	^ GtLBlockImageSource
		label: 'A fake installation of ' , aHost systemName
		version: 'fake-1'
		source: '[ :aDirectory :aStep | GtLFakeWorkbenchProcesses createInstallationIn: aDirectory on: (GtLHost named: '
				, aHost systemName printString , ' architecture: ' , aHost architecture printString
				, ') ]'
]

{ #category : 'private' }
GtLWorkbenchHostMatrixExamples >> lifecycleOn: aHost [
	"Create, Stop, Refresh and Delete on aHost; each must be done."

	| aWorkSession theSteps aVm |
	aWorkSession := self createdOn: aHost.
	aVm := aWorkSession installation vmExecutableOn: aWorkSession system host.
	self assert: aVm exists.
	self assert: (aWorkSession installation isCompleteOn: aWorkSession system host).
	theSteps := OrderedDictionary new.
	theSteps at: 'create' put: aWorkSession status label.
	#(#stopImage #refreshImage #delete)
		do: [ :aSelector | 
			| anOperation |
			anOperation := aWorkSession perform: aSelector.
			self
				assert: anOperation isDone
				description: [ aSelector , ': ' , anOperation summary ].
			theSteps at: aSelector put: anOperation summary ].
	self assert: aWorkSession directory exists not.
	^ theSteps
		at: 'vm'
			put: (aVm fullName allButFirst: aWorkSession directory fullName size);
		yourself
]

{ #category : 'examples' }
GtLWorkbenchHostMatrixExamples >> linuxLaunchesTheAgentInATerminal [
	"The profile names no terminal, so the launch opens the default one of Linux, the first known terminal in the fake host''s PATH."

	<gtExample>
	<return: #GtLWorkSession>
	<gtLRequirement: 'agent-workbench/request-9.7 on Linux Create launches the agent in the default terminal of Linux, on fakes'>
	| aWorkbench aRequest anOperation aWorkSession |
	aWorkbench := self workbenchOn: (GtLHost named: 'Linux' architecture: 'x86_64').
	aWorkbench system host imagePath: '/usr/bin'.
	aRequest := GtLWorkSessionRequest
			workbench: aWorkbench
			profile: (aWorkbench profileNamed: 'Fake installation of the host').
	aRequest title: 'On the host'.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self assert: aWorkSession spec terminalApplication isNil.
	self
		assert: (aWorkSession system host processes commands
				anySatisfy: [ :each | 
					each logFile notNil
						and: [ each executable = '/usr/bin/xdg-terminal-exec'
								and: [ each logFile basename = 'terminal.log'
										and: [ each arguments includes: '/bin/sh' ] ] ] ]).
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchHostMatrixExamples >> linuxRunsTheLifecycle [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the lifecycle runs on a Linux host as on macOS: Create finds the VM where Linux has it (bin/GlamorousToolkit-cli), and Stop, Refresh and Delete are done, on fakes'>
	| theSteps |
	theSteps := self lifecycleOn: (GtLHost named: 'Linux' architecture: 'x86_64').
	self assert: (theSteps at: 'vm') equals: '/image/bin/GlamorousToolkit-cli'.
	^ theSteps
]

{ #category : 'examples' }
GtLWorkbenchHostMatrixExamples >> macOSRunsTheLifecycle [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 the lifecycle runs on a macOS host: Create, Stop, Refresh and Delete are done, on fakes'>
	| theSteps |
	theSteps := self lifecycleOn: (GtLHost named: 'MacOS' architecture: 'aarch64').
	self
		assert: (theSteps at: 'vm')
		equals: '/image/GlamorousToolkit.app/Contents/MacOS/GlamorousToolkit-cli'.
	^ theSteps
]

{ #category : 'private' }
GtLWorkbenchHostMatrixExamples >> requestIn: aWorkbench [
	^ (GtLWorkSessionRequest
		workbench: aWorkbench
		profile: (aWorkbench profileNamed: 'Fake installation of the host'))
		title: 'On the host';
		useNoAgent;
		yourself
]

{ #category : 'examples' }
GtLWorkbenchHostMatrixExamples >> windowsRefusesALaunchWhenItsPlanIsMade [
	"A launch is planned from typed actions that name their host intent (Prepare launch writes scripts and hook commands), so on Windows New conversation is refused when its plan is made, with the host's text, and nothing runs."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 on Windows a launch of the agent is refused with the host''s text when its plan is made, and nothing runs'>
	| aWorkSession aMacHost aCount anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	aMacHost := aWorkSession system host.
	aCount := aWorkSession system host processes commands size.
	aWorkSession system
		host: (GtLFakeHost on: GtLHost windows processes: aWorkSession system host processes).
	[ anOperation := aWorkSession
			launch: (GtLAgentLaunch newConversationWith: 'Explain BlElement') ]
		ensure: [ aWorkSession system host: aMacHost ].
	self assert: anOperation isRefused.
	self
		assert: anOperation refusalReason
		equals: 'Writing scripts and hook commands is not built for Windows yet: it needs a shell and its commands'.
	self assert: aWorkSession system host processes commands size equals: aCount.
	self assert: aWorkSession agent currentRun hasEnded.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchHostMatrixExamples >> windowsRefusesTheLifecycleWithItsText [
	"Stop, Stop without saving and Kill are asked of a running session, Refresh and both Deletes of a stopped one (stopped on macOS), so that each is refused by the host, not by its state. Create, Start, Stop, Stop without saving, Kill, Refresh and both Deletes are refused when their plan is made, by the intent of the first action the host has not built."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 on Windows Create, Stop, Stop without saving, Kill, Refresh, Delete and Delete with agent folder are refused with the host''s text, and nothing runs: each is refused when its plan is made'>
	| aWorkbench aCreate aWorkSession aMacHost aWindowsHost aCount theRefusals aRefusalOf aStopping aDeleting |
	aWorkbench := self workbenchOn: GtLHost windows.
	aCreate := aWorkbench create: (self requestIn: aWorkbench).
	self assert: aCreate isRefused.
	self assert: aWorkbench system host processes commands isEmpty.
	aWorkSession := self
			createdOn: (GtLHost named: 'MacOS' architecture: 'aarch64').
	aMacHost := aWorkSession system host.
	aWindowsHost := GtLFakeHost
			on: GtLHost windows
			processes: aWorkSession system host processes.
	aRefusalOf := [ :aSelector | 
		| anOperation |
		aWorkSession system host: aWindowsHost.
		aCount := aWorkSession system host processes commands size.
		anOperation := aWorkSession submitOperation: aSelector.
		self assert: anOperation isRefused.
		self assert: aWorkSession system host processes commands size equals: aCount.
		aWorkSession system host: aMacHost.
		aSelector -> anOperation refusalReason ].
	theRefusals := OrderedCollection with: #create -> aCreate refusalReason.
	#(#stopImage #stopWithoutSaving #killImage)
		do: [ :aSelector | theRefusals add: (aRefusalOf value: aSelector) ].
	self assert: aWorkSession stopImage isDone.
	#(#refreshImage #delete #deleteWithAgentFolder)
		do: [ :aSelector | theRefusals add: (aRefusalOf value: aSelector) ].
	aStopping := 'Stopping an image is not built for Windows yet: it needs process identity, detaching and tree termination'.
	aDeleting := 'Deleting a work session is not built for Windows yet: it needs process identity, detaching and tree termination'.
	self
		assert: (theRefusals collect: [ :each | each value ]) asArray
		equals: {'Starting an image is not built for Windows yet: it needs process identity, detaching and tree termination'.
				aStopping.
				aStopping.
				'Killing an image is not built for Windows yet: it needs process identity, detaching and tree termination'.
				'Refreshing an agent image is not built for Windows yet: it needs junctions or hard links'.
				aDeleting.
				aDeleting}.
	self assert: aWorkSession directory exists.
	^ theRefusals
]

{ #category : 'private' }
GtLWorkbenchHostMatrixExamples >> workbenchOn: aHost [
	"A workbench in memory on fakes of aHost's system, with a profile whose installations aHost lays out."

	| aFileSystem aWorkbench |
	aFileSystem := FileSystem memory.
	aWorkbench := GtLWorkbench
			root: aFileSystem / 'workbench'
			system: (GtLWorkbenchExamples new
					fakeEnvironmentWithHome: (aFileSystem / 'home') ensureCreateDirectory
					on: aHost).
	aWorkbench lepiterDatabase: LeDatabase new.
	aWorkbench settings
		at: #agentLaunchTimeout put: 1 second;
		at: #imageStartTimeout put: 2 seconds;
		at: #channelTimeout put: 300 milliSeconds.
	aWorkbench
		addProfile: (GtLWorkbenchProfile
				name: 'Fake installation of the host'
				description: 'For examples'
				template: (GtLWorkbenchProfile
						claudeInTerminalTemplateFrom: (self installationSourceOn: aHost))).
	^ aWorkbench
]
