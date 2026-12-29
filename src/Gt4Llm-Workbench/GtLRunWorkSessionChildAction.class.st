"
I am the step of a workbench operation that runs one operation of a work session as its child: a Shut down of Stop all, a Delete of Delete unused.

When my step runs I find the work session by its id, plan its operation from fresh facts and submit it with my operation as its parent ({{gtMethod:GtLWorkSession>>#submitChild:of:losingAtMost:}}). My parameter losing is what my step showed the child would lose: the child runs with its parent's confirmation only when its fresh plan loses no more, and is refused, with what it would lose beyond it, otherwise; a step that showed no loss submits its child unconfirmed. I wait for the child's end at most my timeout, then cancel it, unless told not to wait (Stop all's first pass, whose next step waits for all its Shut downs together).

My step fails, and the work session is kept, when the work session is busy, runs an operation in another workbench image, or, for Delete unused, was used since the date the request names (unusedSince). My check is satisfied when the work session is gone, or, for a Shut down, when it has no live image or agent and no operation. My outputs name the child operation and how it ended. {{gtClass:GtLStopAllPlanner}} and {{gtClass:GtLDeleteUnusedPlanner}} add me.
"
Class {
	#name : 'GtLRunWorkSessionChildAction',
	#superclass : 'GtLWorkbenchAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'declaring' }
GtLRunWorkSessionChildAction class >> jsonType [
	"A step of an operation on the workbench target, as the other workbench.* types: it reaches the work session whose operation it runs by its id."

	^ 'workbench.runChild'
]

{ #category : 'instance creation' }
GtLRunWorkSessionChildAction class >> kind: aKindKey of: aWorkSession losing: theLosses preview: aString timeout: aDurationOrNil [
	"theLosses are what the child's plan loses as its parent's plan shows it (GtLPlan>>#losses, empty when the parent shows none): the step loses that work, so the parent's plan needs a confirmation, and the child runs only when its fresh plan loses no more."

	| aDictionary |
	aDictionary := Dictionary new
			at: 'kind' put: aKindKey asString;
			at: 'workSession' put: aWorkSession id;
			at: 'title' put: aWorkSession title;
			yourself.
	theLosses
		ifNotEmpty: [ aDictionary
				at: 'losing'
				put: (theLosses collect: [ :each | each asRecord ]) asArray ].
	(aWorkSession workbench registry kindAt: aKindKey ifAbsent: [ nil ])
		ifNotNil: [ :aKind | aDictionary at: 'kindLabel' put: aKind label ].
	aString ifNotNil: [ aDictionary at: 'preview' put: aString ].
	aDurationOrNil
		ifNotNil: [ aDictionary at: 'timeoutMilliseconds' put: aDurationOrNil asMilliSeconds ].
	^ self with: aDictionary
]

{ #category : 'instance creation' }
GtLRunWorkSessionChildAction class >> kind: aKindKey of: aWorkSession losing: theLosses preview: aString timeout: aDurationOrNil waits: aWaitsBoolean [
	"Without waiting, my step ends once the child is submitted (Stop all's first pass submits every Shut down, and its next step waits for them together)."

	^ (self
		kind: aKindKey
		of: aWorkSession
		losing: theLosses
		preview: aString
		timeout: aDurationOrNil)
		at: #waitsForTheChild put: aWaitsBoolean;
		yourself
]

{ #category : 'declaring' }
GtLRunWorkSessionChildAction class >> outputs [
	^ #('workSession' 'childOperation' 'childState' 'childOutcome')
]

{ #category : 'declaring' }
GtLRunWorkSessionChildAction class >> parameters [
	^ {GtLActionParameter named: #kind kind: #string.
		(GtLActionParameter named: #kindLabel kind: #string) default: nil.
		GtLActionParameter named: #workSession kind: #string.
		GtLActionParameter named: #title kind: #string.
		(GtLActionParameter named: #losing kind: #json) default: #().
		(GtLActionParameter named: #preview kind: #string) default: nil.
		(GtLActionParameter named: #timeoutMilliseconds kind: #integer) default: nil.
		(GtLActionParameter named: #waitsForTheChild kind: #boolean) default: true.
		(GtLActionParameter named: #unusedSince kind: #string) default: nil}
]

{ #category : 'running' }
GtLRunWorkSessionChildAction >> busyTextOf: aWorkSession [
	^ (self at: #title) , ' is still busy with '
		, (aWorkSession submissions current
				ifNil: [ 'an operation' ]
				ifNotNil: [ :anOperation | anOperation label ])
		, ((self at: #waitsForTheChild) = false
				ifTrue: [ ': the second pass shuts it down once it ended' ]
				ifFalse: [ ': it is kept' ])
]

{ #category : 'running' }
GtLRunWorkSessionChildAction >> checkIn: aContext [
	"Satisfied when there is nothing left to do: the work session is gone, or a Shut down finds no live image or agent and no operation."

	| aWorkSession |
	aWorkSession := (self childWorkSessionIn: aContext)
			ifNil: [ ^ GtLCheckResult satisfied: (self at: #title) , ' is gone' ].
	((self at: #kind) = 'shutdown'
		and: [ aWorkSession isBusy not and: [ (aWorkSession status allows: #shutdown) not ] ])
		ifTrue: [ ^ GtLCheckResult satisfied: (self at: #title) , ' has no live image or agent' ].
	^ GtLCheckResult needed: (self at: #title) , ' is ' , aWorkSession status label
]

{ #category : 'accessing' }
GtLRunWorkSessionChildAction >> childTextOf: aChild [
	"My child operation as the Steps view names it: by its kind and its work session, as its id is an output."

	^ aChild label , ' of ' , (self at: #title)
]

{ #category : 'running' }
GtLRunWorkSessionChildAction >> childWorkSessionIn: aContext [
	"The work session my child runs on, found by its id; my step's target is the workbench."

	^ (self workbenchIn: aContext)
		workSessionWithId: (self at: #workSession)
		ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLRunWorkSessionChildAction >> intent [
	^ (self at: #preview)
		ifNil: [ 'runs ' , self kindLabel , ' of ' , (self at: #title) , ' as a child' ]
		ifNotNil: [ :aPreview | aPreview ]
]

{ #category : 'accessing' }
GtLRunWorkSessionChildAction >> kindLabel [
	^ (self at: #kindLabel)
		ifNil: [ GtLWorkSessionOperation labelFor: (self at: #kind) ]
]

{ #category : 'accessing' }
GtLRunWorkSessionChildAction >> label [
	^ self kindLabel , ' ' , (self at: #title)
]

{ #category : 'accessing' }
GtLRunWorkSessionChildAction >> losses [
	"What the child's plan lost when my parent's plan was made (GtLLoss), as that plan shows it; empty when it shows none."

	^ ((self at: #losing) ifNil: [ #() ])
		collect: [ :each | GtLLoss fromRecord: each ]
]

{ #category : 'running' }
GtLRunWorkSessionChildAction >> performIn: aContext [
	"A work session still busy is not waited for: Stop all's first step already waited for the operations it cancelled, all together, and its second pass shuts down those that ended since; Delete unused keeps a busy work session, which is in use. So my step never holds the workbench target while a work session is busy. My child loses no more than my step showed (losses)."

	| aWorkSession aChild |
	aWorkSession := (self childWorkSessionIn: aContext)
			ifNil: [ ^ aContext message: (self at: #title) , ' is gone' ].
	aContext output: 'workSession' put: aWorkSession id.
	aWorkSession operationTarget runningElsewhere
		ifNotNil: [ :anOther | 
			^ aContext
				failWith: (self at: #title) , ' runs ' , anOther label , ' in another workbench image' ].
	aWorkSession isBusy
		ifTrue: [ ^ aContext failWith: (self busyTextOf: aWorkSession) ].
	(self usedSinceRefusalOf: aWorkSession)
		ifNotNil: [ :aReason | ^ aContext failWith: aReason ].
	aChild := aWorkSession
			submitChild: (self at: #kind) asSymbol
			of: aContext operation
			losingAtMost: self losses.
	aContext
		output: 'childOperation' put: aChild id;
		output: 'childState' put: aChild state asString.
	aChild isRefused
		ifTrue: [ aContext output: 'childOutcome' put: aChild summary.
			^ aContext failWith: aChild summary ].
	aContext message: 'runs ' , (self childTextOf: aChild).
	(self at: #waitsForTheChild) = false ifTrue: [ ^ self ].
	(aContext
		waitFor: (self childTextOf: aChild)
		until: [ {aChild} allSatisfy: [ :each | each isEndSettled ] ]
		timeout: self timeout)
		ifFalse: [ aChild cancel.
			aContext output: 'childOutcome' put: aChild summary.
			^ aContext
				failWith: (self childTextOf: aChild) , ' did not end within '
						, (GtLWaitFailed textOf: self timeout) , ': it is cancelled' ].
	aContext checkCancel.
	aContext
		output: 'childState' put: aChild state asString;
		output: 'childOutcome' put: aChild summary.
	aChild isDone ifFalse: [ ^ aContext failWith: aChild summary ].
	aContext message: aChild summary
]

{ #category : 'accessing' }
GtLRunWorkSessionChildAction >> progressTextOf: aStepRun [
	"How far my child operation is: the steps it ended of all its steps, while this workbench image holds it."

	| aWorkSession aChild |
	aWorkSession := aStepRun operation environment workbench
			workSessionWithId: (self at: #workSession)
			ifNone: [ ^ '' ].
	aChild := aWorkSession submissions history
			detect: [ :each | each parentId = aStepRun operation id ]
			ifNone: [ ^ '' ].
	aChild plan ifNil: [ ^ '' ].
	^ (aChild stepRuns
		count: [ :each | (#(#pending #checking #running) includes: each state) not ])
		printString , ' / ' , aChild stepRuns size printString , ' steps'
]

{ #category : 'running' }
GtLRunWorkSessionChildAction >> usedSinceRefusalOf: aWorkSession [
	"Delete unused deletes only a work session nobody used since its time (unusedSince): one used after the plan was made is kept."

	| aSince |
	aSince := (self at: #unusedSince) ifNil: [ ^ nil ].
	(aWorkSession lastUsed notNil
		and: [ aWorkSession lastUsed >= (DateAndTime fromString: aSince) ])
		ifFalse: [ ^ nil ].
	^ (self at: #title) , ' was used since ' , aSince , ': it is kept'
]
