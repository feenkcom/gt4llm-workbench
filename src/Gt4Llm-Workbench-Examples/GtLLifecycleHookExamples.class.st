"
I test how lifecycle hooks take part in the plans of a work session: the actions a hook answers at a point become steps of the plan, and a hook never refuses an operation.

I cover:
- actions at the points: a hook's actions are shown, run and journaled ({{gtMethod:GtLLifecycleHookExamples>>#aLifecycleHookAnswersActionsThatThePlanRuns}}), and every point is a place in a plan
- a pre-copy hook's action comes before the copy, and an unknown point is an error of the planner that asks
- the hooks as a fact: a plan shown before a hook or a pre-copy hook changed is stale, and a plan submitted without being shown first journals its basis all the same
- values across operations: the setup of a {{gtClass:GtLSetupThenPromptHook}} reaches the launch of the same Create through an output reference, is on disk right after its step, and reaches a later plan as the fact setupResult ({{gtMethod:GtLLifecycleHookExamples>>#withinOnePlanTheLaunchReadsTheSetupResultThroughAnOutputReference}})
- a daemon's port reaches Resume after a self-update as the fact servicePorts
- a broken hook: one that cannot be read, or whose actions, image arguments or prompt signal, adds nothing and is a problem of the row ({{gtClass:GtLLifecycleHookProblem}}), never a refusal of Start or Stop
- a failing action: one that fails before the image stops is recorded and Stop goes on, while at another point it fails its operation ({{gtMethod:GtLLifecycleHookExamples>>#aHookActionThatFailsBeforeStopIsRecordedAndStopGoesOn}})
- types: a client's action has a vendor.name type, and a type two classes name is refused

The hooks are example hooks ({{gtClass:GtLExampleSnapshotHook}}, {{gtClass:GtLExampleEveryPointHook}}, {{gtClass:GtLExampleBrokenHook}}, {{gtClass:GtLExampleDaemonHook}} and others), and the work sessions live in a memory workbench on a fake operating system ({{gtMethod:GtLWorkbenchExamples>>#memoryWorkbench}}): no image or agent process runs.

{{gtExample:GtLLifecycleHookExamples>>#everyPointOfTheLifecycleHooksIsAPlaceInAPlan|codeExpanded=false|previewExpanded=true|previewShow=#gtStepsFor:|previewHeight=400}}
"
Class {
	#name : 'GtLLifecycleHookExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples' }
GtLLifecycleHookExamples >> aClientActionHasAVendorTypeAndATypeTwoClassesNameIsRefused [
	"A client's action is a typed record of the role action, with a vendor.name type, such as client.exportBeforeStop. A type that two classes of the role name is refused: its record reads as neither."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a client action has a vendor.name type; a record whose type two classes of the role name is refused, never read as the first class found'>
	| aRecord anExport aCopy theTypes aRefused |
	aRecord := Dictionary new
			at: 'type' put: 'client.exportBeforeStop';
			yourself.
	anExport := GtLWorkbenchJsonFormatExamples new
			anonymousStrategyUnder: GtLAction
			declaring: #('jsonType ^ ''client.exportBeforeStop''' 'isAbstract ^ false').
	aCopy := GtLWorkbenchJsonFormatExamples new
			anonymousStrategyUnder: GtLAction
			declaring: #('jsonType ^ ''client.exportBeforeStop''' 'isAbstract ^ false').
	theTypes := GtLRecordTypes on: {anExport}.
	self assert: (theTypes nameProblemsIn: #action) isEmpty.
	self
		assert: (theTypes recordFrom: aRecord role: #action) class
		equals: anExport.
	theTypes := GtLRecordTypes
			on: {anExport.
					aCopy}.
	self
		assert: ((theTypes nameProblemsIn: #action) first
				beginsWith: 'action: ''client.exportBeforeStop'' names both ').
	aRefused := theTypes recordFrom: aRecord role: #action.
	self assert: aRefused isResolved not.
	self assert: aRefused reason equals: #duplicateType.
	^ aRefused
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> aHookActionThatFailsAtAnotherPointFailsItsOperation [
	"Only #beforeStop is best effort: a hook's action that fails when it runs at another point, here before every start, fails its operation as any step does, at that step, and is not a problem of the row."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-21 a lifecycle hook that cannot be read or that fails to answer adds no actions and is a problem of the work session: it never refuses an operation, Stop and Start included'>
	| aWorkSession aStart aHookStep |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession spec
		lifecycleHooks: {GtLExampleBrokenHook new
					failingActionPoint: #beforeEveryStart;
					yourself}.
	aStart := aWorkSession startImage.
	self assert: aStart isFailed.
	aHookStep := aStart steps
			detect: [ :each | each planStep action jsonType = 'example.fail' ].
	self assert: aHookStep planStep isBestEffort not.
	self assert: aStart failedStep = aHookStep.
	self assert: aWorkSession problems failedHookActions isEmpty.
	^ aStart
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> aHookActionThatFailsBeforeStopIsRecordedAndStopGoesOn [
	"A hook's action at #beforeStop that fails when it runs does not stop Stop image (Stop must always work): its step is best effort, it is shown failed, the image saves and quits, Stop image is done, and the work session's row names the failed step. The next Stop that runs the hook's action without a failure clears it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-21 a lifecycle hook that cannot be read or that fails to answer adds no actions and is a problem of the work session: it never refuses an operation, Stop and Start included'>
	| aWorkSession aHook aStop aHookStep |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	aHook := GtLExampleBrokenHook new
			failingActionPoint: #beforeStop;
			yourself.
	aWorkSession spec lifecycleHooks: {aHook}.
	aStop := aWorkSession stopImage.
	self assert: aStop isDone description: [ aStop summary ].
	aHookStep := aStop steps first.
	self assert: aHookStep planStep action jsonType equals: 'example.fail'.
	self assert: aHookStep planStep isBestEffort.
	self assert: aHookStep state equals: #failed.
	self
		assert: (aStop steps
				detect: [ :each | each planStep action isKindOf: GtLSaveAndQuitImageAction ])
				state
		equals: #done.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	self assert: aWorkSession problems failedHookActions size equals: 1.
	self
		assert: (aWorkSession problems failedHookActions first
				includesSubstring: 'failed, and Stop image went on: the hook''s action failed at beforeStop').
	self
		assert: (aWorkSession problems notes
				includesAll: aWorkSession problems failedHookActions).
	aWorkSession spec
		lifecycleHooks: {GtLExampleBrokenHook new
					failingActionPoint: nil;
					yourself.
				GtLExampleSnapshotHook new}.
	self assert: aWorkSession startImage isDone.
	self assert: aWorkSession stopImage isDone.
	self assert: aWorkSession problems failedHookActions isEmpty.
	^ aStop
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> aHookProblemNotedAtAUseClearsWhenTheHookAnswersThereAgain [
	"A hook whose answer depends on more than its record: while it answers, it is no problem; when it fails at a real use (the image's command line), that use notes the problem; once it answers there again, the problem is gone and its words are back on the command line."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-21 a lifecycle hook that cannot be read or that fails to answer adds no actions and is a problem of the work session: it never refuses an operation, Stop and Start included'>
	| aWorkSession aHook |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aHook := GtLExampleTogglingHook new.
	aWorkSession spec lifecycleHooks: {aHook}.
	self assert: aWorkSession problems hookProblems isEmpty.
	aHook fails: true.
	self
		assert: (aWorkSession imageController imageCommand arguments
				includes: '--example-toggling-hook') not.
	self
		assert: (aWorkSession problems hookProblems collect: [ :each | each entry ]) asArray
		equals: #(#imageArguments).
	aHook fails: false.
	self
		assert: (aWorkSession imageController imageCommand arguments
				includes: '--example-toggling-hook').
	self assert: aWorkSession problems hookProblems isEmpty.
	^ aWorkSession
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> aHookRecordReadBackFromSessionJsonThatCannotBeReadNeverRefusesStartOrStop [
	"Another workbench image reads a session.json whose spec names a lifecycle hook of a type no class reads (a client package that is not loaded there). The record is no problem of the descriptor: the row is Stopped, not Descriptor problem, and says the hook's problem once. Start image and Stop image are done in that workbench image."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-21 a lifecycle hook that cannot be read or that fails to answer adds no actions and is a problem of the work session: it never refuses an operation, Stop and Start included'>
	| aWorkSession aFile aDictionary anOther aRow aStart aStop |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aFile := aWorkSession fileNamed: GtLWorkSessionDescriptor fileName.
	aDictionary := STONJSON fromString: aFile contents.
	(aDictionary at: 'spec')
		at: 'lifecycleHooks'
		put: {Dictionary new
					at: 'type' put: 'acme.gone';
					yourself}.
	aFile
		ensureDelete;
		writeStreamDo: [ :aStream | aStream nextPutAll: (GtLCanonicalJson lineOf: aDictionary) ].
	anOther := GtLWorkbenchBridgeExamples new
			anotherWorkbenchImageOn: aWorkSession workbench
			vmSession: 'vm-other-hooks'.
	anOther monitor probeAll.
	aRow := anOther workSessionNamed: aWorkSession name.
	self assert: aRow status state equals: GtLWorkSessionState stopped.
	self assert: aRow problems blocking isEmpty.
	self
		assert: (aRow problems hookProblems collect: [ :each | each entry ]) asArray
		equals: #(#unreadable).
	self
		assert: (aRow problems notes select: [ :each | each includesSubstring: 'acme.gone' ])
				size
		equals: 1.
	aStart := aRow startImage.
	self assert: aStart isDone description: [ aStart summary ].
	aStop := aRow stopImage.
	self assert: aStop isDone description: [ aStop summary ].
	self assert: aRow status state equals: GtLWorkSessionState stopped.
	^ aRow
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> aHookThatAnswersNothingAddsNothingAndNeverRefusesStop [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-21 a lifecycle hook that answers no action at a point adds nothing to the plan: Stop image with a setup hook has the steps it has without hooks, and is done'>
	| aWorkSession theLabels aPlan aStop |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	theLabels := self labelsOf: (self planOf: #stopImage in: aWorkSession).
	aWorkSession spec
		lifecycleHooks: {GtLSetupThenPromptHook setupSource: '1' prompt: '{setup} {prompt}'}.
	aPlan := self planOf: #stopImage in: aWorkSession.
	self assert: (self labelsOf: aPlan) equals: theLabels.
	self assert: (aPlan plan basis at: 'lifecycleHooks') size equals: 1.
	aStop := aWorkSession submit: aPlan.
	self assert: aStop isDone description: [ aStop summary ].
	^ aStop
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> aHookThatCannotBeReadOrFailsAddsNothingAndNeverRefusesStopOrStart [
	"A hook record whose class is not loaded, and a hook whose actionsAt:for: fails: the plans of Stop image, Stop without saving and Start image leave both out, and so have the steps they have without hooks; both are problems of the work session's row, and each plan's basis names each by its type and point, the work session stays as it is, and the operations are done."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-21 a lifecycle hook that cannot be read or that fails to answer adds no actions and is a problem of the work session: it never refuses an operation, Stop and Start included'>
	| aWorkSession theLabels theHooks aBroken theProblems theTexts theOperations |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	theLabels := #(#stopImage #stopWithoutSaving)
			collect: [ :aKey | self labelsOf: (self planOf: aKey in: aWorkSession) ].
	aBroken := GtLRecordTypes new
			recordFrom: (Dictionary new
					at: 'type' put: 'acme.gone';
					yourself)
			role: #lifecycleHook.
	aWorkSession spec
		lifecycleHooks: {aBroken.
				GtLExampleFailingHook new}.
	theProblems := aWorkSession problems hookProblems.
	self assert: theProblems size equals: 1 + GtLLifecycleHook points size.
	theTexts := theProblems collect: [ :each | each text ].
	self
		assert: (theTexts first
				includesSubstring: 'acme.gone cannot be read, so it adds no actions').
	self assert: (theTexts last includesSubstring: 'example.failingHook fails at').
	self assert: (aWorkSession problems notes includesAll: theTexts).
	#(#stopImage #stopWithoutSaving)
		with: theLabels
		do: [ :aKey :aLabels | 
			| aPlan |
			aPlan := self planOf: aKey in: aWorkSession.
			self assert: (self labelsOf: aPlan) equals: aLabels.
			self
				assert: (aPlan plan basis at: 'lifecycleHookProblems')
				equals: (GtLCanonicalJson
						canonical: (theProblems collect: [ :each | each asFact ]) asArray) ].
	theOperations := OrderedCollection new.
	theOperations add: aWorkSession stopImage.
	theOperations add: aWorkSession startImage.
	theOperations add: aWorkSession stopImageWithoutSaving.
	self
		assert: (theOperations collect: [ :each | each isDone ]) asArray
		equals: #(true true true).
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	^ theOperations
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> aHookThatFailsToGiveItsArgumentsOrThePromptAddsNothing [
	"A hook's other entry points are handled as its actions are: a hook whose imageArgumentsFor: signals adds no words to the image's command line, and one whose promptFor:given: signals leaves the prompt as it was. Each is a problem of the work session's row, by its entry, and Start image is done. The same hook without the failures adds its word and changes the prompt."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-21 a lifecycle hook that cannot be read or that fails to answer adds no actions and is a problem of the work session: it never refuses an operation, Stop and Start included'>
	| aWorkSession aHook theArguments aStart |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession spec lifecycleHooks: {GtLExampleBrokenHook new}.
	self assert: aWorkSession problems hookProblems isEmpty.
	self
		assert: (aWorkSession imageController imageCommand arguments
				includes: '--example-broken-hook').
	self
		assert: (aWorkSession agent promptFor: 'Fix it.')
		equals: 'Fix it. (broken hook)'.
	aHook := GtLExampleBrokenHook new
			failingEntries: #(#imageArguments #prompt);
			yourself.
	aWorkSession spec lifecycleHooks: {aHook}.
	self
		assert: (aWorkSession problems hookProblems collect: [ :each | each entry ]) asArray
		equals: #(#imageArguments #prompt).
	theArguments := aWorkSession imageController imageCommand arguments.
	self assert: (theArguments includes: '--example-broken-hook') not.
	self assert: (theArguments includes: 'st').
	self assert: (aWorkSession agent promptFor: 'Fix it.') equals: 'Fix it.'.
	self
		assert: (aWorkSession problems notes
				anySatisfy: [ :each | each includesSubstring: 'fails to change the prompt' ]).
	aStart := aWorkSession startImage.
	self assert: aStart isDone description: [ aStart summary ].
	^ aStart
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> aHookWhoseMessageVariesKeepsAShownPlanFresh [
	"The fact lifecycleHookProblems names each problem by the hook's type and the point, not by its error's text: a hook that fails with another text at each ask leaves the basis of a plan shown before as it was, so that plan is not stale and is done."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-21 a lifecycle hook that cannot be read or that fails to answer adds no actions and is a problem of the work session: it never refuses an operation, Stop and Start included'>
	| aWorkSession aPlan aStop |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	aWorkSession spec
		lifecycleHooks: {GtLExampleBrokenHook new
					failingEntries: #(#beforeStop);
					beVarying;
					yourself}.
	aPlan := (aWorkSession newOperation: #stopWithoutSaving with: nil)
			buildSteps;
			yourself.
	self
		assert: (aPlan plan basis at: 'lifecycleHookProblems')
		equals: (GtLCanonicalJson
				canonical: {Dictionary new
							at: 'hook' put: 'example.brokenHook';
							at: 'entry' put: 'beforeStop';
							yourself}).
	aStop := aWorkSession submit: aPlan.
	self assert: aStop isDone description: [ aStop summary ].
	^ aStop
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> aLaterPlanReadsTheSetupResultAsAFact [
	"A value a hook's action made reaches another operation as a fact. The plan of the first conversation of a work session with an agent and no run yet (its runs forgotten, as for an agent never launched) reads the persisted setup result into its basis and holds the prompt rendered from it as a literal: the literal is in the plan's record and its digest, so the person confirms it, and the launch sends the literal the plan holds, not a prompt rendered again. A setup result that changed after a plan was shown makes it stale, by name."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-12.3 agent-workbench/rule-21 a later launch plan reads the setup result as a fact and holds the first prompt rendered from it as a literal, in its record and digest; the launch sends that literal; a setup result that changed after the plan was shown makes it stale, by name'>
	| aWorkSession aPlanOf aPlan aPrepare aDigest aLaunch aStale |
	aWorkSession := self
			withinOnePlanTheLaunchReadsTheSetupResultThroughAnOutputReference.
	self assert: aWorkSession stopAgent isDone.
	aWorkSession agent conversations removeAll.
	self assert: aWorkSession agent latestRun isNil.
	aPlanOf := [ (aWorkSession
			newOperation: #newConversation
			with: (GtLAgentLaunch newConversationWith: 'Answer with the fix.'))
			buildSteps;
			yourself ].
	aPlan := aPlanOf value.
	self assert: (aPlan plan basis at: 'setupResult') equals: 'storage-17'.
	aPrepare := (aPlan steps detect: [ :each | each label = 'Prepare launch' ])
			planStep action.
	self
		assert: (aPrepare at: 'prompt')
		equals: 'Fix the ticket stored as storage-17. Answer with the fix.'.
	self
		assert: ((STONJSON fromString: (GtLCanonicalJson lineOf: aPrepare asRecord))
				at: 'prompt')
		equals: 'Fix the ticket stored as storage-17. Answer with the fix.'.
	aDigest := aPlan plan digest.
	aPrepare at: 'prompt' put: 'The literal the plan holds.'.
	self assert: aPlan plan digest ~= aDigest.
	aLaunch := aWorkSession submit: aPlan.
	self assert: aLaunch isDone description: [ aLaunch summary ].
	self
		assert: aWorkSession agent currentRun prompt
		equals: 'The literal the plan holds.'.
	self assert: aWorkSession stopAgent isDone.
	aWorkSession agent conversations removeAll.
	aPlan := aPlanOf value.
	aWorkSession persistSetupResult: 'storage-18'.
	aStale := aWorkSession submit: aPlan.
	self assert: aStale isRefused.
	self
		assert: (aStale refusalReason
				includesSubstring: 'setupResult: was "storage-17", is "storage-18"')
		description: [ aStale refusalReason ].
	^ aStale
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> aLifecycleHookAnswersActionsThatThePlanRuns [
	"The planner reads the lifecycle hooks as a fact and adds the typed actions a hook answers at the point: before the image stops, the snapshot hook's action. The plan shows it, the operation runs it, and the journal keeps its record, read back as the same action."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.8 agent-workbench/rule-21 a lifecycle hook answers typed actions at a point of the plan: the plan shows them with the hooks it read, the operation runs them and the journal keeps their records'>
	| aWorkSession aPlan aHookStep aStop aRead |
	aWorkSession := self stoppedAgentWithSnapshotHook.
	aPlan := self planOf: #stopImage in: aWorkSession.
	aHookStep := aPlan steps first.
	self assert: aHookStep label equals: 'Take the snapshot nightly'.
	self
		assert: aHookStep planStep action class
		equals: GtLExampleTakeSnapshotAction.
	self
		assert: (GtLCanonicalJson lineOf: aHookStep planStep action asRecord)
		equals: '{"snapshotName":"nightly","type":"example.takeSnapshot"}'.
	self
		assert: ((aPlan plan basis at: 'lifecycleHooks') collect: [ :each | each at: 'type' ])
				asArray
		equals: #('example.snapshot').
	aStop := aWorkSession submit: aPlan.
	self assert: aStop isDone description: [ aStop summary ].
	self
		assert: aHookStep message
		equals: 'snapshot nightly named; an example hook takes none'.
	aRead := aWorkSession journal read operations
			detect: [ :each | each id = aStop id ].
	self assert: aRead plan steps first action equals: aHookStep planStep action.
	^ aStop
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> aPlanShownBeforeALifecycleHookChangedIsStale [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 the lifecycle hooks are a fact of the plan: a plan shown before a hook changed is refused as stale, naming lifecycleHooks'>
	| aWorkSession aPlan aStale |
	aWorkSession := self stoppedAgentWithSnapshotHook.
	aPlan := self planOf: #stopImage in: aWorkSession.
	aWorkSession spec lifecycleHooks first snapshotName: 'weekly'.
	aStale := aWorkSession submit: aPlan.
	self assert: aStale isRefused.
	self
		assert: (aStale refusalReason beginsWith: 'the plan is stale: lifecycleHooks: was ')
		description: [ aStale refusalReason ].
	self
		assert: (self planOf: #stopImage in: aWorkSession) steps first label
		equals: 'Take the snapshot weekly'.
	^ aStale
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> aPlanShownBeforeAPreCopyHookChangedIsStale [
	"A copy source's pre-copy hooks are read as a fact, preCopyHooks, so a Refresh shown before one was added is stale, by name, and the plan made after it holds its action before the copy."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.6 agent-workbench/rule-6 the pre-copy hooks of a copy source are in the plan''s basis: a plan shown before one changed is stale'>
	| aWorkSession aPlan aStale aLabels |
	aWorkSession := GtLWorkbenchAgentImageSourceExamples new
			stoppedCopyIn: GtLWorkbenchExamples new memoryWorkbench.
	aPlan := self planOf: #refreshImage in: aWorkSession.
	self assert: (aPlan plan basis at: 'preCopyHooks') equals: #().
	aWorkSession spec imageSource
		addPreCopyHook: (GtLBlockPreCopyHook
				label: 'Name the source'
				source: '[ :aSourceDirectory :aStep | aStep message: aSourceDirectory basename ]').
	aStale := aWorkSession submit: aPlan.
	self assert: aStale isRefused.
	self
		assert: (aStale refusalReason includesSubstring: 'preCopyHooks: was []')
		description: [ aStale refusalReason ].
	aLabels := self labelsOf: (self planOf: #refreshImage in: aWorkSession).
	self
		assert: (aLabels indexOf: 'Name the source') + 1
		equals: (aLabels indexOf: 'Plan the copy').
	^ aStale
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> aPlanSubmittedWithoutAPreviewJournalsItsBasis [
	"An operation submitted without its plan shown first is planned when it is submitted: the facts its plan read are its basis all the same, in the plan and in the journal's started line."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 a plan has the facts it was planned from as its basis, also when it was not shown first'>
	| aWorkSession aStop aStarted |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	aStop := aWorkSession stopImage.
	self assert: aStop isDone description: [ aStop summary ].
	self assert: (aStop plan basis at: 'lifecycleHooks') equals: #().
	aStarted := aWorkSession journal lines
			detect: [ :each | 
				(each at: 'operation' ifAbsent: [ nil ]) = aStop id
					and: [ (each at: 'event') = 'started' ] ].
	self
		assert: ((GtLCanonicalJson lineOf: aStarted) includesSubstring: '"lifecycleHooks":[]')
		description: [ GtLCanonicalJson lineOf: aStarted ].
	^ aStop
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> aPreCopyHookAnswersItsBlockAsAnActionBeforeTheCopy [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.6 a pre-copy hook answers its action before the copy: a block pre-copy hook''s action keeps its source and the installation it copies, so the plan of the Create holds it as data and its journal reads it back'>
	| aWorkbench aRequest aCreate aHookStep anAction aRead |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchAgentImageSourceExamples new
			memoryCopyRequestIn: aWorkbench.
	aRequest draftSpec imageSource
		addPreCopyHook: (GtLBlockPreCopyHook
				label: 'Name the source'
				source: '[ :aSourceDirectory :aStep | aStep message: aSourceDirectory basename ]').
	aCreate := aWorkbench create: aRequest.
	self assert: aCreate isDone description: [ aCreate summary ].
	aHookStep := aCreate steps detect: [ :each | each label = 'Name the source' ].
	self assert: aHookStep message equals: 'gt-dev'.
	anAction := aHookStep planStep action.
	self assert: anAction class equals: GtLBlockPreCopyAction.
	self assert: (anAction asRecord at: 'type') equals: 'preCopyHook.block'.
	self
		assert: (anAction at: #installation)
		equals: aRequest draftSpec imageSource path.
	aRead := aCreate target operations detect: [ :each | each id = aCreate id ].
	self
		assert: (aRead plan steps detect: [ :each | each label = 'Name the source' ]) action
		equals: anAction.
	^ aCreate
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> aResumeSaysWhenTheDaemonNeverBoundOrIsNotThere [
	"Resume after a self-update gives the restarted image the port its daemon bound. A work session with no daemon service, and a daemon service that never bound, have none to give: the Resume's hook step fails and says which, instead of giving the restarted image the port reserved for the daemon."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.3 Resume after a self-update gives the restarted image the port its daemon bound, and says so when there is none'>
	| aWorkSession aProcessService aResume aPlan theSummaries |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	aWorkSession spec
		lifecycleHooks: {GtLExampleDaemonHook starter: [ :aReserved | aReserved + 1 ]}.
	aProcessService := aWorkSession system host processes.
	aProcessService crash: aWorkSession imageController identity.
	aProcessService spawnDetached: aWorkSession imageController imageCommand.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState adopted.
	theSummaries := OrderedCollection new.
	aResume := [ aPlan := self planOf: #resumeAfterSelfUpdate in: aWorkSession.
		self assert: (aPlan steps last planStep action at: #port) isNil.
		aWorkSession submit: aPlan ].
	theSummaries add: aResume value summary.
	aWorkSession
		ensureService: (GtLServiceSpec new
				name: 'daemon';
				kind: #other;
				yourself).
	theSummaries add: aResume value summary.
	self
		assert: (theSummaries first
				includesSubstring: 'failed at Give the restarted image the daemon port: the work session has no daemon service')
		description: [ theSummaries first ].
	self
		assert: (theSummaries last
				includesSubstring: 'failed at Give the restarted image the daemon port: the daemon has no bound port')
		description: [ theSummaries last ].
	^ aPlan
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> aSetupResultAnotherImageWroteIsMergedAndKept [
	"The setup result is a key of session.json like the others: one another image wrote since this object read the file is merged in, and kept on disk when this object writes the file again."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-12.3 the setup result persisted in session.json is merged per key, so a value another image wrote is kept'>
	| aWorkSession aFile aDictionary |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession persistSetupResult: 'storage-17'.
	aFile := aWorkSession fileNamed: 'session.json'.
	aDictionary := STONJSON fromString: aFile contents.
	aDictionary at: 'setupResult' put: 'storage-4242'.
	aFile ensureDelete.
	aFile
		writeStreamDo: [ :s | s nextPutAll: (GtLCanonicalJson lineOf: aDictionary) ].
	aWorkSession writeDescriptor.
	self assert: aWorkSession setupResult equals: 'storage-4242'.
	self
		assert: ((STONJSON fromString: aFile contents) at: 'setupResult')
		equals: 'storage-4242'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> anUnknownPointIsAnErrorOfThePlannerThatAsks [
	"The points are those of GtLLifecycleHook class>>#points: a planner that asks the hooks at another point has an error, which is not a hook's failure and so is not left out."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-21 the lifecycle hooks answer actions at fixed points'>
	| aWorkSession aFacts anError |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession spec lifecycleHooks: {GtLExampleEveryPointHook new}.
	aFacts := (aWorkSession newOperation: #stopImage with: nil) facts.
	self
		assert: (GtLWorkSessionPlanner new lifecycleHookActionsAt: #beforeStop from: aFacts)
				size
		equals: 1.
	anError := [ GtLWorkSessionPlanner new
			lifecycleHookActionsAt: #beforeLunch
			from: aFacts.
		nil ] on: Error do: [ :e | e return: e messageText ].
	self
		assert: anError
		equals: '#beforeLunch is not a point of the lifecycle hooks'.
	^ aFacts
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> everyPointOfTheLifecycleHooksIsAPlaceInAPlan [
	"Before the copy, before the start (after the ports are reserved), once the image is ready (after the control channel), after the agent launch, before the image stops; the last point, resumeAfterSelfUpdate, is in theResumeReadsTheDaemonPortAsAFact."

	<gtExample>
	<return: #GtLWorkSessionOperation>
	<gtLRequirement: 'agent-workbench/client-4.1 agent-workbench/rule-21 the lifecycle hooks answer actions at fixed points: Create has those before the copy, before the start, once the image is ready and after the launch, Stop image and Stop without saving have the one before the stop'>
	| aWorkbench aRequest aCreate theLabels aStop |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchAgentImageSourceExamples new
			memoryCopyRequestIn: aWorkbench.
	aRequest draftSpec lifecycleHooks add: GtLExampleEveryPointHook new.
	aCreate := aWorkbench create: aRequest.
	self assert: aCreate isDone description: [ aCreate summary ].
	theLabels := self labelsOf: aCreate.
	self
		assert: (theLabels indexOf: 'Hook beforeCopy') + 1
		equals: (theLabels indexOf: 'Plan the copy').
	self
		assert: (theLabels indexOf: 'Hook beforeEveryStart')
		equals: (theLabels indexOf: 'Reserve ports') + 1.
	self
		assert: (theLabels indexOf: 'Hook afterImageReady')
		equals: (theLabels indexOf: 'Connect control channel') + 1.
	self assert: theLabels last equals: 'Hook afterAgentLaunch'.
	self
		assert: (theLabels select: [ :each | each beginsWith: 'Hook ' ])
		equals: #('Hook beforeCopy' 'Hook beforeEveryStart' 'Hook afterImageReady' 'Hook afterAgentLaunch').
	self assert: aCreate workSession stopAgent isDone.
	self
		assert: (self labelsOf: (self planOf: #stopWithoutSaving in: aCreate workSession)) first
		equals: 'Hook beforeStop'.
	aStop := aCreate workSession stopImage.
	self assert: aStop isDone description: [ aStop summary ].
	self assert: aStop steps first label equals: 'Hook beforeStop'.
	^ aCreate
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> everyPromptGoesThroughEachHookAndTheSetupHookChangesOnlyTheFirst [
	"Each lifecycle hook is asked for every prompt the workbench sends (GtLWorkSessionAgent>>#promptFor:), a Continue's too, in the order of the spec. The setup hook (GtLSetupThenPromptHook) builds only the first prompt of the work session from its template: once the agent has a run it leaves the prompt as it is, and another hook still changes it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-12.3 every prompt the workbench sends goes through each lifecycle hook in order; the setup hook builds only the first prompt of the work session from its template'>
	| aWorkSession aPromptOf aContinue |
	aWorkSession := self
			withinOnePlanTheLaunchReadsTheSetupResultThroughAnOutputReference.
	aWorkSession spec
		lifecycleHooks: aWorkSession spec lifecycleHooks , {GtLExampleBrokenHook new}.
	self assert: aWorkSession stopAgent isDone.
	aPromptOf := [ :anId :aLaunch | 
		((aWorkSession newOperation: anId with: aLaunch)
			buildSteps;
			steps) detect: [ :each | each label = 'Prepare launch' ] ].
	self assert: aWorkSession agent latestRun notNil.
	self
		assert: ((aPromptOf
				value: #continueConversation
				value: (GtLAgentLaunch continueConversationWith: 'Go on.')) planStep action
				at: 'prompt')
		equals: 'Go on. (broken hook)'.
	aContinue := aWorkSession
			submit: (aWorkSession
					newOperation: #continueConversation
					with: (GtLAgentLaunch continueConversationWith: 'Go on.')).
	self assert: aContinue isDone description: [ aContinue summary ].
	self
		assert: aWorkSession agent currentRun prompt
		equals: 'Go on. (broken hook)'.
	self assert: aWorkSession stopAgent isDone.
	aWorkSession agent conversations removeAll.
	self
		assert: ((aPromptOf
				value: #newConversation
				value: (GtLAgentLaunch newConversationWith: 'Go on.')) planStep action
				at: 'prompt')
		equals: 'Fix the ticket stored as storage-17. Go on. (broken hook)'.
	^ aWorkSession
]

{ #category : 'support' }
GtLLifecycleHookExamples >> labelsOf: anOperation [
	^ (anOperation steps collect: [ :each | each label ]) asArray
]

{ #category : 'support' }
GtLLifecycleHookExamples >> planOf: aKey in: aWorkSession [
	^ GtLWorkbenchPlanExamples new planOf: aKey in: aWorkSession
]

{ #category : 'support' }
GtLLifecycleHookExamples >> stoppedAgentWithSnapshotHook [
	| aWorkSession |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	aWorkSession spec
		lifecycleHooks: {GtLExampleSnapshotHook new
					snapshotName: 'nightly';
					yourself}.
	^ aWorkSession
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> theHooksAreAskedOncePerSetOfHookRecords [
	"The work session asks its hooks for their problems once per set of hook records: a render of its row or a plan's read of the fact asks no hook again, while a changed set is asked again. A copy source's pre-copy hooks are asked only at #beforeCopy."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-21 a lifecycle hook that cannot be read or that fails to answer adds no actions and is a problem of the work session: it never refuses an operation, Stop and Start included'>
	| aWorkSession aHook aPreCopyHook aCount aSource |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aHook := GtLExampleBrokenHook new.
	aPreCopyHook := GtLExampleBrokenPreCopyHook new.
	aSource := GtLCopyInstallationImageSource new.
	aSource addPreCopyHook: aPreCopyHook.
	aWorkSession spec image source: aSource.
	aWorkSession spec lifecycleHooks: {aHook}.
	aWorkSession problems notes.
	aCount := aHook asked size.
	self assert: aCount equals: GtLLifecycleHook points size + 2.
	self assert: aPreCopyHook asked asArray equals: #(#beforeCopy).
	aWorkSession problems notes.
	(GtLWorkSessionFactSource workSession: aWorkSession) lifecycleHookProblems.
	self assert: aHook asked size equals: aCount.
	self assert: aPreCopyHook asked size equals: 1.
	aHook failingEntries: #(#afterImageReady).
	self assert: aWorkSession problems hookProblems size equals: 1.
	self assert: aHook asked size equals: 2 * aCount.
	^ aWorkSession
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> theResumeReadsTheDaemonPortAsAFact [
	"The daemon hook's action before the start persists the port the daemon bound; Resume after a self-update reads it as a fact (servicePorts) and its hook action holds it as a literal, so a port that changed after the plan was shown makes it stale."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.3 agent-workbench/rule-6 Resume after a self-update reads the port a hook persisted at the start as a fact; its hook action holds it, and a port that changed after the plan was shown makes the plan stale'>
	| aWorkSession aPort aProcessService aPlan anAction aStale |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aWorkSession spec
		lifecycleHooks: {GtLExampleDaemonHook starter: [ :aReserved | aReserved + 1 ]}.
	self assert: aWorkSession startImage isDone.
	aPort := (aWorkSession services detect: [ :each | each name = 'daemon' ]) port.
	aProcessService := aWorkSession system host processes.
	aProcessService crash: aWorkSession imageController identity.
	aProcessService spawnDetached: aWorkSession imageController imageCommand.
	aWorkSession workbench monitor probeAll.
	self assert: aWorkSession status state equals: GtLWorkSessionState adopted.
	aPlan := self planOf: #resumeAfterSelfUpdate in: aWorkSession.
	anAction := aPlan steps last planStep action.
	self assert: anAction class equals: GtLExampleGiveDaemonPortAction.
	self assert: (anAction at: #port) equals: aPort.
	self assert: ((aPlan plan basis at: 'servicePorts') at: 'daemon') equals: aPort.
	aWorkSession adoptBoundPorts: (Dictionary with: 'daemon' -> (aPort + 1)).
	aWorkSession writeDescriptor.
	aStale := aWorkSession submit: aPlan.
	self assert: aStale isRefused.
	self
		assert: (aStale refusalReason includesSubstring: 'servicePorts: was ')
		description: [ aStale refusalReason ].
	^ aStale
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> theSetupResultIsOnDiskRightAfterTheSetupStep [
	"The setup action persists what the setup answered in session.json when it runs, not only when its operation ends: a step after it, of the same operation, reads it on disk. So a workbench image that quits, or an operation that loses its lease, after the setup step still leaves the result for a later plan."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-12.3 the setup result is persisted in session.json by the setup step itself, before its operation ends'>
	| aWorkSession seen aStart theLabels |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	aWorkSession system host processes
		answer: 'storage-17'
		toEvaluationsIncluding: 'objectStorage addNewObject: #ticket'.
	aWorkSession spec
		lifecycleHooks: {GtLSetupThenPromptHook
					setupSource: 'GtLMcpServer current objectStorage addNewObject: #ticket'
					prompt: 'Fix the ticket stored as {setup}. {prompt}'.
				GtLExampleEveryPointHook new}.
	GtLExampleHookAction
		hook: 'afterImageReady'
		do: [ :aStep | 
			seen := (STONJSON fromString: (aWorkSession fileNamed: 'session.json') contents)
					at: 'setupResult'
					ifAbsent: [ #absent ] ].
	[ aStart := aWorkSession startImage ]
		ensure: [ GtLExampleHookAction hooks removeKey: 'afterImageReady' ifAbsent: [  ] ].
	self assert: aStart isDone description: [ aStart summary ].
	theLabels := self labelsOf: aStart.
	self
		assert: (theLabels indexOf: 'Run setup in the image') + 1
		equals: (theLabels indexOf: 'Hook afterImageReady').
	self assert: seen equals: 'storage-17'.
	^ aStart
]

{ #category : 'examples' }
GtLLifecycleHookExamples >> withinOnePlanTheLaunchReadsTheSetupResultThroughAnOutputReference [
	"In a Create the setup runs in the plan that sends the first prompt: its launch step holds a reference to the setup step's output, and renders the prompt when it runs. The setup result is persisted in session.json."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-12.3 within the Create that runs the setup, the launch reads the setup result through an output reference to the setup step; the result is persisted in session.json and read back with the work session'>
	| aWorkbench aProfile aRequest aCreate aWorkSession aSetupStep aPrepare aReader |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aProfile := GtLWorkbenchExamples new fakeProfile.
	aProfile template
		lifecycleHooks: {GtLSetupThenPromptHook
					setupSource: 'GtLMcpServer current objectStorage addNewObject: #ticket'
					prompt: 'Fix the ticket stored as {setup}. {prompt}'}.
	aWorkbench system host processes
		answer: 'storage-17'
		toEvaluationsIncluding: 'objectStorage addNewObject: #ticket'.
	aRequest := (GtLWorkSessionRequest workbench: aWorkbench profile: aProfile)
			title: 'Ticket worker';
			prompt: 'Answer with the fix.';
			yourself.
	aCreate := aWorkbench create: aRequest.
	self assert: aCreate isDone description: [ aCreate summary ].
	aWorkSession := aCreate workSession.
	aSetupStep := aCreate steps
			detect: [ :each | each label = 'Run setup in the image' ].
	self assert: aSetupStep planStep action class equals: GtLRunSetupAction.
	self assert: (aSetupStep outputs at: 'setupResult') equals: 'storage-17'.
	aPrepare := (aCreate steps detect: [ :each | each label = 'Prepare launch' ])
			planStep action.
	self
		assert: (aPrepare at: 'setupResult')
		equals: (GtLOutputReference step: aSetupStep index key: 'setupResult').
	self assert: (aPrepare at: 'prompt') isNil.
	self
		assert: aWorkSession agent currentRun prompt
		equals: 'Fix the ticket stored as storage-17. Answer with the fix.'.
	self
		assert: ((STONJSON fromString: (aWorkSession fileNamed: 'session.json') contents)
				at: 'setupResult')
		equals: 'storage-17'.
	aReader := GtLWorkbench root: aWorkbench layout root system: aWorkbench system.
	aReader refresh.
	self
		assert: (aReader workSessionNamed: aWorkSession name) setupResult
		equals: 'storage-17'.
	^ aWorkSession
]
