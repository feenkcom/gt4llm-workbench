"
I am the planner of the operation kinds of one work session: I turn what was asked into a plan of typed actions on its target.

A kind names its planner, a subclass of mine, with {{gtMethod:GtLOperationKind>>#planner:}}. An operation of the kind asks it once for its steps ({{gtMethod:GtLWorkSessionOperation>>#addStepsOf:for:}}), from the facts of the work session ({{gtClass:GtLWorkSessionFactSource}}); the facts read become the plan's basis, so a plan is refused as stale when one of them changed since it was shown, or when another operation of the work session was admitted or ended since ({{gtClass:GtLWorkSessionTarget}}). Planning changes nothing.

To write a planner, subclass me and:
- answer kindKey, and add the steps in addStepsTo:for:from:;
- refuse with refusalOf:from: when the facts do not allow the kind;
- on the class side, answer isReadOnly when the plan changes nothing, and {{gtMethod:GtLWorkSessionPlanner class>>#plansFromItsArguments}} when it plans from what it was asked with (Plan again then refuses it, since the journal does not keep those arguments).

What every subclass gets from me:
- the lifecycle hooks' actions at a point of the plan, in the spec's order ({{gtMethod:GtLWorkSessionPlanner>>#addLifecycleHookActionsAt:to:from:}}); the hooks are read as a fact, a hook that fails to answer adds nothing and is a problem of the work session, never a refusal, and its actions before a stop are best effort ({{gtMethod:GtLWorkSessionPlanner class>>#bestEffortPoints}})
- Plan again of an interrupted operation of my kind, which plans it with a new planner of mine and refuses it with the kind's gate ({{gtMethod:GtLWorkSessionPlanner>>#planFor:on:}})
- the refusal for a caller that cannot confirm a plan that is destructive or loses work, which names what it would lose ({{gtMethod:GtLWorkSessionPlanner>>#refusalWithoutConfirmationOf:}})
"
Class {
	#name : 'GtLWorkSessionPlanner',
	#superclass : 'GtLPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'hooks' }
GtLWorkSessionPlanner class >> bestEffortPoints [
	"Where a hook's action that fails when it runs does not fail its operation: before the image stops, since Stop must always work (DEC-72). Its step is shown failed, the work session keeps the failure as a problem (GtLWorkSession>>#failedHookActions), and the operation goes on. At the other points a failing action fails its operation, as any step does."

	^ #(#beforeStop)
]

{ #category : 'testing' }
GtLWorkSessionPlanner class >> isReadOnly [
	^ false
]

{ #category : 'testing' }
GtLWorkSessionPlanner class >> plansFromItsArguments [
	"Whether I plan from the arguments an operation of my kind was asked with (a prompt, a title, an answer, a request), which the journal does not keep: the core cannot plan my kind again from a journaled plan (planFor:on:)."

	^ false
]

{ #category : 'hooks' }
GtLWorkSessionPlanner >> actionsOf: theHooks at: aPoint for: aWorkSession [
	"The actions theHooks answer at aPoint, one of GtLLifecycleHook class>>#points (another point is an error of the planner that asks). A hook whose actionsAt:for: fails adds none: it is a problem of the work session, and a hook never refuses an operation, Stop included."

	| theActions |
	(GtLLifecycleHook points includes: aPoint)
		ifFalse: [ ^ self error: aPoint printString , ' is not a point of the lifecycle hooks' ].
	theActions := OrderedCollection new.
	theHooks
		do: [ :each | 
			theActions
				addAll: ([ | theAnswered |
					theAnswered := each actionsAt: aPoint for: aWorkSession.
					aWorkSession noteLifecycleHook: each answeredAt: aPoint.
					theAnswered ]
						on: Error
						do: [ :anError | 
							aWorkSession
								noteLifecycleHookProblem: (GtLLifecycleHookProblem
										hook: each
										entry: aPoint
										message: anError messageText asString).
							anError return: #() ]) ].
	^ theActions asArray
]

{ #category : 'hooks' }
GtLWorkSessionPlanner >> actionsOf: theHooks at: aPoint for: aWorkSession noting: aFacts [
	| theActions |
	theActions := self
			actionsOf: theHooks
			at: aPoint
			for: aWorkSession.
	aWorkSession lifecycleHookProblems
		ifNotEmpty: [ aFacts at: 'lifecycleHookProblems' ].
	^ theActions
]

{ #category : 'planning' }
GtLWorkSessionPlanner >> add: anAction to: aPlan from: aFacts [
	"How a planner of a work session's kind, and a plan fragment it asks (an image source's), adds an action: as aPlan's next step, refused when the host has not built the action's intent (GtLPlan>>#add:). Answers the plan step, which the caller may mark (role:, beCommitPoint, intent:)."

	^ aPlan add: anAction
]

{ #category : 'hooks' }
GtLWorkSessionPlanner >> addLifecycleHookActionsAt: aPoint to: aPlan from: aFacts [
	"How a planner of a work session's kind adds the hooks' actions at aPoint to its plan: each is refused by the host when the host has not built its intent (GtLPlan>>#add:), and is best effort at the bestEffortPoints. Answers the plan steps it added."

	^ (self lifecycleHookActionsAt: aPoint from: aFacts)
		collect: [ :each | 
			| aPlanStep |
			aPlanStep := aPlan add: each.
			(self class bestEffortPoints includes: aPoint)
				ifTrue: [ aPlanStep beBestEffort ].
			aPlanStep ]
]

{ #category : 'hooks' }
GtLWorkSessionPlanner >> beforeCopyActionsOf: aCopySource from: aFacts [
	"The actions before an installation is copied, the point #beforeCopy of the copy source's plan fragment: first the copy source's own pre-copy hooks', read as the fact preCopyHooks (so a plan shown before they changed is stale), then the spec's lifecycle hooks'."

	^ (self
		actionsOf: (self preCopyHooksFrom: (aFacts at: 'preCopyHooks'))
		at: #beforeCopy
		for: aFacts target workSession
		noting: aFacts) , (self lifecycleHookActionsAt: #beforeCopy from: aFacts)
]

{ #category : 'hooks' }
GtLWorkSessionPlanner >> lifecycleHookActionsAt: aPoint from: aFacts [
	"The actions the work session's lifecycle hooks answer at aPoint, in the spec's order. The hooks are read as the fact lifecycleHooks of aFacts, so they are in the plan's basis; a hook that answers none adds nothing. A hook that cannot be read or that fails to answer adds nothing either, and the plan reads the fact lifecycleHookProblems, so its basis names it."

	^ self
		actionsOf: (self lifecycleHooksFrom: (aFacts at: 'lifecycleHooks'))
		at: aPoint
		for: aFacts target workSession
		noting: aFacts
]

{ #category : 'hooks' }
GtLWorkSessionPlanner >> lifecycleHooksFrom: theRecords [
	"The hooks of the records the fact lifecycleHooks holds that read back. A record that does not read back (a client class that is not loaded) adds no actions: it is a problem of the work session (GtLWorkSession>>#lifecycleHookProblems), never a refusal."

	| theTypes |
	theTypes := GtLRecordTypes new.
	^ (theRecords
		collect: [ :each | theTypes recordFrom: each role: #lifecycleHook ])
		select: [ :each | each isResolved ]
]

{ #category : 'planning' }
GtLWorkSessionPlanner >> planFor: aRequest on: aTarget [
	"How the core plans my kind on a work session's target (Plan again, GtLOperation>>#planAgainOn:): as a work session's operation is planned, with what my kind gives a plan (GtLOperationRegistry>>#describe:), refused by its gate (the work session's state and conditions) so the plan shown says why; refused at once when I plan from arguments, since aRequest is only what the journal keeps (plansFromItsArguments). The work session's queue judges the gate again when the plan is submitted, as for every operation of the work session."

	| aRegistry aKind aPlan |
	aRegistry := aTarget workSession workbench registry.
	aKind := aRegistry kindAt: self kindKey ifAbsent: [ nil ].
	self class plansFromItsArguments
		ifTrue: [ aPlan := GtLPlan new
					id: aTarget environment ids next;
					kindKey: self kindKey;
					targetId: aTarget id;
					request: aRequest;
					epoch: aTarget epoch;
					planner: self;
					yourself.
			aPlan
				refusal: (aKind ifNil: [ self kindKey asString ] ifNotNil: [ aKind label ])
						, ' is planned from what it was asked with, which its journal does not keep: ask for it again' ]
		ifFalse: [ aPlan := super planFor: aRequest on: aTarget ].
	aRegistry describe: aPlan.
	aKind ifNil: [ ^ aPlan ].
	aPlan refusal
		ifNil: [ (aTarget workSession status refusalReasonFor: self kindKey)
				ifNotNil: [ :aRefusal | aPlan refusal: aRefusal ] ].
	^ aPlan
]

{ #category : 'hooks' }
GtLWorkSessionPlanner >> preCopyHooksFrom: theRecords [
	| theTypes |
	theTypes := GtLRecordTypes new.
	^ (theRecords
		collect: [ :each | theTypes recordFrom: each role: #preCopyHook ])
		select: [ :each | each isResolved ]
]

{ #category : 'refusing' }
GtLWorkSessionPlanner >> refusalWithoutConfirmationOf: anOperation [
	"Why a caller that cannot confirm, such as the workbench agent through MCP or a parent whose confirmation does not cover its children, may not run anOperation, which I planned: nil when its plan needs no confirmation. The text names what the plan would lose, as its Plan view does. GtLDeletePlanner answers its own."

	| theStepsLosingWork |
	anOperation needsConfirmation ifFalse: [ ^ nil ].
	theStepsLosingWork := anOperation steps select: [ :each | each losesWork ].
	theStepsLosingWork
		ifEmpty: [ ^ anOperation label
				, ' needs a confirmation in the workbench: it is destructive' ].
	^ anOperation label , ' needs a confirmation in the workbench: '
		, ('; '
				join: (theStepsLosingWork collect: [ :each | each label , ' ' , each intent ]))
]
