"
I test child operations: a parent operation that runs a plan on another target as its child ({{gtClass:GtLExampleRunChildAction}}).

They cover:
- a cancel or a terminate of the parent reaches its running child, and a cancelled parent ends after its child, cancelled, not failed ({{gtMethod:GtLOperationChildrenExamples>>#cancellingAParentCancelsItsRunningChild}})
- a parent waits for its child at most the timeout its plan names, then cancels it
- a child whose started line cannot be written is rolled back and leaves its parent
- an operation shows its owned processes apart from its child operations ({{gtMethod:GtLOperationChildrenExamples>>#anOperationShowsItsOwnedProcessesApartFromItsChildOperations}})

{{gtExample:GtLOperationChildrenExamples>>#anOperationShowsItsOwnedProcessesApartFromItsChildOperations|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLOperationChildrenExamples',
	#superclass : 'GtLOperationExampleFixtures',
	#category : 'Gt4Llm-Operations-Examples-Records',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Records'
}

{ #category : 'examples - children' }
GtLOperationChildrenExamples >> aCancelledParentEndsAfterItsChild [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.4 a cancelled parent ends after its child'>
	| aParent aChild wasChildEnded |
	aParent := self parentWithAGatedChild key.
	aChild := aParent childOperations first.
	aParent whenEnded: [ :anEnded | wasChildEnded := aChild isEnded ].
	aParent cancel.
	self waitUntil: [ wasChildEnded notNil ].
	self assert: wasChildEnded.
	self assert: aChild state equals: #cancelled.
	^ aParent
]

{ #category : 'examples - children' }
GtLOperationChildrenExamples >> aChildRolledBackLeavesItsParent [
	"A child whose started line cannot be written is rolled back, and leaves its parent's children, so the parent's end does not wait for it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 a child rolled back leaves its parent'>
	| anEnvironment aWorkbench aChild aParent aWaited |
	anEnvironment := self environment.
	aWorkbench := self workbenchTargetIn: anEnvironment.
	aChild := self faultyTarget: 'gt-1' in: anEnvironment.
	aChild journal fail: 'started' after: 0.
	aWaited := self
			millisecondsToRun: [ aParent := anEnvironment runner
						submit: (self
								planOn: aWorkbench
								with: {GtLExampleRunChildAction
											kind: 'example'
											target: 'installation:gt-1'
											request: (Dictionary new
													at: 'settings' put: #(#('a' 'v0' 'v1'));
													yourself)}) ].
	self assert: aParent isEnded.
	self assert: aParent childOperations isEmpty.
	self assert: aWaited < 5000.
	self
		deny: (aParent problems
				anySatisfy: [ :each | each includesSubstring: 'before its children' ]).
	^ aParent
]

{ #category : 'examples - children' }
GtLOperationChildrenExamples >> aParentCancelledBeforeItsChildEndedEndsCancelled [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.4 a parent whose cancel came while it waited for its child ends cancelled, also when the child has ended before the wait looked again: the child''s cancelled end is not a failure of the parent'>
	| anEnvironment aWorkbench aParent |
	anEnvironment := self environment.
	anEnvironment register: GtLExamplePlanner new.
	aWorkbench := self workbenchTargetIn: anEnvironment.
	self installation: 'gt-1' in: anEnvironment.
	aParent := anEnvironment runner
			submit: (self
					planOn: aWorkbench
					with: {GtLBlockAction
								label: 'Run example on installation:gt-1'
								do: [ :aStep | 
									aStep operation cancel.
									(GtLExampleRunChildAction
										kind: 'example'
										target: 'installation:gt-1'
										request: (Dictionary new
												at: 'gate' put: 'never-opened-child-gate';
												yourself)) performIn: aStep ]}).
	self assert: aParent childOperations first state equals: #cancelled.
	self assert: aParent state equals: #cancelled.
	^ aParent
]

{ #category : 'examples - children' }
GtLOperationChildrenExamples >> aParentWaitsForItsChildAtMostTheTimeoutItsPlanNames [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-17 a parent waits for its child at most the timeout its plan names'>
	| anEnvironment aWorkbench anAction aParent aChild |
	anEnvironment := self environment
			scheduler: GtLForkingScheduler new;
			yourself.
	aWorkbench := self workbenchTargetIn: anEnvironment.
	self installation: 'gt-1' in: anEnvironment.
	anAction := GtLExampleRunChildAction
			kind: 'example'
			target: 'installation:gt-1'
			request: (Dictionary new
					at: 'gate' put: 'never-opened-child-gate';
					yourself).
	self assert: anAction timeout equals: 1 hour.
	anAction at: #timeoutSeconds put: 1.
	self assert: anAction timeout equals: 1 second.
	aParent := anEnvironment runner
			submit: (self planOn: aWorkbench with: {anAction}).
	self waitForTheEndOf: aParent.
	aChild := aParent childOperations first.
	self waitForTheEndOf: aChild.
	self assert: aParent state equals: #failed.
	self assert: aChild state equals: #cancelled.
	self
		assert: aParent stepRuns first message
		equals: 'example (' , aChild id , ') did not end within 1 s: it is cancelled'.
	^ aParent
]

{ #category : 'examples - children' }
GtLOperationChildrenExamples >> aTerminatedParentCancelsItsChild [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.4 a terminated parent cancels its child'>
	| aRun aParentOperation aChild |
	aRun := self parentWithAGatedChild.
	aParentOperation := aRun key.
	aChild := aParentOperation childOperations first.
	aParentOperation terminate.
	self waitUntil: [ aParentOperation isEnded and: [ aChild isEnded and: [ aRun value runner holders isEmpty ] ] ].
	self assert: aParentOperation state equals: #abandoned.
	self assert: aChild state equals: #cancelled.
	self assert: aRun value runner holders isEmpty.
	^ aChild

]

{ #category : 'examples - children' }
GtLOperationChildrenExamples >> anOperationShowsItsOwnedProcessesApartFromItsChildOperations [
	"A parent runs a child operation that owns a process. The parent's Children view lists its child operation and owns no process of the child; the child's Owned processes view lists its process and its Children view is empty."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-7 an operation lists the processes it owns apart from its child operations'>
	| anEnvironment aWorkbench aParent aChild aProcess |
	anEnvironment := self forkingEnvironment.
	aWorkbench := self workbenchTargetIn: anEnvironment.
	self installation: 'gt-1' in: anEnvironment.
	aParent := anEnvironment runner
			submit: (self
					planOn: aWorkbench
					with: {GtLExampleRunChildAction
								kind: 'example'
								target: 'installation:gt-1'
								request: (Dictionary new
										at: 'spawn' put: #('child build' nil);
										yourself)}).
	self
		waitUntil: [ aParent childOperations notEmpty
				and: [ aParent childOperations first ownedProcesses processes notEmpty ] ].
	aChild := aParent childOperations first.
	aProcess := aChild ownedProcesses processes first.
	[ self
		assert: (aParent gtChildrenFor: GtPhlowEmptyView new) itemsProviderComputation value
				asArray
		equals: {aChild}.
	self deny: (aParent ownedProcesses processes includes: aProcess).
	self
		assert: (aChild gtOwnedProcessesFor: GtPhlowEmptyView new) itemsProviderComputation
				value asArray
		equals: {aProcess}.
	self
		assert: (aChild gtChildrenFor: GtPhlowEmptyView new) itemsProviderComputation value
				isEmpty ]
		ensure: [ aParent cancel.
			self waitUntil: [ aParent isEnded and: [ aChild isEnded ] ] ].
	^ aParent
]

{ #category : 'examples - children' }
GtLOperationChildrenExamples >> cancellingAParentCancelsItsRunningChild [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.4 cancelling a parent cancels its running child'>
	| anEnvironment aWorkbench aParent aChild |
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
				and: [ aParent childOperations first state = #running ] ].
	aChild := aParent childOperations first.
	aParent cancel.
	self waitUntil: [ aParent isEnded and: [ aChild isEnded ] ].
	self assert: aChild state equals: #cancelled.
	self assert: aParent state equals: #cancelled.
	self assert: aParent outcome step equals: 'Run example on installation:gt-1'.
	self assert: anEnvironment runner holders isEmpty.
	^ aParent
]
