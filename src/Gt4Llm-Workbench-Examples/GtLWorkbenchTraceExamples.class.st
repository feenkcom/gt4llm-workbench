"
I test the trace of a workbench operation's steps: what each step traces of what it did.

Every step traces when it started and ended and its entries ({{gtClass:GtLTraceEntry}}: notes, decisions, commands, files, waits and remote calls), through the step's API, so a trace reads the same on fakes as on a real host. The examples run on a memory workbench with fake processes and cover:
- every step of Create records its start and end ({{gtMethod:GtLWorkbenchTraceExamples>>#createRecordsTimesPerStep}})
- a descriptor write is one file entry and the spawn of an image one command ({{gtMethod:GtLWorkbenchTraceExamples>>#writeDescriptorRecordsTheFileOnce}})
- a wait is one summarised entry with its polls and outcome ({{gtMethod:GtLWorkbenchTraceExamples>>#aWaitIsOneSummarisedEntry}})
- Stop image records its remote save-and-quit call and one wait for the exit ({{gtMethod:GtLWorkbenchTraceExamples>>#stopImageRecordsTheQuitCallAndOneWaitForTheExit}})
- a command ({{gtClass:GtLTraceCommand}}) keeps the names of its variables, never their values, and its Command line view gives a line to run it again by hand ({{gtMethod:GtLWorkbenchTraceExamples>>#commandViewOpensItsValuesAndShowsACopyableLine}})

{{gtExample:GtLWorkbenchTraceExamples>>#stopImageRecordsTheQuitCallAndOneWaitForTheExit|codeExpanded=false|previewExpanded=true|previewShow=#gtTraceFor:|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchTraceExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Operations',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Operations'
}

{ #category : 'examples' }
GtLWorkbenchTraceExamples >> aDetachedSpawnRecordsOneCommandWithoutVariableValues [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-24 a spawn is one entry from the caller''s command, with the names of its variables and never their values, also when the processes service composes a shell wrapper and a ps call'>
	| aWorkSession aProcessService aHost aCommand aStep theCommands aJournalText |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aProcessService := GtLCannedProcesses new.
	aHost := GtLHost macOS.
	aHost service: #processes ifAbsent: [ aProcessService ].
	aWorkSession system host: aHost.
	aCommand := (GtLCommand executable: '/bin/echo' arguments: #('hello'))
			environment: (Dictionary new
					at: 'GTL_EXAMPLE_VARIABLE' put: 'value-4711';
					yourself);
			yourself.
	aStep := self
			stepOf: aWorkSession
			running: [ :theStep | theStep spawn: aCommand ].
	self assert: aProcessService commands size equals: 2.
	self
		assert: (aProcessService commands first commandString includesSubstring: 'value-4711').
	theCommands := aStep stepTrace entries
			select: [ :each | each kindLabel = 'command' ].
	self assert: theCommands size equals: 1.
	self
		assert: theCommands first variableNames asArray
		equals: #('GTL_EXAMPLE_VARIABLE').
	aJournalText := GtLCanonicalJson textOf: aStep stepTrace asDictionary.
	self assert: (aJournalText includesSubstring: 'GTL_EXAMPLE_VARIABLE').
	self assert: (aJournalText includesSubstring: 'value-4711') not.
	self assert: (theCommands first description includesSubstring: 'pid 4242').
	^ aStep
]

{ #category : 'examples' }
GtLWorkbenchTraceExamples >> aWaitIsOneSummarisedEntry [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-17 a wait is one entry with its polls, duration and outcome, not one entry per probe'>
	| aWorkSession aCount aStep theWaits |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aCount := 0.
	aStep := self
			stepOf: aWorkSession
			running: [ :theStep | 
				theStep
					waitFor: 'the fourth probe'
					until: [ (aCount := aCount + 1) >= 4 ]
					timeout: 10 seconds ].
	theWaits := aStep stepTrace entries select: [ :each | each kindLabel = 'wait' ].
	self assert: aStep stepTrace entries size equals: 1.
	self assert: theWaits size equals: 1.
	self assert: theWaits first polls equals: 4.
	self assert: theWaits first outcome equals: #met.
	self assert: theWaits first duration equals: 6 seconds.
	^ aStep
]

{ #category : 'examples' }
GtLWorkbenchTraceExamples >> commandViewOpensItsValuesAndShowsACopyableLine [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-24 a click on a row of a traced command''s Command view opens its value; the Command line view, with a copy button, shows the command to run by hand: cd into its working directory, env without the removed variables and with the set ones by name only, each refused with its name while the user''s shell does not export it, then the executable and its arguments quoted for the POSIX shell the host''s processes service uses; the line is written by that shell''s dialect, so another dialect writes its own'>
	| aCommand aView theRows aFolder aLine anElement aPlain |
	aCommand := (self startImageRecordsItsSpawnOnce stepTrace entries
			select: [ :each | each kindLabel = 'command' ]) first.
	aView := aCommand gtCommandFor: GtPhlowEmptyView new.
	theRows := aView itemsProviderComputation value.
	self
		assert: (aView transformation
				transformedValueFrom: (theRows detect: [ :each | each key = 'variables set' ])
				selection: #(4))
		equals: aCommand variableNames.
	self
		assert: (aView transformation transformedValueFrom: theRows first selection: #(1))
		equals: aCommand commandLine.
	aFolder := (theRows detect: [ :each | each key = 'working directory' ]) value.
	aLine := aCommand shellLine.
	self assert: (aLine beginsWith: 'cd ''' , aFolder , ''' && env -u ').
	self
		assert: (aCommand removedVariableNames
				allSatisfy: [ :each | aLine includesSubstring: ' -u ' , each , ' ' ]).
	self
		assert: (aLine
				includesSubstring: ' GTL_WORK_SESSION_DESCRIPTOR="${GTL_WORK_SESSION_DESCRIPTOR:?export GTL_WORK_SESSION_DESCRIPTOR first}" ').
	self assert: (aLine endsWith: aCommand commandLine).
	anElement := (aCommand gtShellLineFor: GtPhlowEmptyView new)
			asElementDo: [ :each | each ].
	(BlScripter new element: anElement) pulseUntilReady.
	self assert: (anElement query // BrEditor) anyOne text asString equals: aLine.
	self
		assert: ((aCommand shellLineIn: GtLExampleOtherShell new)
				beginsWith: 'Set-Location -LiteralPath "' , aFolder , '"; Remove-Item Env:').
	self
		assert: ((aCommand shellLineIn: GtLExampleOtherShell new)
				includesSubstring: 'if (-not $env:GTL_WORK_SESSION_DESCRIPTOR) { throw ''export GTL_WORK_SESSION_DESCRIPTOR first'' }; ').
	aPlain := GtLTraceCommand
			of: (GtLCommand executable: '/bin/echo' arguments: #('it''s'))
			mode: #ran.
	self assert: (aPlain shellLine beginsWith: 'env -u ').
	self assert: (aPlain shellLine endsWith: ' ''/bin/echo'' ''it''\''''s''').
	^ aLine
]

{ #category : 'examples' }
GtLWorkbenchTraceExamples >> createOperation [
	<gtExample>
	^ GtLWorkbenchExamples new createdWorkSession submissions history
		detect: [ :each | each kindKey = #create ]
]

{ #category : 'examples' }
GtLWorkbenchTraceExamples >> createRecordsTimesPerStep [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-14.2 every step of Create records when it started and ended'>
	| anOperation |
	anOperation := self createOperation.
	self assert: anOperation steps size > 10.
	anOperation steps
		do: [ :each | 
			self assert: each stepTrace startedAt notNil.
			self assert: each stepTrace endedAt notNil.
			self assert: each stepTrace endedAt >= each stepTrace startedAt ].
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchTraceExamples >> startImageRecordsItsSpawnOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 the Start image step traces one command, the spawn of the image, from its command object'>
	| aStep theCommands |
	aStep := self createOperation steps
			detect: [ :each | each label = 'Start image' ].
	theCommands := aStep stepTrace entries
			select: [ :each | each kindLabel = 'command' ].
	self assert: theCommands size equals: 1.
	self assert: theCommands first mode equals: #spawned.
	self
		assert: (theCommands first commandLine includesSubstring: 'GlamorousToolkit').
	self
		assert: (theCommands first variableNames includes: 'GTL_WORK_SESSION_DESCRIPTOR').
	^ aStep
]

{ #category : 'examples' }
GtLWorkbenchTraceExamples >> stepOf: aWorkSession running: aBlock [
	| anOperation |
	anOperation := GtLExampleStepsPlanner
			operationOf: #stopAgent
			in: aWorkSession
			steps: [ :aPlanner | aPlanner addStep: 'Example step' do: aBlock ].
	anOperation buildSteps.
	(anOperation stepFor: anOperation plan steps first) run.
	^ anOperation stepContextAt: 1
]

{ #category : 'examples' }
GtLWorkbenchTraceExamples >> stopImageRecordsTheQuitCallAndOneWaitForTheExit [
	<gtExample>
	<return: #GtLWorkSessionOperation>
	<gtLRequirement: 'agent-workbench/rule-17 agent-workbench/client-10.1 agent-workbench/rule-13 the Stop image operation records its remote save-and-quit call and one summarised wait per step: the save step waits until the image is gone, the exit step then finds it gone'>
	| anOperation theEntries theCalls |
	anOperation := GtLWorkbenchExamples new stoppedWorkSession submissions history
			detect: [ :each | each kindKey = #stopImage ].
	theEntries := anOperation steps flatCollect: [ :each | each stepTrace entries ].
	theCalls := theEntries select: [ :each | each kindLabel = 'remote call' ].
	self assert: theCalls size equals: 1.
	self
		assert: (theCalls first source includesSubstring: 'snapshot: true andQuit: true').
	anOperation steps
		do: [ :aStep | 
			| theWaits |
			theWaits := aStep stepTrace entries
					select: [ :each | each kindLabel = 'wait' ].
			self assert: theWaits size equals: 1.
			self assert: theWaits first outcome equals: #met ].
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchTraceExamples >> writeDescriptorRecordsTheFileOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-3 one descriptor write is one file entry, although writeJson: calls write: and write: calls replaceWith:'>
	| aStep theFiles |
	aStep := self createOperation steps
			detect: [ :each | each label = 'Create session folder' ].
	theFiles := aStep stepTrace entries select: [ :each | each kindLabel = 'file' ].
	self assert: theFiles size equals: 1.
	self assert: (theFiles first path endsWith: 'session.json').
	self assert: theFiles first change equals: #written.
	^ aStep
]
