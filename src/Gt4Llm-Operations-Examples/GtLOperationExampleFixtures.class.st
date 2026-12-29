"
I provide what the examples of the operation core build on: environments on a fake host, targets with their journals, example plans, and waits that end.

My entry methods:
- {{gtMethod:GtLOperationExampleFixtures>>#environment}}: an operation environment of the image vm1 on a fake macOS host ({{gtClass:GtLFakeHost}}), holding the lease, with {{gtClass:GtLExamplePlanner}} registered; its waits poll every 2 ms and a tree stop waits 100 ms after TERM
- {{gtMethod:GtLOperationExampleFixtures>>#secondImageOn:}}: a second image vm2 on the same files, for a restart or a lease that moves
- {{gtMethod:GtLOperationExampleFixtures>>#installation:in:}}: the target installation:gt-1, with its journal and its folder as resource
- {{gtMethod:GtLOperationExampleFixtures>>#planOn:with:}}: a plan of given actions on a target
- {{gtMethod:GtLOperationExampleFixtures>>#waitForTheEndOf:}}: a wait until an operation's end is settled that fails instead of hanging, the one the examples use

The other methods, by group: environments of another system and a second lease holder; targets whose journal or behaviour an example breaks or holds, and a parent and child target; plans from a request, a failed change with its undo pending, a parent with a gated child; waits, forks and the read-back of an operation after a restart.

The example classes of this package are my subclasses, and {{gtClass:GtLInvariantChecker}} uses me. The examples of the packages built on the core (Gt4Llm-Operations-Beacon-Examples, Gt4Llm-Operations-Images-Examples and those of its clients) subclass or use me too, so a change of mine can change their results.
"
Class {
	#name : 'GtLOperationExampleFixtures',
	#superclass : 'Object',
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'asserting' }
GtLOperationExampleFixtures >> assertView: aSelector of: anObject [
	"The view aSelector of anObject renders without error, as the inspector shows it (a forward view as the view it forwards to)."

	| aView aResult |
	aView := anObject perform: aSelector with: GtPhlowEmptyView new.
	(aView respondsTo: #computeForwardedView)
		ifTrue: [ aView := aView computeForwardedView ].
	aResult := GtPhlowViewTester new testView: aView.
	self
		assert: aResult isOk
		description: [ aSelector , ' fails on ' , anObject printString ]
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> block: aKey to: aValue on: aHost [
	aHost writeJson: Dictionary new to: (GtLExampleSettingAction blockerIn: 'gt-1' key: aKey value: aValue)
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> blocker: aName [
	^ GtLLocation root: 'images' path: 'gt-1/' , aName , '.lock'
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> blockingTargetIn: anEnvironment [
	| aTarget |
	aTarget := GtLExampleBlockingOperationTarget
			id: 'installation:gt-1'
			environment: anEnvironment
			journal: (GtLJournal
					file: (anEnvironment host fileAt: (GtLLocation root: 'journals' path: 'gt-1.jsonl')))
			factSource: (self factSourceIn: anEnvironment).
	^ aTarget
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> countOf: aName [
	^ GtLExampleHookAction countOf: aName
]

{ #category : 'asserting' }
GtLOperationExampleFixtures >> deny: aBoolean [
	self assert: aBoolean not
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> environment [
	^ (self environmentOn: GtLHost macOS vmSession: 'vm1')
		register: GtLExamplePlanner new;
		yourself
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> environmentOn: aSystemHost vmSession: aString [
	"An environment on the fake host of aSystemHost's system (GtLHost macOS, linux or windows): it fakes every effect and keeps that system's rules."

	| anEnvironment |
	anEnvironment := self
			exampleEnvironmentOn: (GtLFakeHost on: aSystemHost)
			vmSession: aString.
	anEnvironment noteLeaseHolder: aString.
	^ anEnvironment
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> exampleEnvironmentOn: aHost vmSession: aString [
	"An environment of the role launcher whose waits poll every 2 ms and whose tree stops wait 100 ms after TERM, so examples do not wait for the production poll and timeout, and a wait of an example for a tree stop has a margin of seconds."

	^ (GtLOperationEnvironment role: 'launcher' vmSession: aString host: aHost)
		poller: (GtLConditionPoller new pollInterval: 2 milliSeconds);
		terminateTimeout: 100 milliSeconds;
		yourself
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> factSourceIn: anEnvironment [
	"The facts of an installation of the core's examples: none; a subclass gives the ones its planners read."

	^ GtLBlockFactSource new
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> failedChangeOf: theNames on: aTarget [
	"An operation that changed each name and then failed, while every undo was blocked: its undo is pending."

	| theActions anOperation |
	theNames
		do: [ :each | aTarget environment host writeJson: Dictionary new to: (self blocker: each) ].
	theActions := (theNames
			collect: [ :each | GtLExampleChangeAction name: each blocker: (self blocker: each) ])
			asOrderedCollection.
	theActions add: (GtLExampleFailAction reason: 'the image did not start').
	anOperation := aTarget environment runner
			submit: (self planOn: aTarget with: theActions).
	self assert: anOperation state equals: #failed.
	self assert: anOperation pendingUndo actions size equals: theNames size.
	^ anOperation
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> faultyTarget: aName in: anEnvironment [
	| aTarget |
	aTarget := GtLOperationTarget
			id: 'installation:' , aName
			environment: anEnvironment
			journal: (GtLExampleFaultyJournal
					file: (anEnvironment host
							fileAt: (GtLLocation root: 'journals' path: aName , '.jsonl')))
			factSource: (self factSourceIn: anEnvironment).
	^ aTarget
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> fork: aBlock at: aPriority [
	"A forked block of an example never lets an error out."

	| aProcess |
	aProcess := [ [ aBlock value ] on: Error do: [ :anError | anError return: nil ] ] newProcess.
	aProcess priority: aPriority.
	aProcess name: 'GtLOperationExampleFixtures'.
	^ aProcess
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> forkingEnvironment [
	^ self environment
		scheduler: GtLForkingScheduler new;
		yourself
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> gate [
	^ 'gate-' , (UUID new asString first: 8)
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> hook: aName undo: anUndoName [
	^ GtLExampleHookAction hook: aName undo: anUndoName
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> installation [
	| anEnvironment aTarget |
	anEnvironment := self environment.
	aTarget := self installation: 'gt-1' in: anEnvironment.
	^ aTarget
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> installation: aName in: anEnvironment [
	^ self installation: aName in: anEnvironment facts: (self factSourceIn: anEnvironment)
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> installation: aName in: anEnvironment facts: aFactSource [
	| aJournal aTarget |
	aJournal := GtLJournal
			file: (anEnvironment host
					fileAt: (GtLLocation root: 'journals' path: aName , '.jsonl')).
	aTarget := GtLOperationTarget
			id: 'installation:' , aName
			environment: anEnvironment
			journal: aJournal
			factSource: aFactSource.
	^ aTarget
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> labelsOf: theUndos [
	^ (theUndos collect: [ :each | each value label ]) asArray
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> millisecondsToRun: aBlock [
	| aStart |
	aStart := Time millisecondClockValue.
	aBlock value.
	^ Time millisecondClockValue - aStart
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> parentWithAGatedChild [
	"A parent that runs a child waiting at a gate that never opens: answers the parent and its environment once the child's step runs in the child's own process (before, the parent may still be inside the child's submit)."

	| anEnvironment aWorkbench aParent |
	anEnvironment := self environment
			scheduler: GtLForkingScheduler new;
			yourself.
	anEnvironment register: GtLExamplePlanner new.
	aWorkbench := self workbenchTargetIn: anEnvironment.
	self installation: 'gt-1' in: anEnvironment.
	aParent := anEnvironment runner
			submit: (self
					planOn: aWorkbench
					with: {GtLExampleRunChildAction
								kind: 'example'
								target: 'installation:gt-1'
								request: (Dictionary new
										at: 'gate' put: 'never-opened-child-gate';
										yourself)}).
	self
		waitUntil: [ aParent childOperations notEmpty
				and: [ aParent childOperations first stepRuns first state = #running ] ].
	^ aParent -> anEnvironment
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> plan: aRequest on: aTarget [
	^ GtLExamplePlanner new planFor: aRequest asDictionary on: aTarget
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> planOn: aTarget with: theActions [
	| aPlan |
	aPlan := GtLPlan new
			id: aTarget environment ids next;
			kindKey: 'example';
			label: 'Example';
			targetId: aTarget id;
			epoch: aTarget epoch;
			planner: GtLExamplePlanner new;
			yourself.
	theActions do: [ :each | aPlan add: each ].
	aPlan basis: Dictionary new.
	^ aPlan
]

{ #category : 'support' }
GtLOperationExampleFixtures >> planRetryOf: aRequest on: aTarget [
	"The Retry repair of the examples' kind, as a client's retry planner makes it: aRequest planned again, repairing the last operation of the kind on aTarget."

	^ aTarget
		plan: ((aTarget environment plannerAt: 'example') planFor: aRequest on: aTarget)
		repairsTheLastOperationOfKind: 'example'
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> readBack: anOperation on: aTarget [
	^ aTarget operations detect: [ :each | each id = anOperation id ]
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> readBackOf: anOperation in: anEnvironment [
	^ (self installation: 'gt-1' in: anEnvironment) operations detect: [ :each | each id = anOperation id ]
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> secondImageOn: anEnvironment [
	"vm2 on the same disk, with the planners of the examples."

	^ (self exampleEnvironmentOn: anEnvironment host vmSession: 'vm2')
		register: GtLExamplePlanner new;
		yourself
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> secondLeaseHolderOn: anEnvironment [
	"Another image on the same disk that notes itself as the lease holder."

	^ (self secondImageOn: anEnvironment)
		noteLeaseHolder: 'vm2';
		yourself
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> session: aName in: anEnvironment parent: aWorkbench [
	^ (GtLOperationTarget
		id: 'workSession:' , aName
		environment: anEnvironment
		journal: (GtLJournal file: (anEnvironment host fileAt: (GtLLocation root: 'sessions' path: aName , '/logs/operations.jsonl')))
		factSource: GtLBlockFactSource new)
		parentJournal: aWorkbench journal;
		yourself
]

{ #category : 'asserting' }
GtLOperationExampleFixtures >> should: aBlock raise: anExceptionClass [
	self assert: ([ aBlock value. false ] on: anExceptionClass do: [ :anError | anError return: true ])
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> unblock: aKey to: aValue on: aHost [
	aHost deleteTree: (GtLExampleSettingAction blockerIn: 'gt-1' key: aKey value: aValue)
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> value: aKey on: aHost [
	^ GtLExampleSettingAction valueIn: 'gt-1' key: aKey on: aHost
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> waitForTheEndOf: anOperation [
	"Until anOperation's end is settled (isEndSettled): the runner released what it held and its whenEnded: blocks ran, so a next submit is not refused as busy by it. An operation stopped by another lease holder or by an image start is settled too, once the runner released its target; leaseLost only ends the wait sooner for it. The examples wait through this one fixture, in real time, also those whose environment has a fake poller that takes no time."

	self
		waitUntil: [ anOperation isEndSettled
				or: [ anOperation isEnded and: [ anOperation leaseLost notNil ] ] ]
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> waitUntil: aBlock [
	"Polls aBlock until it holds, failing after 30 s: the operations it waits for run at the background priority, which a busy image (a build with its UI open) runs late, so the limit only ends a wait that never comes."

	| aDeadline |
	aDeadline := Time millisecondClockValue + 30000.
	[ aBlock value ]
		whileFalse: [ Time millisecondClockValue > aDeadline
				ifTrue: [ ^ self error: 'the condition did not hold within 30 s' ].
			(Delay forMilliseconds: 2) wait ]
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> within: aDuration value: aBlock [
	"The value of aBlock, run in a process of lower priority that is ended when it overruns aDuration, so that an example of something that could loop for ever (a read of a folder on a real disk) ends and fails."

	| aDone aResult aFailure aProcess |
	aDone := Semaphore new.
	aProcess := [ [ aResult := aBlock value ]
			on: Error
			do: [ :anError | 
				aFailure := anError messageText.
				anError return: nil ].
		aDone signal ]
			forkAt: Processor activePriority - 1
			named: 'GtL example step with a time limit'.
	(aDone waitTimeoutMilliseconds: aDuration asMilliSeconds)
		ifTrue: [ GtLProcessTerminator terminate: aProcess.
			^ self error: 'it did not end within ' , aDuration printString ].
	aFailure ifNotNil: [ ^ self error: aFailure ].
	^ aResult
]

{ #category : 'fixtures' }
GtLOperationExampleFixtures >> workbenchTargetIn: anEnvironment [
	^ GtLOperationTarget
		id: 'workbench'
		environment: anEnvironment
		journal: (GtLJournal file: (anEnvironment host fileAt: (GtLLocation root: 'journals' path: 'workbench.jsonl')))
		factSource: GtLBlockFactSource new
]
