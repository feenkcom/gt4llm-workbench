"
I make the plan of one kind of operation from a request and a target's facts, and change nothing.

{{gtMethod:GtLPlanner>>#planFor:on:}} is my template: it reads the target's epoch, makes the plan with a fresh id, asks my refusal ({{gtMethod:GtLPlanner>>#refusalOf:from:}}, nil or why this kind cannot be asked now) and, when it lets the request through, {{gtMethod:GtLPlanner>>#addStepsTo:for:from:}}, which a subclass implements. What I read of the target goes through its facts ({{gtClass:GtLPlanFacts}}), which become the plan's basis; I never ask the host to change anything, so planning is safe to repeat. The runner's admission asks my refusal again from fresh facts when the plan is submitted (its rule plan refusal), and asks me whether a plan that needs a confirmation may run without one ({{gtMethod:GtLPlanner>>#refusalWithoutConfirmationOf:}}; by default the plan's own answer, {{gtMethod:GtLPlan>>#refusalWithoutConfirmation}}). A planner may add the steps of another ({{gtMethod:GtLPlanner>>#addStepsOf:to:for:from:}}): they share the facts, so the basis merges by itself.

A planner is registered in its environment by its kind key ({{gtMethod:GtLOperationEnvironment>>#register:}}), so a plan read back finds it. The core has the planners of two repairs, {{gtClass:GtLUndoPlanner}} and {{gtClass:GtLAcceptAsIsPlanner}}; the planners of the other kinds are a client's. The other two repairs reuse a kind's own planner: Plan again plans the failed operation's request again ({{gtMethod:GtLOperation>>#planAgainOn:}}), and Retry plans a new request of that kind as a repair of its last operation ({{gtMethod:GtLOperationTarget>>#plan:repairsTheLastOperationOfKind:}}).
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

{ #category : 'views' }
GtLPlanner >> gtSummaryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Summary';
		priority: 5;
		question: 'Which kind of operation do I plan, what is it about, and who decides when it is refused or may run without a confirmation?';
		items: [ self summaryRows ];
		column: 'Property'
			text: [ :each | each key ]
			width: 160;
		column: 'Value' text: [ :each | each value ];
		send: [ :each | each value ]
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

{ #category : 'planning' }
GtLPlanner >> refusalWithoutConfirmationOf: anOperation [
	"Why anOperation, which I planned, may not run unless a person confirms its plan, or nil when I allow it without one; asked only when its plan needs a confirmation (GtLPlan>>#needsConfirmation)."

	^ anOperation plan refusalWithoutConfirmation
]

{ #category : 'views' }
GtLPlanner >> summaryRows [
	"The rows of my Summary view: my kind and label, the first line of my class comment, and the class that answers each of my two questions to the admission."

	^ {'Kind' -> self kindKey asString.
		'Label' -> self label asString.
		'About'
			-> (self class comment
					ifNil: [ '' ]
					ifNotNil: [ :aComment | 
						aComment trimBoth lines
							ifEmpty: [ '' ]
							ifNotEmpty: [ :theLines | theLines first ] ]).
		'Refused when'
			-> ((self class lookupSelector: #refusalOf:from:) methodClass == GtLPlanner
					ifTrue: [ 'never by me: every request is planned' ]
					ifFalse: [ 'my refusalOf:from: says so ('
							, (self class lookupSelector: #refusalOf:from:) methodClass name , ')' ]).
		'Without confirmation'
			-> ((self class lookupSelector: #refusalWithoutConfirmationOf:) methodClass
					== GtLPlanner
					ifTrue: [ 'as the plan says (GtLPlan>>#refusalWithoutConfirmation)' ]
					ifFalse: [ 'as '
							, (self class lookupSelector: #refusalWithoutConfirmationOf:) methodClass name
							, ' decides' ])}
]
