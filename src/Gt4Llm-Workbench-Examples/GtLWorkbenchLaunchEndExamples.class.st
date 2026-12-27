"
I test how a run mode ends a launch whose run did not start.

The run did not start because the agent ended at once, the launch was cancelled right after the step that starts something outside the operation, or it timed out.

- on each of these ends the core calls the mode's {{gtMethod:GtLAgentLaunchMode>>#abandon:in:after:}}; a Terminal or detached launch writes the cancelled marker, so a wrapper that starts late exits and an agent that already started is stopped ({{gtMethod:GtLTerminalLaunchMode>>#refuseLateStartOf:in:}}): no agent runs without an owner
- a detached launch records its agent's process as soon as it spawns it, and its start step says that it opens no terminal
- every run mode implements the end protocol (abandon:in:after:, stop:in:, isRunning:in:, startStepLabel, addStartActionsTo:launchStep:host:), and a second cancel of an operation does nothing

The ends of an ACP launch are in {{gtClass:GtLWorkbenchAcpExamples}}. They run on the memory workbench of {{gtClass:GtLWorkbenchExamples}}, whose fake processes play an agent that ends at once or starts late.

{{gtExample:GtLWorkbenchLaunchEndExamples>>#terminalLaunchCancelledAfterOpenTerminalLeavesNoAgentWithoutAnOwner|codeExpanded=false|previewExpanded=true|previewShow=#gtStepsFor:|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchLaunchEndExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples' }
GtLWorkbenchLaunchEndExamples >> cancelOfAnOperationIsIdempotent [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a second cancel does nothing, so a subscriber that cancels on the change that cancel announces never re-enters it'>
	| aWorkSession anOperation theCount aSubscription |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anOperation := GtLWorkSessionOperation
			kindKey: #stopAgent
			workSession: aWorkSession.
	theCount := 0.
	aSubscription := aWorkSession announcer
			when: GtLWorkSessionChanged
			send: #value:
			to: [ :anAnnouncement | 
				theCount := theCount + 1.
				theCount < 5 ifTrue: [ anOperation cancel ] ].
	[ anOperation cancel ]
		ensure: [ aWorkSession announcer removeSubscription: aSubscription ].
	self assert: anOperation isCancelRequested.
	self assert: theCount equals: 1.
	^ anOperation
]

{ #category : 'accessing' }
GtLWorkbenchLaunchEndExamples >> cancelledLaunchWith: aLaunchMode [
	| aWorkSession aProcessService anOperation aRun |
	aWorkSession := self workSessionWithAnEndedRunLaunchingWith: aLaunchMode.
	aProcessService := aWorkSession environment host processes.
	aProcessService agentBehavior: #late.
	anOperation := self
			launchIn: aWorkSession
			cancellingAfter: aLaunchMode startStepLabel.
	aRun := aWorkSession latestRun.
	self assert: anOperation isCancelled.
	self assert: aRun outcome kind equals: #cancelled.
	self assert: (aWorkSession fileNamed: 'cancelled-' , aRun launchId) exists.
	self assert: aProcessService startLateAgents isEmpty.
	self assert: aRun hasEnded.
	self assert: (aRun endReason includesSubstring: 'launch abandoned').
	self
		assert: ((anOperation steps detect: [ :each | each state = #cancelled ]) message
				includesSubstring: 'launch abandoned').
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchLaunchEndExamples >> detachedLaunchCancelledAfterTheProcessStartLeavesNoAgentWithoutAnOwner [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a detached launch cancelled between Start agent process and the wait leaves no agent that nobody owns'>
	^ self cancelledLaunchWith: GtLDetachedLaunchMode new
]

{ #category : 'examples' }
GtLWorkbenchLaunchEndExamples >> detachedLaunchRecordsItsAgentWhenItStartsTheProcess [
	"A detached wrapper execs the agent, so the process Start agent process spawns is the agent: its identity is in session.json as soon as that step is done, before Wait for the agent process. A workbench image that quits between the two steps reads the run back with its agent, alive, and does not call it ended."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a detached launch records its agent''s process at Start agent process, so a launch cut before the wait still knows its agent'>
	| aWorkSession aSnapshot aSubscription anOperation aRun aRunBack anIdentity |
	aWorkSession := self
			workSessionWithAnEndedRunLaunchingWith: GtLDetachedLaunchMode new.
	aSubscription := aWorkSession announcer
			when: GtLWorkSessionChanged
			send: #value:
			to: [ :anAnnouncement | 
				(aSnapshot isNil and: [ aWorkSession queue current notNil ])
					ifTrue: [ | theSteps |
						theSteps := aWorkSession queue current steps.
						((theSteps
							anySatisfy: [ :each | each label = 'Start agent process' and: [ each state = #done ] ])
							and: [ theSteps
									noneSatisfy: [ :each | each label = 'Wait for the agent process' and: [ each state = #done ] ] ])
							ifTrue: [ aSnapshot := STONJSON
										fromString: (aWorkSession fileNamed: 'session.json') contents ] ] ].
	anOperation := [ aWorkSession launchAgent: 'Another question' ]
			ensure: [ aWorkSession announcer removeSubscription: aSubscription ].
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aSnapshot notNil.
	aRun := aWorkSession latestRun.
	aRunBack := ((aSnapshot at: 'conversations')
			flatCollect: [ :each | each at: 'runs' ])
			detect: [ :each | (each at: 'launchId') = aRun launchId ].
	self assert: (aRunBack at: 'outcome') isNil.
	anIdentity := GtLProcessIdentity fromDictionary: (aRunBack at: 'identity').
	self assert: anIdentity pid equals: aRun identity pid.
	self assert: (anIdentity isAliveIn: aWorkSession environment host processes).
	^ aRunBack
]

{ #category : 'examples' }
GtLWorkbenchLaunchEndExamples >> detachedLaunchThatTimedOutLeavesNoAgentWithoutAnOwner [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a detached launch that timed out is abandoned through the hook'>
	^ self timedOutLaunchWith: GtLDetachedLaunchMode new
]

{ #category : 'examples' }
GtLWorkbenchLaunchEndExamples >> detachedLaunchWhoseAgentEndedAtOnceIsAbandoned [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a failed detached launch is abandoned through the hook'>
	^ self failedLaunchWith: GtLDetachedLaunchMode new
]

{ #category : 'examples' }
GtLWorkbenchLaunchEndExamples >> detachedStartSaysItOpensNoTerminal [
	"The start step of a launch says what it starts as its run mode does it: a Terminal launch opens a terminal, a detached one starts the agent's process without one."

	<gtExample>
	<return: #GtLOperation>
	<gtLRequirement: 'agent-workbench/rule-7 the start step of a detached launch says that it starts the agent''s process without a terminal'>
	| aWorkSession anOperation aStart |
	aWorkSession := self
			workSessionWithAnEndedRunLaunchingWith: GtLDetachedLaunchMode new.
	anOperation := aWorkSession launchAgent: 'Another question'.
	self assert: anOperation isDone description: [ anOperation summary ].
	aStart := (anOperation plan steps
			detect: [ :each | each action isKindOf: GtLStartAgentProcessAction ]) action.
	self assert: aStart label equals: 'Start agent process'.
	self
		assert: aStart intent
		equals: 'starts the agent''s process without a terminal; from here stopping means stopping the agent'.
	self
		assert: (GtLStartAgentProcessAction launchStep: 1 label: 'Open terminal' hostIntent: #terminalLaunch) intent
		equals: 'opens the terminal that runs the agent; from here stopping means stopping the agent'.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchLaunchEndExamples >> everyLaunchModeImplementsTheEndProtocol [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 agent-workbench/rule-9 the hook protocol of a launch mode is explicit; every concrete launch mode implements abandon:in:after: stop:in: isRunning:in: startStepLabel and addStartActionsTo:launchStep:host: itself or through a concrete superclass'>
	| theProtocol theMissing |
	theProtocol := #(#addStartActionsTo:launchStep:host: #abandon:in:after: #stop:in: #isRunning:in: #startStepLabel).
	self
		assert: (theProtocol
				allSatisfy: [ :each | (GtLAgentLaunchMode >> each) isSubclassResponsibility ]).
	theMissing := GtLAgentLaunchMode allSubclasses
			flatCollect: [ :aClass | 
				(theProtocol
					reject: [ :each | (aClass lookupSelector: each) methodClass ~~ GtLAgentLaunchMode ])
					collect: [ :each | aClass name , '>>' , each ] ].
	self assert: theMissing isEmpty description: [ theMissing printString ].
	self
		assert: (GtLNoAgentLaunchMode new
				abandon: nil
				in: nil
				after: nil) isNil.
	^ GtLAgentLaunchMode allSubclasses
]

{ #category : 'accessing' }
GtLWorkbenchLaunchEndExamples >> failedLaunchWith: aLaunchMode [
	| aWorkSession anOperation aRun |
	aWorkSession := self workSessionWithAnEndedRunLaunchingWith: aLaunchMode.
	aWorkSession environment host processes agentBehavior: #exitsAtOnce.
	anOperation := aWorkSession launchAgent: 'Another question'.
	aRun := aWorkSession latestRun.
	self assert: anOperation isFailed.
	self assert: aRun outcome kind equals: #failed.
	self assert: (aWorkSession fileNamed: 'cancelled-' , aRun launchId) exists.
	self assert: aRun hasEnded.
	self
		assert: (anOperation failedStep message includesSubstring: 'launch abandoned').
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchLaunchEndExamples >> lateTerminalAgentOfAGivenUpLaunchNeverRunsWithoutAnOwner [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 agent-workbench/rule-9 a terminal agent that starts after its launch timed out never runs without an owner: the wrapper writes its pid file, then exits when the cancelled marker exists; an agent whose pid file is there when the launch gives up is stopped'>
	| aRequest aProcessService anOperation aWorkSession aRun theLines theLate aProcess aStopped |
	aRequest := GtLWorkbenchExamples new request.
	aProcessService := aRequest workbench environment host processes.
	aProcessService agentBehavior: #late.
	anOperation := aRequest workbench create: aRequest.
	aWorkSession := anOperation workSession.
	aRun := aWorkSession latestRun.
	theLines := (aWorkSession fileNamed: 'launch-' , aRun launchId , '.sh')
			contents lines.
	theLate := aProcessService startLateAgents.
	aProcess := aProcessService
			newProcess: #agent
			command: (GtLCommand executable: 'claude' arguments: #()).
	(aWorkSession fileNamed: 'run-' , aRun launchId , '.pid')
		ensureDelete;
		writeStreamDo: [ :aStream | aStream nextPutAll: aProcess pid printString ].
	aStopped := GtLTerminalLaunchMode new refuseLateStartOf: aRun in: aWorkSession.
	self
		assert: {anOperation isFailed.
				(aWorkSession fileNamed: 'cancelled-' , aRun launchId) exists.
				theLate isEmpty.
				(theLines findFirst: [ :each | each beginsWith: 'echo $$' ])
					< (theLines findFirst: [ :each | each beginsWith: 'if [ -e ' ]).
				(theLines findFirst: [ :each | each beginsWith: 'if [ -e ' ])
					< (theLines findFirst: [ :each | each beginsWith: 'exec ' ]).
				aStopped includesSubstring: 'was stopped'.
				aProcess identity isAliveIn: aProcessService}
		equals: {true.
				true.
				true.
				true.
				true.
				true.
				false}.
	^ anOperation
]

{ #category : 'accessing' }
GtLWorkbenchLaunchEndExamples >> launchIn: aWorkSession cancellingAfter: aStepLabel [
	"Cancels the launch as soon as aStepLabel is done, as a user's Cancel that arrives while that step runs; the handler guards against re-entry, cancel announces."

	| aSubscription |
	aSubscription := aWorkSession announcer
			when: GtLWorkSessionChanged
			send: #value:
			to: [ :anAnnouncement | 
				aWorkSession queue current
					ifNotNil: [ :anOperation | 
						(anOperation isCancelRequested not
							and: [ anOperation steps
									anySatisfy: [ :each | each label = aStepLabel and: [ each state = #done ] ] ])
							ifTrue: [ anOperation cancel ] ] ].
	^ [ aWorkSession launchAgent: 'Another question' ]
		ensure: [ aWorkSession announcer removeSubscription: aSubscription ]
]

{ #category : 'examples' }
GtLWorkbenchLaunchEndExamples >> terminalLaunchCancelledAfterOpenTerminalLeavesNoAgentWithoutAnOwner [
	<gtExample>
	<return: #GtLWorkSessionOperation>
	<gtLRequirement: 'agent-workbench/rule-7 a launch cancelled between Open terminal and the wait leaves no Claude that nobody owns: the hook writes the cancelled marker, the wrapper that starts late exits, the run ends and the cancelled step says so'>
	^ self cancelledLaunchWith: GtLTerminalLaunchMode new
]

{ #category : 'examples' }
GtLWorkbenchLaunchEndExamples >> terminalLaunchThatTimedOutLeavesNoAgentWithoutAnOwner [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a terminal launch that timed out is abandoned through the hook: a wrapper that starts late exits and the run ends'>
	^ self timedOutLaunchWith: GtLTerminalLaunchMode new
]

{ #category : 'examples' }
GtLWorkbenchLaunchEndExamples >> terminalLaunchWhoseAgentEndedAtOnceIsAbandoned [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a failed terminal launch (the agent ended at once) is abandoned through the hook: the marker is written and the run ends'>
	^ self failedLaunchWith: GtLTerminalLaunchMode new
]

{ #category : 'accessing' }
GtLWorkbenchLaunchEndExamples >> timedOutLaunchWith: aLaunchMode [
	| aWorkSession aProcessService anOperation aRun |
	aWorkSession := self workSessionWithAnEndedRunLaunchingWith: aLaunchMode.
	aProcessService := aWorkSession environment host processes.
	aProcessService agentBehavior: #late.
	anOperation := aWorkSession launchAgent: 'Another question'.
	aRun := aWorkSession latestRun.
	self assert: anOperation isFailed.
	self assert: aRun outcome kind equals: #timedOut.
	self assert: aProcessService startLateAgents isEmpty.
	self assert: aRun hasEnded.
	self
		assert: (anOperation failedStep message includesSubstring: 'launch abandoned').
	^ anOperation
]

{ #category : 'accessing' }
GtLWorkbenchLaunchEndExamples >> workSessionWithAnEndedRunLaunchingWith: aLaunchMode [
	| aWorkSession |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	aWorkSession spec launchMode: aLaunchMode.
	^ aWorkSession
]
