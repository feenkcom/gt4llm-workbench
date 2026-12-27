"
I test the typed actions that reach a work session's image, and the plan fragments of the image sources.

The image actions of Gt4Llm-Operations-Images ({{gtClass:GtLImageAction}}) act on the work session's image controller ({{gtClass:GtLImageController}}), its image endpoint. The examples run on a memory workbench with fake processes and cover:
- the plans of Start, Stop, Kill and Shut down are made of image actions, and the plan shows what each step holds ({{gtMethod:GtLImageActionExamples>>#theImagePlansAreMadeOfImageActions}})
- a start claims its installation's key while it spawns, joins only the status its startup wrote for it, and its wait answers the ports the image bound ({{gtMethod:GtLImageActionExamples>>#aStartJoinsOnlyTheStatusItCaused}})
- a stop is checked by identity against the image process its plan names: it is impossible after a restart and satisfied once the image is gone ({{gtMethod:GtLImageActionExamples>>#aStopActionIsImpossibleAfterARestartAndSatisfiedWhenTheImageIsGone}})
- Shut down names no image in its plan and stops the one it finds when it runs ({{gtMethod:GtLImageActionExamples>>#aShutdownNamesNoImageAndStopsTheOneItFinds}})
- `image.evaluate` answers plain values, and the startup's failure handler names the Start that caused it ({{gtMethod:GtLImageActionExamples>>#theStartupFailureHandlerNamesTheStartAsItsCause}})
- a host that has not built an action's intent (Windows) refuses the plan shown, and a refused Create adds no row ({{gtMethod:GtLImageActionExamples>>#windowsRefusesTheImageActionsInThePreview}})
- the copy, the release, the local build and a block source are fragments of typed actions, with the copy's hooks first ({{gtMethod:GtLImageActionExamples>>#theCopyIsAPlanFragmentWithItsHooksFirst}})
- one planner helper reads the lifecycle hooks, and a typed planner plugs into its kind ({{gtMethod:GtLImageActionExamples>>#aTypedPlannerPlugsIntoItsKind}})

{{gtExample:GtLImageActionExamples>>#thePlanShowsWhatEachStepHolds|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLImageActionExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Image',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Image'
}

{ #category : 'examples - sources' }
GtLImageActionExamples >> aBlockSourceIsARecordThatKeepsItsSource [
	"A client's block image source is persisted as a block record: its action keeps the block's source, so the plan holds it as data and the journal reads it back."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.6 agent-workbench/rule-21 a client block image source is a block record in the plan that keeps its source'>
	| aWorkSession aCreate anAction aRead |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aCreate := aWorkSession operations detect: [ :each | each kindKey = #create ].
	anAction := (aCreate plan steps
			detect: [ :each | each action jsonType = 'imageSource.block' ]) action.
	self
		assert: anAction label
		equals: GtLWorkbenchExamples new fakeInstallationSource label.
	self
		assert: (anAction at: #source)
		equals: (GtLWorkbenchExamples new fakeInstallationSource asSpecDictionary at: 'source').
	self assert: anAction isSerialisable.
	aRead := GtLTypedRecord
			fromSpecDictionary: anAction asSpecDictionary
			role: #action.
	self assert: aRead equals: anAction.
	^ anAction
]

{ #category : 'examples - host' }
GtLImageActionExamples >> aCreateTheHostRefusesAddsNoRow [
	"A Create on Windows: its plan shows the host's refusal among its problems, and Run refuses it before the catalogue holds its work session, so no row appears, no folder is made and no process runs."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 a Create the host refuses adds nothing to the catalogue: no row, no folder, no process'>
	| aMatrix aWorkbench aPlan aCreate aText |
	aMatrix := GtLWorkbenchHostMatrixExamples new.
	aWorkbench := aMatrix workbenchOn: GtLHost windows.
	aPlan := GtLWorkSessionCreatePlan request: (aMatrix requestIn: aWorkbench).
	aText := 'Starting an image is not built for Windows yet: it needs process identity, detaching and tree termination'.
	self
		assert: (aPlan problems collect: [ :each | each source -> each text ]) asArray
		equals: {'Host' -> aText}.
	aCreate := aPlan run.
	self assert: aCreate isRefused.
	self assert: aCreate refusalReason equals: aText.
	self assert: aWorkbench workSessions isEmpty.
	self assert: aWorkbench catalog workSessions isEmpty.
	self assert: (aWorkbench layout root / 'sessions') exists not.
	self assert: aWorkbench environment host processes commands isEmpty.
	^ aPlan
]

{ #category : 'examples - stop' }
GtLImageActionExamples >> aShutdownNamesNoImageAndStopsTheOneItFinds [
	"Shut down finds the image when it runs, so its stop actions name no process (identity nil), unlike Stop image's, which name the one the plan is for. After an outside restart, the process it finds is not the one the work session held: it gets a channel verified for it, saves and quits, and no image process is left."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 a stop names the process the plan was made for; Shut down finds it when it runs'>
	| aWorkSession aProcessService anOld aShutdown theStops |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	self
		assert: (((GtLWorkbenchPlanExamples new planOf: #stopImage in: aWorkSession) steps
				collect: [ :each | each planStep action ])
				select: [ :each | each isKindOf: GtLImageStopAction ]) first plannedIdentity
				pid
		equals: aWorkSession imageIdentity pid.
	aProcessService := aWorkSession environment host processes.
	anOld := aWorkSession imageIdentity.
	aProcessService crash: anOld.
	aProcessService spawnDetached: aWorkSession imageCommand.
	aShutdown := aWorkSession shutdown.
	theStops := (aShutdown steps collect: [ :each | each planStep action ])
			select: [ :each | each isKindOf: GtLImageStopAction ].
	self assert: theStops notEmpty.
	self assert: (theStops allSatisfy: [ :each | each plannedIdentity isNil ]).
	self assert: aShutdown isDone description: [ aShutdown summary ].
	self
		assert: ((aShutdown steps
				detect: [ :each | each planStep action isKindOf: GtLImageFindLiveAction ])
				message includesSubstring: 'pid ' , anOld pid printString , ' ') not.
	self
		assert: ((aProcessService processesOfKind: #image)
				select: [ :each | each identity isAliveIn: aProcessService ]) isEmpty.
	^ aShutdown
]

{ #category : 'examples - start' }
GtLImageActionExamples >> aStartAdmittedBeforeADisableSpawnsNoImage [
	"The disabled workbench's refusal is asked again inside image.start, where the start spawns (GtLImageController>>#start:): a Start admitted before the workbench began to be disabled, and still waiting for its installation's key then, spawns no image and fails with the reason."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 a disabled workbench refuses to act, also for a tool that is still open or an operation admitted before: create, the operation queue, the image spawn, the activation and the monitor refuse with the reason; nothing new runs or is written, the work session keeps running, and the workbench announces its deactivation (GtLWorkbenchDeactivated). Enabling again lifts it'>
	| aWorkSession aWorkbench aProcessService anOperationRunner aKey isHeld aRelease isEnded aCommandCount aStart |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aProcessService := aWorkSession environment host processes.
	anOperationRunner := aWorkbench operationEnvironment runner.
	aKey := aWorkSession imageController installationKey.
	isHeld := Semaphore new.
	aRelease := Semaphore new.
	isEnded := Semaphore new.
	aCommandCount := aProcessService commands size.
	[ [ anOperationRunner
		critical: aKey
		during: [ isHeld signal.
			aRelease wait ] ] fork.
	isHeld wait.
	[ aStart := aWorkSession startImage.
	isEnded signal ] fork.
	self waitUntil: [ (self runningImageStartOf: aWorkSession) notNil ].
	aWorkbench lease beginWithdrawal.
	aRelease signal.
	isEnded waitTimeoutMilliseconds: 10000 ]
		ensure: [ aRelease signal.
			aWorkbench lease liftWithdrawal ].
	self assert: aStart isFailed description: [ aStart summary ].
	self
		assert: (aStart summary
				includesSubstring: 'no image is started: the workbench is being disabled')
		description: [ aStart summary ].
	self assert: aProcessService commands size equals: aCommandCount.
	^ aStart
]

{ #category : 'examples - start' }
GtLImageActionExamples >> aStartClaimsTheCanonicalKeyOfItsInstallation [
	"image.start spawns inside the runner's critical section of its endpoint's installation key (GtLOperationRunner>>#critical:during:, shown in aResourceKeyRunsOneBlockAtATime): the canonical key of the installation folder, the one the installation lock and the capacity use."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-8 an image start claims its installation''s canonical key in the runner while it spawns, so two starts on one installation never interleave'>
	| aWorkSession aController |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aController := aWorkSession imageController.
	self
		assert: aController installationKey
		equals: (aWorkSession environment host
				canonicalKeyOf: aWorkSession installation directory).
	self assert: aWorkSession operationTarget imageEndpoint == aController.
	self assert: aWorkSession startImage isDone.
	^ aController
]

{ #category : 'examples - start' }
GtLImageActionExamples >> aStartJoinsOnlyTheStatusItCaused [
	"Start writes its own id into the descriptor (startOperation) before it spawns the image, the startup writes it into its status as cause, and Start takes only the status it caused: a ready status of another Start of this very process is not taken, so that Start fails at its wait."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 a Start joins only the status its startup wrote for it: the descriptor names the Start (startOperation) and the status names it as its cause'>
	| aWorkSession aProcessService aFailed aStart aStatus |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aProcessService := aWorkSession environment host processes.
	aProcessService imageBehavior: #reportsAnEarlierStart.
	aFailed := aWorkSession startImage.
	self assert: aFailed isFailed.
	self assert: aFailed failedStep label equals: 'Wait until the image is ready'.
	self
		assert: (aFailed summary includesSubstring: 'did not report ready')
		description: [ aFailed summary ].
	self assert: aWorkSession descriptorOnDisk startOperation equals: aFailed id.
	aProcessService imageBehavior: nil.
	aStart := aWorkSession startImage.
	self assert: aStart isDone description: [ aStart summary ].
	aStatus := aWorkSession imageController readImageStatus.
	self assert: aStatus cause equals: aStart id.
	self assert: aWorkSession descriptorOnDisk startOperation equals: aStart id.
	^ aStart
]

{ #category : 'examples - start' }
GtLImageActionExamples >> aStartWaitsWhileAnotherHoldsItsInstallationKey [
	"image.start spawns only inside the runner's critical section of its installation's canonical key (GtLOperationRunner>>#critical:during:): while another process holds that key, as another Start of the same installation does while it spawns, the Start waits at that step and spawns nothing; once the key is free it spawns and is done. The runner keeps a key's mutex only while it is claimed."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-8 an image start claims its installation''s canonical key in the runner while it spawns, so two starts on one installation never interleave'>
	| aWorkSession aProcessService anOperationRunner aKey isHeld aRelease aCommandCount aStart isEnded spawnedWhileHeld |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aProcessService := aWorkSession environment host processes.
	anOperationRunner := aWorkSession workbench operationEnvironment runner.
	aKey := aWorkSession imageController installationKey.
	self
		assert: aKey
		equals: (aWorkSession environment host
				canonicalKeyOf: aWorkSession installation directory).
	isHeld := Semaphore new.
	aRelease := Semaphore new.
	isEnded := Semaphore new.
	aCommandCount := aProcessService commands size.
	[ [ anOperationRunner
		critical: aKey
		during: [ isHeld signal.
			aRelease wait ] ] fork.
	isHeld wait.
	[ aStart := aWorkSession startImage.
	isEnded signal ] fork.
	self waitUntil: [ (self runningImageStartOf: aWorkSession) notNil ].
	self
		waitUntil: [ aProcessService commands size > aCommandCount ]
		atMost: 500 milliseconds.
	spawnedWhileHeld := aProcessService commands size > aCommandCount ]
		ensure: [ aRelease signal ].
	isEnded waitTimeoutMilliseconds: 10000.
	self assert: spawnedWhileHeld not.
	self assert: aStart isDone description: [ aStart summary ].
	self assert: aProcessService commands size > aCommandCount.
	self assert: (anOperationRunner resourceMutexes includesKey: aKey) not.
	^ aStart
]

{ #category : 'examples - stop' }
GtLImageActionExamples >> aStopActionIsImpossibleAfterARestartAndSatisfiedWhenTheImageIsGone [
	"A stop action names the process its plan was made for. Checked now: needed while that process is alive, satisfied once no image process is alive, impossible once another process runs (the image restarted since the plan); a plan that finds the image when it runs (Shut down) names none."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 agent-workbench/rule-10 an image action is checked against the process its plan was made for, by identity: a restarted image makes it impossible, a gone image satisfies it'>
	| aWorkSession aController aPlanned aKill aCheck |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aController := aWorkSession imageController.
	aPlanned := aController identity.
	aKill := GtLImageKillAction identity: aPlanned.
	self assert: (aKill checkOn: aController) isNeeded.
	self assert: aWorkSession stopImage isDone.
	self assert: (aKill checkOn: aController) isSatisfied.
	self assert: aWorkSession startImage isDone.
	self assert: (aController identity isSameProcessAs: aPlanned) not.
	aCheck := aKill checkOn: aController.
	self assert: aCheck isImpossible.
	self
		assert: (aCheck reason beginsWith: 'the image restarted since the plan was made').
	self
		assert: ((GtLImageWaitForExitAction identity: aPlanned) checkOn: aController)
				isImpossible.
	self assert: ((GtLImageKillAction identity: nil) checkOn: aController) isNeeded.
	self
		assert: ((GtLTypedRecord fromSpecDictionary: aKill asSpecDictionary role: #action)
				plannedIdentity isSameProcessAs: aPlanned).
	^ aCheck
]

{ #category : 'examples - stop' }
GtLImageActionExamples >> aStopOfAnImageThatDiedSaysNothingWasSaved [
	"A Stop image planned to save a running image, run after the image died: its save and its wait are satisfied, since no image process is alive, so Stop image is done, and its outcome says that nothing was saved because the image was not running."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 a stop names the process the plan was made for; Shut down finds it when it runs'>
	| aWorkSession aPlan aStop aSave |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	aPlan := (aWorkSession newOperation: #stopImage with: nil)
			buildSteps;
			yourself.
	aSave := aPlan steps
			detect: [ :each | each planStep action isKindOf: GtLImageSaveAndQuitAction ].
	aWorkSession environment host processes crash: aWorkSession imageIdentity.
	aStop := aWorkSession submit: aPlan.
	self assert: aStop isDone description: [ aStop summary ].
	self assert: aSave state equals: #skipped.
	self
		assert: aStop summary
		equals: 'Stop image done: the image was not running, so nothing was saved'.
	^ aStop
]

{ #category : 'examples - plans' }
GtLImageActionExamples >> aTypedPlannerPlugsIntoItsKind [
	"A kind names its typed planner (GtLOperationKind>>#planner:), and keeps its key, label, states and the selector that submits it: an operation of the kind is planned by the planner from the operation's facts, its steps are the planner's typed actions, and the planner's refusal refuses the plan in the preview."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-21 a planner of a kind builds its plan from the facts as typed actions, and its refusal is the plan''s'>
	| aWorkSession aKind aPlan aRefused anOperation |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aKind := self evaluationKind.
	self assert: aKind plannerClass equals: GtLExampleEvaluationPlanner.
	aWorkSession workbench registry add: aKind.
	aPlan := (aWorkSession newOperation: #evaluateInImage with: '3 + 4')
			buildSteps;
			yourself.
	self assert: (self typesOf: aPlan) equals: #('image.evaluate').
	self assert: aPlan steps size equals: aPlan plan steps size.
	self assert: aPlan plan refusal isNil.
	aRefused := (aWorkSession newOperation: #evaluateInImage with: '')
			buildSteps;
			yourself.
	self assert: aRefused plan refusal equals: 'there is no source to evaluate'.
	self assert: aRefused steps isEmpty.
	aWorkSession environment host processes
		answer: [ :aSource | Smalltalk compiler evaluate: aSource ]
		toEvaluationsIncluding: 'notPlain'.
	anOperation := aWorkSession submitOperation: #evaluateInImage with: '3 + 4'.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: (anOperation steps first outputs at: 'value') equals: 7.
	self
		assert: (aWorkSession submitOperation: #evaluateInImage with: '') isRefused.
	^ aPlan
]

{ #category : 'private' }
GtLImageActionExamples >> evaluate: aSourceString in: aWorkSession [
	"Submits a plan of one image.evaluate step and answers the operation."

	aWorkSession workbench registry add: self evaluationKind.
	^ aWorkSession submitOperation: #evaluateInImage with: aSourceString
]

{ #category : 'private' }
GtLImageActionExamples >> evaluationKind [
	"A kind of this example's registry only (GtLOperationRegistry>>#add:): a plan of one image.evaluate step on a running image, planned by a typed planner the kind names (GtLOperationKind>>#planner:). No built-in kind uses image.evaluate yet; the lanes' planners use the action."

	^ (GtLOperationKind
		key: #evaluateInImage
		label: 'Evaluate in the image'
		states: #(#running #adopted))
		planner: GtLExampleEvaluationPlanner;
		yourself
]

{ #category : 'examples - evaluate' }
GtLImageActionExamples >> imageEvaluateAnswersPlainValues [
	"image.evaluate asks the image through its control channel for the value of its source as JSON, and keeps the value it reads back: nil, a boolean, an integer, a finite float, a string, an Array and a Dictionary with string keys. A value that is not plain, that holds a part that is not, or that is deeper than 64 levels (a cyclic one), fails the step, naming its class; so does one the JSON writer refuses. A source that returns (^) fails at once, unsent. The fake image plays the agent image's side: it evaluates the source the channel sends. Without a verified channel image.evaluate is impossible, before anything is sent. The fake image evaluates in this image, so its channel waits up to 10 s for an answer, not the fixture's 300 ms: a busy image (a build with its UI open) answers later."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-20 image.evaluate answers plain values: the image writes the value as JSON and the workbench reads it back, so no remote object is made; a value that is not plain fails, naming its class'>
	| aWorkSession aProcessService theValues theFailures aStopped |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkSession controlChannel timeout: 10 seconds.
	aProcessService := aWorkSession environment host processes.
	aProcessService
		answer: [ :aSource | Smalltalk compiler evaluate: aSource ]
		toEvaluationsIncluding: 'notPlain'.
	theValues := #('3 + 4' '#(1 2 3) , #(4)' 'Dictionary new at: ''a'' put: #(true nil 1.5); yourself' '''text''' 'nil')
			collect: [ :aSource | 
				| anOperation |
				anOperation := self evaluate: aSource in: aWorkSession.
				self assert: anOperation isDone description: [ anOperation summary ].
				self assert: anOperation steps first label equals: 'Evaluate ' , aSource.
				anOperation steps first outputs at: 'value' ].
	self assert: theValues first equals: 7.
	self assert: theValues second equals: #(1 2 3 4).
	self assert: ((theValues at: 3) at: 'a') equals: #(true nil 1.5).
	self assert: (theValues at: 4) equals: 'text'.
	self assert: theValues last isNil.
	theFailures := #('1 @ 2' '{ 1. $a }' 'Dictionary new at: 1 put: 2; yourself' 'SmallDictionary new at: ''a'' put: 1; yourself' '| a | a := Array new: 1. a at: 1 put: a. a' '1 / 3' 'Dictionary new at: ''x'' ifAbsent: [ ^ 42 ]')
			collect: [ :aSource | 
				| anOperation |
				anOperation := self evaluate: aSource in: aWorkSession.
				self assert: anOperation isFailed.
				anOperation summary ].
	self
		assert: (theFailures first
				includesSubstring: 'the image answered an instance of Point, which is not a plain value').
	self
		assert: (theFailures second
				includesSubstring: 'the image answered an instance of Character').
	self
		assert: (theFailures third
				includesSubstring: 'the image answered an instance of Dictionary').
	self
		assert: ((theFailures at: 4)
				includesSubstring: 'the image answered an instance of SmallDictionary').
	self
		assert: ((theFailures at: 5)
				includesSubstring: 'the image answered an instance of Array').
	self
		assert: ((theFailures at: 6)
				includesSubstring: 'the image answered an instance of Fraction').
	self
		assert: ((theFailures at: 7) includesSubstring: 'the source returns (^) from its block').
	aStopped := GtLWorkbenchExamples new stoppedWorkSession.
	self
		assert: ((GtLImageEvaluateAction label: 'Evaluate' source: '3 + 4')
				checkOn: aStopped imageController) isImpossible.
	^ theValues
]

{ #category : 'private' }
GtLImageActionExamples >> refusedTypesOf: anOperation [
	"The types of the steps the host refuses now (GtLWorkSessionOperation>>#hostRefusalOf:), as the Plan view marks them."

	^ ((anOperation steps
		select: [ :each | (anOperation hostRefusalOf: each) notNil ])
		collect: [ :each | each planStep action jsonType ]) asArray
]

{ #category : 'private' }
GtLImageActionExamples >> runningImageStartOf: aWorkSession [
	"The step of the operation running on aWorkSession whose image.start runs now, or nil."

	^ aWorkSession queue current
		ifNotNil: [ :anOperation | 
			anOperation steps
				detect: [ :each | 
					(each planStep action isKindOf: GtLImageStartAction)
						and: [ each state = #running ] ]
				ifNone: [ nil ] ]
]

{ #category : 'examples - sources' }
GtLImageActionExamples >> theCopyIsAPlanFragmentWithItsHooksFirst [
	"The copy source's fragment: the source's own pre-copy hooks, then the spec's hooks before the copy, then the copy's plan, the copy and the links, which read the plan's entries as an output reference, and the version record. The journal reads every action back as it was planned."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.6 agent-workbench/rule-21 a copy is a plan fragment of typed actions: pre-copy hooks first, then the spec''s hooks, the copy plan, the copy and the links reading its entries, and the version record; the journal reads them back'>
	| aWorkbench aRequest aCreate theTypes anIndex aCopy aRead |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchAgentImageSourceExamples new
			memoryCopyRequestIn: aWorkbench.
	aRequest draftSpec imageSource
		addPreCopyHook: (GtLBlockPreCopyHook
				label: 'Name the source'
				source: '[ :aSourceDirectory :aStep | aStep message: aSourceDirectory basename ]').
	aRequest draftSpec lifecycleHooks add: GtLExampleEveryPointHook new.
	aCreate := aWorkbench create: aRequest.
	self assert: aCreate isDone description: [ aCreate summary ].
	theTypes := self typesOf: aCreate.
	anIndex := theTypes indexOf: 'preCopyHook.block'.
	self
		assert: (theTypes copyFrom: anIndex to: anIndex + 5)
		equals: #('preCopyHook.block' 'example.hook' 'installation.planCopy' 'copyInstallation.copyEntries' 'installation.linkSharedEntries' 'session.recordVersion').
	self
		assert: (aCreate plan steps at: anIndex + 1) action label
		equals: 'Hook beforeCopy'.
	aCopy := (aCreate plan steps at: anIndex + 3) action.
	self assert: (aCopy at: #entries) stepIndex equals: anIndex + 2.
	self assert: (aCopy at: #entries) key equals: 'entries'.
	self
		assert: ((aCreate plan steps at: anIndex + 4) action at: #entries)
		equals: (aCopy at: #entries).
	aRead := aCreate target operations detect: [ :each | each id = aCreate id ].
	self
		assert: (aRead plan steps collect: [ :each | each action ]) asArray
		equals: (aCreate plan steps collect: [ :each | each action ]) asArray.
	^ aCreate
]

{ #category : 'examples - stop' }
GtLImageActionExamples >> theFakeChannelOfAnImageThatEndedAnswersNothing [
	"The fake control channel plays a socket to the image process: once that process ended it refuses every evaluation, so no example can save, quit or ask an image that is gone through a channel opened before."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-10 a stop names the process the plan was made for; Shut down finds it when it runs'>
	| aWorkSession aChannel aResult |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aChannel := aWorkSession imageController controlChannel.
	self assert: (aChannel evaluate: '[ 3 + 4 ]') isSuccess.
	aWorkSession environment host processes crash: aWorkSession imageIdentity.
	aResult := aChannel evaluate: '[ 3 + 4 ]'.
	self assert: aResult isSuccess not.
	self assert: (aResult errorText includesSubstring: 'connection refused').
	^ aResult
]

{ #category : 'examples - plans' }
GtLImageActionExamples >> theImagePlansAreMadeOfImageActions [
	"Start, Stop, Kill and Shut down build their steps; the steps that reach the image are image actions, typed data in the plan (rule-21)."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-21 the steps of Start, Stop, Kill and Shut down that reach the image are typed image actions in the plan shown'>
	| aWorkSession thePlans aStart |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	thePlans := Dictionary new.
	#(#stopImage #killImage #shutdown)
		do: [ :aKey | 
			thePlans
				at: aKey
				put: (self
						typedStepsOf: ((aWorkSession newOperation: aKey with: nil)
								buildSteps;
								yourself)) ].
	self assert: aWorkSession stopImage isDone.
	aStart := (aWorkSession newOperation: #startImage with: nil)
			buildSteps;
			yourself.
	thePlans at: #startImage put: (self typedStepsOf: aStart).
	self
		assert: (thePlans at: #stopImage)
		equals: #('image.saveAndQuit' 'image.waitForExit').
	self
		assert: (thePlans at: #killImage)
		equals: #('image.kill' 'image.waitForExit' 'session.keepUnsavedWork').
	self
		assert: (thePlans at: #shutdown)
		equals: #('agent.stop' 'image.findLive' 'image.saveAndQuit' 'image.waitForExit').
	self
		assert: (thePlans at: #startImage)
		equals: #('image.checkNoLiveImage' 'session.reservePorts' 'agent.renderConfiguration' 'session.writeStartupScript' 'image.start' 'image.waitUntilReady' 'image.connectChannel').
	self
		assert: (aStart steps
				detect: [ :each | each planStep action jsonType = 'image.checkNoLiveImage' ])
				isGuard.
	self
		assert: (aStart steps
				detect: [ :each | each planStep action jsonType = 'image.connectChannel' ])
				isCommitPoint.
	self assert: (aStart plan basis includesKey: 'lifecycleHooks').
	^ thePlans
]

{ #category : 'examples - plans' }
GtLImageActionExamples >> theLifecycleHooksAreReadByOnePlannerHelper [
	"The hook actions of a point come from one planner helper on the work session's facts (GtLWorkSessionPlanner>>#lifecycleHookActionsAt:from:): reading the hooks makes them part of the plan's basis, and the copy's hooks before the copy are the source's pre-copy hooks, then the spec's."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-4.1 the lifecycle hooks are read by one planner helper from the work session''s facts, which puts them in the plan''s basis'>
	| aWorkbench aRequest aCreate aFacts thePoints |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchAgentImageSourceExamples new
			memoryCopyRequestIn: aWorkbench.
	aRequest draftSpec lifecycleHooks add: GtLExampleEveryPointHook new.
	aCreate := aWorkbench create: aRequest.
	self assert: aCreate isDone description: [ aCreate summary ].
	aFacts := (aCreate workSession newOperation: #stopImage with: nil) facts.
	self assert: (aFacts readKeys includes: 'lifecycleHooks') not.
	thePoints := #(#beforeCopy #beforeStop)
			collect: [ :aPoint | 
				((GtLWorkSessionPlanner new lifecycleHookActionsAt: aPoint from: aFacts)
					collect: [ :each | each label ]) asArray ].
	self assert: thePoints equals: #(#('Hook beforeCopy') #('Hook beforeStop')).
	self assert: (aFacts readKeys includes: 'lifecycleHooks').
	^ thePoints
]

{ #category : 'examples - plans' }
GtLImageActionExamples >> thePlanShowsWhatEachStepHolds [
	"The Plan view's Holds column shows what the plan holds for each step: the parameters of a typed action (the image process a stop names, by its pid and start time) and the literal a builder block planned for a block action (the prompt a launch sends), so the person confirms what each step is done with."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-21 the plan shown says what each step holds: the prompt the launch sends and the parameters of each typed action'>
	| aWorkSession aStop aQuit aLaunch aPrepare |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	aStop := GtLWorkbenchPlanExamples new planOf: #stopImage in: aWorkSession.
	aQuit := aStop steps
			detect: [ :each | each planStep action isKindOf: GtLImageStopAction ].
	self
		assert: ((aStop heldTextOf: aQuit)
				includesSubstring: 'identity: ' , aWorkSession imageIdentity printString)
		description: [ aStop heldTextOf: aQuit ].
	self assert: ((aStop heldTextOf: aQuit) includesSubstring: '{') not.
	aWorkSession agent conversations removeAll.
	aLaunch := (aWorkSession
			newOperation: #launchAgent
			with: (GtLAgentLaunch newConversationWith: 'Answer with the fix.'))
			buildSteps;
			yourself.
	aPrepare := aLaunch steps detect: [ :each | each label = 'Prepare launch' ].
	self
		assert: ((aLaunch heldTextOf: aPrepare)
				includesSubstring: 'prompt: Answer with the fix.')
		description: [ aLaunch heldTextOf: aPrepare ].
	^ aLaunch
]

{ #category : 'examples - sources' }
GtLImageActionExamples >> theReleaseAndTheLocalBuildAreFragmentsOfTheirOwn [
	"The release downloads and unpacks; it records no version step (its tag is its version). Each fragment sits between the work session's own steps, which begin the provisioning and record the installation, after the steps of Create that name the session and make its folder. The local build checks the disk first, as a guard, then downloads the installer when no path is given, builds, and records the version it built."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 agent-workbench/client-3.1 the release and the local build are plan fragments of typed actions: a release records no version step, a local build checks the disk first'>
	| aWorkbench aRelease aBuild theTypes |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRelease := ((GtLWorkSessionRequest
			workbench: aWorkbench
			profile: GtLWorkbenchProfile releaseWithClaudeInTerminal)
			title: 'Release';
			yourself) preview.
	self
		assert: ((self typedStepsOf: aRelease) first: 7)
		equals: #('session.checkRequestedPorts' 'session.chooseName' 'session.createFolder' 'session.beginProvisioning' 'installation.download' 'release.unpack' 'session.recordInstallation').
	self assert: ((self typesOf: aRelease) includes: 'session.recordVersion') not.
	aBuild := (GtLWorkbenchAgentImageSourceExamples new
			localBuildRequestIn: (GtLWorkbenchAgentImageSourceExamples new
					memoryWorkbenchWithInstaller: #succeeds)) preview.
	theTypes := (self typedStepsOf: aBuild) allButFirst: 3.
	self
		assert: (theTypes copyFrom: 1 to: 6)
		equals: #('session.beginProvisioning' 'host.checkDiskSpace' 'installation.download' 'build.runInstaller' 'session.recordVersion' 'session.recordInstallation').
	self
		assert: (aBuild steps
				detect: [ :each | each planStep action jsonType = 'host.checkDiskSpace' ])
				isGuard.
	^ {aRelease.
		aBuild}
]

{ #category : 'examples - start' }
GtLImageActionExamples >> theStartupFailureHandlerNamesTheStartAsItsCause [
	"The handler of the startup script runs when the workbench code cannot be loaded, so it reads the Start's id from session.json itself. It writes a failed status with that cause, which the Start takes at once; a descriptor it cannot read leaves no cause."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-4.1.3 a startup that cannot load the workbench code writes a failed status naming the Start that caused it, so that Start fails at once with the reason'>
	| aDirectory aHandlerOf theStatuses |
	aDirectory := (FileLocator temp
			/ ('gtl-startup-handler-' , UUID new asString36)) asFileReference.
	aHandlerOf := [ :aDescriptorFile | 
		'[ nil error: ''the workbench code cannot be loaded'' ] on: Error do: '
			, (GtLStartupScript new failureHandlerTemplate
					format: (Dictionary new
							at: 'descriptor' put: aDescriptorFile fullName printString;
							at: 'statusFile'
								put: (aDirectory / GtLImageStatus fileName) fullName printString;
							at: 'protocolVersion' put: GtLImageStatus protocolVersion printString;
							at: 'currentProcessId' put: '4242';
							yourself)) ].
	theStatuses := [ aDirectory ensureCreateDirectory.
		aDirectory / GtLWorkSessionDescriptor fileName
			writeStreamDo: [ :aStream | aStream nextPutAll: '{"startOperation":"start-7"}' ].
		{aDirectory / GtLWorkSessionDescriptor fileName.
			aDirectory / 'missing.json'}
			collect: [ :aFile | 
				Smalltalk compiler evaluate: (aHandlerOf value: aFile).
				GtLImageStatus readFromDirectory: aDirectory ] ]
			ensure: [ aDirectory ensureDeleteAll ].
	self
		assert: (theStatuses collect: [ :each | each isFailed ])
		equals: #(true true).
	self
		assert: (theStatuses collect: [ :each | each cause ])
		equals: #('start-7' nil).
	self assert: theStatuses first identity pid equals: 4242.
	self
		assert: (theStatuses first steps first at: 'message')
		equals: 'the workbench code cannot be loaded'.
	^ theStatuses
]

{ #category : 'examples - plans' }
GtLImageActionExamples >> theStepsViewChecksATypedStepAgainNow [
	"The Steps view's Check now asks the check of a step's typed action again (GtLStepRun>>#checkNow), for every typed action with a check of its own, and writes nothing: after a Stop image that saved, its save would not act, since no image process is alive, and it says so without claiming that nothing was saved. A block step has no check."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-6 a step run checks its precondition again now'>
	| aWorkSession aStop aWait aCount aCheck aBlockStep |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession stopAgent isDone.
	aStop := aWorkSession stopImage.
	self assert: aStop isDone.
	aWait := aStop steps
			detect: [ :each | each planStep action isKindOf: GtLImageSaveAndQuitAction ].
	self assert: aWait planStep action hasCheck.
	aCount := aStop events size.
	aCheck := aStop checkNowOf: aWait.
	self assert: aCheck isSatisfied.
	self assert: aCheck reason equals: 'no image process is alive: nothing to save'.
	self assert: aStop events size equals: aCount.
	aBlockStep := ((GtLExampleStepsPlanner
			operationOf: #startImage
			in: aWorkSession
			steps: [ :aPlanner | aPlanner addStep: 'A block step' do: [ :aStep | aStep message: 'done' ] ])
			buildSteps;
			yourself) steps first.
	self assert: (aBlockStep planStep action isKindOf: GtLBlockAction).
	self assert: aBlockStep planStep action hasCheck not.
	self assert: (aBlockStep operation checkNowOf: aBlockStep) isNil.
	^ aStop
]

{ #category : 'private' }
GtLImageActionExamples >> typedStepsOf: anOperation [
	^ (anOperation plan steps
		select: [ :each | each action jsonType notNil ]
		thenCollect: [ :each | each action jsonType ]) asArray
]

{ #category : 'private' }
GtLImageActionExamples >> typesOf: anOperation [
	"The JSON types of the plan's actions, nil for a block step."

	^ (anOperation plan steps collect: [ :each | each action jsonType ]) asArray
]

{ #category : 'private' }
GtLImageActionExamples >> waitUntil: aBlock [
	self waitUntil: aBlock atMost: 5 seconds.
	self assert: aBlock value description: 'the example waited 5 seconds in vain'
]

{ #category : 'private' }
GtLImageActionExamples >> waitUntil: aBlock atMost: aDuration [
	| anEnd |
	anEnd := DateAndTime now + aDuration.
	[ aBlock value or: [ DateAndTime now > anEnd ] ]
		whileFalse: [ (Delay forMilliseconds: 10) wait ]
]

{ #category : 'examples' }
GtLImageActionExamples >> waitUntilReadyAnswersTheBoundPorts [
	"The wait until the image is ready answers the ports the image's status says it bound, as the output boundPorts a later step of the plan reads by reference, and the agent image's startup operation that wrote that status, as agentOperation."

	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-24 the wait until the image is ready answers the ports the image bound, as an output a later step reads, and the startup operation of the agent image that reported ready'>
	| aStart aStep aStatus |
	aStart := GtLWorkbenchExamples new stoppedWorkSession startImage.
	self assert: aStart isDone description: [ aStart summary ].
	aStep := aStart steps
			detect: [ :each | each planStep action class = GtLImageWaitUntilReadyAction ].
	aStatus := aStart workSession imageController readImageStatus.
	self assert: (aStep outputs at: 'boundPorts') notEmpty.
	self
		assert: (Dictionary newFrom: (aStep outputs at: 'boundPorts') associations)
		equals: (Dictionary newFrom: aStatus boundPorts associations).
	self
		assert: aStep outputs keys asSortedCollection asArray
		equals: #('agentOperation' 'boundPorts').
	self assert: (aStep outputs at: 'agentOperation') equals: aStatus operation.
	self assert: ((aStep outputs at: 'agentOperation') endsWith: '-startup').
	^ aStep
]

{ #category : 'examples - host' }
GtLImageActionExamples >> windowsRefusesTheImageActionsInThePreview [
	"On a host that has not built an image action's intent, the plan shown is refused with the host's text (GtLHost>>#refusalFor:), and its Plan view marks each step the host refuses."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.7 on Windows the plan of Start, Stop and Kill is refused before it runs with the host''s text of its first image action, and the Plan view marks the steps the host refuses'>
	| aWorkSession aMacHost aWindowsHost aPreviewOf theRefusals |
	aWorkSession := GtLWorkbenchHostMatrixExamples new createdOn: GtLHost macOS.
	aMacHost := aWorkSession environment host.
	aWindowsHost := GtLFakeHost
			on: GtLHost windows
			processes: aWorkSession environment host processes.
	theRefusals := OrderedDictionary new.
	aPreviewOf := [ :aKey | 
		[ | aPreview |
		aWorkSession environment host: aWindowsHost.
		aPreview := (aWorkSession newOperation: aKey with: nil)
				buildSteps;
				yourself.
		theRefusals
			at: aKey
			put: aPreview plan refusal -> (self refusedTypesOf: aPreview) ]
			ensure: [ aWorkSession environment host: aMacHost ] ].
	aPreviewOf value: #stopImage.
	aPreviewOf value: #killImage.
	self assert: aWorkSession stopImage isDone.
	aPreviewOf value: #startImage.
	self
		assert: (theRefusals at: #stopImage)
		equals: 'Stopping an image is not built for Windows yet: it needs process identity, detaching and tree termination'
				-> #('image.saveAndQuit' 'image.waitForExit').
	self
		assert: (theRefusals at: #killImage)
		equals: 'Killing an image is not built for Windows yet: it needs process identity, detaching and tree termination'
				-> #('image.kill' 'image.waitForExit').
	self
		assert: (theRefusals at: #startImage)
		equals: 'Starting an image is not built for Windows yet: it needs process identity, detaching and tree termination'
				-> #('image.checkNoLiveImage' 'image.start' 'image.waitUntilReady' 'image.connectChannel').
	^ theRefusals
]
