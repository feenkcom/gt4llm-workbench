"
I am the examples of how every launch mode ends a launch whose run did not start: failed, cancelled right after the step that starts something outside the operation, and timed out. The core calls the mode's abandon:in:after: on each of these ends; a late agent never runs without an owner. ACP's end paths are in GtLWorkbenchAcpExamples.
"
Class {
	#name : 'GtLWorkbenchLaunchEndExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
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
	| aWorkSession aRunner anOperation aRun |
	aWorkSession := self workSessionWithAnEndedRunLaunchingWith: aLaunchMode.
	aRunner := aWorkSession environment processRunner.
	aRunner agentBehavior: #late.
	anOperation := self
			launchIn: aWorkSession
			cancellingAfter: aLaunchMode startStepLabel.
	aRun := aWorkSession latestRun.
	self assert: anOperation isCancelled.
	self assert: aRun outcome kind equals: #cancelled.
	self assert: (aWorkSession fileNamed: 'cancelled-' , aRun launchId) exists.
	self assert: aRunner startLateAgents isEmpty.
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
GtLWorkbenchLaunchEndExamples >> everyLaunchModeImplementsTheEndProtocol [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 agent-workbench/rule-9 the hook protocol of a launch mode is explicit; every concrete launch mode implements abandon:in:after: stop:in: isRunning:in: startStepLabel and addStartStepsTo:for:run: itself or through a concrete superclass'>
	| theProtocol theMissing |
	theProtocol := #(#addStartStepsTo:for:run: #abandon:in:after: #stop:in: #isRunning:in: #startStepLabel).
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
	aWorkSession environment processRunner agentBehavior: #exitsAtOnce.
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
	| aRequest aRunner anOperation aWorkSession aRun theLines theLate aProcess aStopped |
	aRequest := GtLWorkbenchExamples new request.
	aRunner := aRequest workbench environment processRunner.
	aRunner agentBehavior: #late.
	anOperation := aRequest workbench create: aRequest.
	aWorkSession := anOperation workSession.
	aRun := aWorkSession latestRun.
	theLines := (aWorkSession fileNamed: 'launch-' , aRun launchId , '.sh')
			contents lines.
	theLate := aRunner startLateAgents.
	aProcess := aRunner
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
				aProcess identity isAliveIn: aRunner}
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
	| aWorkSession aRunner anOperation aRun |
	aWorkSession := self workSessionWithAnEndedRunLaunchingWith: aLaunchMode.
	aRunner := aWorkSession environment processRunner.
	aRunner agentBehavior: #late.
	anOperation := aWorkSession launchAgent: 'Another question'.
	aRun := aWorkSession latestRun.
	self assert: anOperation isFailed.
	self assert: aRun outcome kind equals: #timedOut.
	self assert: aRunner startLateAgents isEmpty.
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
