"
I test that the steps and actions of the operation core run unchanged on the host of a workbench example environment.

That host is a {{gtClass:GtLFakeHost}} over the workbench's fake processes service ({{gtClass:GtLFakeWorkbenchProcesses}}, set up by {{gtMethod:GtLWorkbenchExamples>>#fakeEnvironmentWithHome:on:}}), so no real process starts. The examples cover:
- a core step ({{gtClass:GtLStepContext}}) runs a command, spawns and owns a process and runs a long command through that host ({{gtMethod:GtLWorkbenchCoreStepExamples>>#aCoreStepRunsItsProcessesOnTheHostOfAWorkbenchExampleEnvironment}})
- a cancel stops what the step owns, also a process that ignores TERM and starts a new child on each TERM ({{gtMethod:GtLWorkbenchCoreStepExamples>>#aCancelStopsAnOwnedProcessThatStartsAChildOnEachTerm}})
- a typed action of the core, which knows nothing of the workbench, runs inside a work session's operation on the workbench's host ({{gtMethod:GtLWorkbenchCoreStepExamples>>#aGenericCoreActionRunsInsideAWorkSessionOperation}}, {{gtClass:GtLWorkSessionOperation}})

{{gtExample:GtLWorkbenchCoreStepExamples>>#aGenericCoreActionRunsInsideAWorkSessionOperation|codeExpanded=false|previewExpanded=true|previewShow=#gtStepsFor:|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchCoreStepExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Operations',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Operations'
}

{ #category : 'examples' }
GtLWorkbenchCoreStepExamples >> aCancelStopsAnOwnedProcessThatStartsAChildOnEachTerm [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 agent-workbench/client-6.6 the undo of an owned process stops its whole tree before it KILLs it: a process that ignores TERM and starts a new child on each TERM leaves no process behind'>
	| aWorkbench aProcessService anEnvironment theChildren aRoot anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aProcessService := aWorkbench system host processes.
	anEnvironment := self environmentOnTheHostOf: aWorkbench.
	theChildren := OrderedCollection new.
	anOperation := self
			submitIn: anEnvironment
			steps: {'Spawn a process that ignores TERM'
						-> [ :aStep | 
							aRoot := aStep
									own: (aStep
											spawn: (GtLCommand executable: '/bin/sh' arguments: #('-c' 'trap "" TERM; sleep 60'))).
							(aProcessService processes at: aRoot pid) beHanging.
							aProcessService
								whenTermReaches: (aProcessService processes at: aRoot pid)
								do: [ theChildren
										add: ((aProcessService
												newChildOf: (aProcessService processes at: aRoot pid)
												kind: #other)
												beHanging;
												yourself) ] ].
					'Wait for the cancel'
						-> [ :aStep | aStep waitUntil: [ false ] timeout: 30 seconds ]}.
	self waitUntil: [ anOperation stepRuns last state = #running ].
	anOperation cancel.
	self waitForTheEndOf: anOperation.
	self assert: anOperation state equals: #cancelled.
	self assert: theChildren size >= 2.
	self assert: (aProcessService processes includesKey: aRoot pid) not.
	self
		assert: (theChildren
				noneSatisfy: [ :each | aProcessService processes includesKey: each pid ])
		description: [ 'a child started on a TERM outlived the undo' ].
	self assert: (theChildren allSatisfy: [ :each | each signals last = 'KILL' ]).
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchCoreStepExamples >> aCoreStepRunsItsProcessesOnTheHostOfAWorkbenchExampleEnvironment [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 agent-workbench/rule-24 a core step runs a command, spawns and owns a process and runs a long command on the host of a workbench example environment (a fake host over the workbench''s fake processes service), each traced; a cancel stops the process it owns'>
	| aWorkbench aProcessService anEnvironment aResult aSpawned anExitCode anOperation theCommands |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aProcessService := aWorkbench system host processes.
	anEnvironment := self environmentOnTheHostOf: aWorkbench.
	self assert: (anEnvironment host isKindOf: GtLFakeHost).
	self assert: anEnvironment host processes == aProcessService.
	anOperation := self
			submitIn: anEnvironment
			steps: {'Run a command'
						-> [ :aStep | aResult := aStep run: (GtLCommand executable: '/bin/echo' arguments: #('hello')) ].
					'Spawn and own a process'
						-> [ :aStep | 
							aSpawned := aStep
									own: (aStep spawn: (GtLCommand executable: '/bin/sleep' arguments: #('60'))) ].
					'Run a long command'
						-> [ :aStep | 
							anExitCode := aStep
									runLong: (GtLCommand executable: '/usr/bin/true' arguments: #())
									exitCodeFile: (GtLLocation root: 'logs' path: 'true.exit')
									processFile: nil
									leaving: #()
									timeout: 5 seconds
									progress: [  ] ].
					'Wait for the cancel'
						-> [ :aStep | aStep waitUntil: [ false ] timeout: 30 seconds ]}.
	self waitUntil: [ anOperation stepRuns last state = #running ].
	self assert: aResult exitCode equals: 0.
	self assert: anExitCode equals: 0.
	self assert: (anEnvironment host isAlive: aSpawned).
	theCommands := aProcessService commands collect: [ :each | each executable ].
	self
		assert: (theCommands includesAll: #('/bin/echo' '/bin/sleep' '/usr/bin/true')).
	anOperation cancel.
	self waitForTheEndOf: anOperation.
	self assert: anOperation state equals: #cancelled.
	self assert: (aProcessService processes includesKey: aSpawned pid) not.
	self assert: (anEnvironment host isAlive: aSpawned) not.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchCoreStepExamples >> aGenericCoreActionRunsInsideAWorkSessionOperation [
	"A typed action of the core that knows nothing of the workbench (it writes, checks and deletes a file at a location of the workbench's root, resolved by its step and changed through its step's host) runs as a step of a work-session operation: the operation's host is the workbench's own (GtLWorkbenchSystem>>#host), the fake host here, which records each call."

	<gtExample>
	<return: #GtLWorkSessionOperation>
	<gtLRequirement: 'agent-workbench/rule-7 a typed action of the core (exists:, writeJson:to:, deleteTree: on its step''s host) runs inside a work-session operation, on the workbench''s host'>
	| aWorkSession aHost aFile anOperation theIntents |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aHost := aWorkSession system host.
	aFile := GtLLocation root: 'workbench' path: 'example/written.json'.
	anOperation := GtLExampleStepsPlanner
			submit: #refreshConfiguration
			in: aWorkSession
			steps: [ :aPlanner | 
				aPlanner
					addAction: (GtLExampleWriteJsonAction
							file: aFile
							contents: (Dictionary new
									at: 'written' put: true;
									yourself)).
				aPlanner addAction: (GtLExampleDeleteFileAction file: aFile) ].
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: anOperation class equals: GtLWorkSessionOperation.
	self
		assert: (anOperation stepRuns collect: [ :each | each state ]) asArray
		equals: #(#done #done).
	self
		assert: (aWorkSession workbench operationEnvironment fileAt: aFile) exists not.
	theIntents := (aHost changes collect: [ :each | each at: 'intent' ]) asArray.
	self assert: (theIntents includes: #replaceFile).
	self assert: (theIntents includes: #deleteTree).
	^ anOperation
]

{ #category : 'fixtures' }
GtLWorkbenchCoreStepExamples >> environmentOnTheHostOf: aWorkbench [
	"A core environment on the host of the workbench example environment, which forks its operations, polls every 2 ms and waits 50 ms after TERM."

	^ (GtLOperationEnvironment
		role: 'workbench'
		vmSession: 'vm-core-steps'
		host: aWorkbench system host)
		poller: (GtLConditionPoller new pollInterval: 2 milliSeconds);
		terminateTimeout: 50 milliSeconds;
		scheduler: GtLForkingScheduler new;
		yourself
]

{ #category : 'fixtures' }
GtLWorkbenchCoreStepExamples >> submitIn: anEnvironment steps: theLabelsAndBlocks [
	| aTarget aPlan |
	aTarget := GtLOperationTarget
			id: 'core-steps'
			environment: anEnvironment
			journal: (GtLJournal file: FileSystem memory / 'journal.jsonl')
			factSource: GtLBlockFactSource new.
	aPlan := GtLPlan new
			id: anEnvironment ids next;
			kindKey: 'coreSteps';
			label: 'Core steps';
			targetId: aTarget id;
			epoch: 0;
			planner: GtLExamplePlanner new;
			yourself.
	theLabelsAndBlocks
		do: [ :each | aPlan add: (GtLBlockAction label: each key do: each value) ].
	^ anEnvironment runner
		submit: aPlan
		confirmed: nil
		requester: 'example'
		cause: nil
		parent: nil
]

{ #category : 'fixtures' }
GtLWorkbenchCoreStepExamples >> waitForTheEndOf: anOperation [
	GtLOperationExampleFixtures new waitForTheEndOf: anOperation
]

{ #category : 'fixtures' }
GtLWorkbenchCoreStepExamples >> waitUntil: aBlock [
	"A margin that a loaded machine does not exhaust: the steps here wait 50 ms at most."

	| aDeadline |
	aDeadline := Time millisecondClockValue + 20000.
	[ aBlock value ]
		whileFalse: [ Time millisecondClockValue > aDeadline
				ifTrue: [ ^ self error: 'the condition did not hold within 20 s' ].
			(Delay forMilliseconds: 5) wait ]
]
