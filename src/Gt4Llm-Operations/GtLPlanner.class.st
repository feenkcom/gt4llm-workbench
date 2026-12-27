"
I make the plan of one kind of operation from a request and a target's facts, and change nothing.

{{gtMethod:GtLPlanner>>#planFor:on:}} is my template: it reads the target's epoch, makes the plan with a fresh id, asks my gate ({{gtMethod:GtLPlanner>>#refusalOf:from:}}, nil or why this kind cannot be asked now) and, when the gate lets the request through, {{gtMethod:GtLPlanner>>#addStepsTo:for:from:}}, which a subclass implements. What I read of the target goes through its facts ({{gtClass:GtLFacts}}), which become the plan's basis; I never ask the host to change anything, so planning is safe to repeat. The runner asks my gate again from fresh facts when the plan is submitted. A planner may add the steps of another ({{gtMethod:GtLPlanner>>#addStepsOf:to:for:from:}}): they share the facts, so the basis merges by itself.

A planner is registered in its environment by its kind key ({{gtMethod:GtLOperationEnvironment>>#register:}}), so a plan read back finds it. The core has the planners of two repairs, {{gtClass:GtLUndoPlanner}} and {{gtClass:GtLAcceptAsIsPlanner}}; the planners of the other kinds are a consumer's. The other two repairs reuse a kind's own planner: Plan again plans the failed operation's request again ({{gtMethod:GtLOperation>>#planAgainOn:}}), and Retry plans a new request of that kind as a repair of its last operation ({{gtMethod:GtLTarget>>#retryPlanOf:kind:}}).
"
Class {
	#name : 'GtLPlanner',
	#superclass : 'Object',
	#category : 'Gt4Llm-Operations-Plans',
	#package : 'Gt4Llm-Operations',
	#tag : 'Plans'
}

{ #category : 'planning' }
GtLPlanner >> addStepsOf: aPlanner to: aPlan for: aRequest from: aFacts [
	^ aPlanner addStepsTo: aPlan for: aRequest from: aFacts
]

{ #category : 'planning' }
GtLPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLPlanner >> kindKey [
	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLPlanner >> label [
	^ self kindKey
]

{ #category : 'accessing' }
GtLPlanner >> labelFor: aRequest [
	^ self label
]

{ #category : 'planning' }
GtLPlanner >> planFor: aRequest on: aTarget [
	| anEpoch aFacts aPlan |
	anEpoch := aTarget epoch.
	aFacts := aTarget facts.
	aPlan := GtLPlan new
			id: aTarget environment ids next;
			kindKey: self kindKey;
			label: (self labelFor: aRequest);
			targetId: aTarget id;
			request: aRequest;
			epoch: anEpoch;
			planner: self;
			host: aTarget environment host;
			yourself.
	(aTarget ensureRestored ifNil: [ self refusalOf: aRequest from: aFacts ])
		ifNil: [ self
				addStepsTo: aPlan
				for: aRequest
				from: aFacts ]
		ifNotNil: [ :aRefusal | aPlan refusal: aRefusal ].
	aPlan basis: aFacts basis.
	^ aPlan
]

{ #category : 'planning' }
GtLPlanner >> refusalOf: aRequest from: aFacts [
	"The gate: nil, or why this kind cannot be asked now."

	^ nil
]
