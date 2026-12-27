"
I am the step of a workbench operation that runs one operation of a work session as its child: a Shut down of Stop all, a Delete of Delete unused.

When my step runs, the work session's plan is made from fresh facts and submitted through its queue with my operation as its parent ({{gtMethod:GtLWorkSession>>#submitChild:of:confirmed:}}); I find the work session by its id. I wait for the child's end, at most my timeout, then cancel it, unless I am told not to wait: Stop all's first pass submits every Shut down and waits for them together in its next step.

I do not wait for a busy work session: my step fails and the work session is kept. Delete unused keeps a work session used since the plan's time (unusedSince). My check is satisfied when the work session is gone, or, for a Shut down, when it has no live image or agent and no operation. My outputs name the child operation and how it ended. {{gtClass:GtLStopAllPlanner}} and {{gtClass:GtLDeleteUnusedPlanner}} add me.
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
GtLRunWorkSessionChildAction class >> kind: aKindKey of: aWorkSession confirmed: aBoolean preview: aString timeout: aDurationOrNil [
	| aDictionary |
	aDictionary := Dictionary new
			at: 'kind' put: aKindKey asString;
			at: 'workSession' put: aWorkSession id;
			at: 'title' put: aWorkSession title;
			at: 'confirmed' put: aBoolean;
			yourself.
	(aWorkSession workbench registry kindAt: aKindKey ifAbsent: [ nil ])
		ifNotNil: [ :aKind | aDictionary at: 'kindLabel' put: aKind label ].
	aString ifNotNil: [ aDictionary at: 'preview' put: aString ].
	aDurationOrNil
		ifNotNil: [ aDictionary at: 'timeoutMilliseconds' put: aDurationOrNil asMilliSeconds ].
	^ self with: aDictionary
]

{ #category : 'instance creation' }
GtLRunWorkSessionChildAction class >> kind: aKindKey of: aWorkSession confirmed: aBoolean preview: aString timeout: aDurationOrNil waits: aWaitsBoolean [
	"Without waiting, my step ends once the child is submitted (Stop all's first pass submits every Shut down, and its next step waits for them together)."

	^ (self
		kind: aKindKey
		of: aWorkSession
		confirmed: aBoolean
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
	^ {GtLParameter named: #kind kind: #string.
		(GtLParameter named: #kindLabel kind: #string) default: nil.
		GtLParameter named: #workSession kind: #string.
		GtLParameter named: #title kind: #string.
		GtLParameter named: #confirmed kind: #boolean.
		(GtLParameter named: #preview kind: #string) default: nil.
		(GtLParameter named: #timeoutMilliseconds kind: #integer) default: nil.
		(GtLParameter named: #waitsForTheChild kind: #boolean) default: true.
		(GtLParameter named: #unusedSince kind: #string) default: nil}
]

{ #category : 'running' }
GtLRunWorkSessionChildAction >> busyTextOf: aWorkSession [
	^ (self at: #title) , ' is still busy with '
		, (aWorkSession queue current
				ifNil: [ 'an operation' ]
				ifNotNil: [ :anOperation | anOperation label ])
		, ((self at: #waitsForTheChild) = false
				ifTrue: [ ': the second pass shuts it down once it ended' ]
				ifFalse: [ ': it is kept' ])
]

{ #category : 'running' }
GtLRunWorkSessionChildAction >> checkIn: aStep [
	"Satisfied when there is nothing left to do: the work session is gone, or a Shut down finds no live image or agent and no operation."

	| aWorkSession |
	aWorkSession := (self childWorkSessionIn: aStep)
			ifNil: [ ^ GtLCheck satisfied: (self at: #title) , ' is gone' ].
	((self at: #kind) = 'shutdown'
		and: [ aWorkSession isBusy not and: [ (aWorkSession status allows: #shutdown) not ] ])
		ifTrue: [ ^ GtLCheck satisfied: (self at: #title) , ' has no live image or agent' ].
	^ GtLCheck needed: (self at: #title) , ' is ' , aWorkSession status label
]

{ #category : 'accessing' }
GtLRunWorkSessionChildAction >> childTextOf: aChild [
	"My child operation as the Steps view names it: by its kind and its work session, as its id is an output."

	^ aChild label , ' of ' , (self at: #title)
]

{ #category : 'running' }
GtLRunWorkSessionChildAction >> childWorkSessionIn: aStep [
	"The work session my child runs on, found by its id; my step's target is the workbench."

	^ (self workbenchIn: aStep)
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

{ #category : 'running' }
GtLRunWorkSessionChildAction >> performIn: aStep [
	"A work session still busy is not waited for: Stop all's first step already waited for the operations it cancelled, all together, and its second pass shuts down those that ended since; Delete unused keeps a busy work session, which is in use. So my step never holds the workbench target while a work session is busy."

	| aWorkSession aChild |
	aWorkSession := (self childWorkSessionIn: aStep)
			ifNil: [ ^ aStep message: (self at: #title) , ' is gone' ].
	aStep output: 'workSession' put: aWorkSession id.
	aWorkSession operationTarget runningElsewhere
		ifNotNil: [ :anOther | 
			^ aStep
				failWith: (self at: #title) , ' runs ' , anOther label , ' in another workbench image' ].
	aWorkSession isBusy
		ifTrue: [ ^ aStep failWith: (self busyTextOf: aWorkSession) ].
	(self usedSinceRefusalOf: aWorkSession)
		ifNotNil: [ :aReason | ^ aStep failWith: aReason ].
	aChild := aWorkSession
			submitChild: (self at: #kind) asSymbol
			of: aStep operation
			confirmed: (self at: #confirmed) = true.
	aStep
		output: 'childOperation' put: aChild id;
		output: 'childState' put: aChild state asString.
	aChild isRefused
		ifTrue: [ aStep output: 'childOutcome' put: aChild summary.
			^ aStep failWith: aChild summary ].
	aStep message: 'runs ' , (self childTextOf: aChild).
	(self at: #waitsForTheChild) = false ifTrue: [ ^ self ].
	(aStep
		waitFor: (self childTextOf: aChild)
		until: [ aChild isEnded ]
		timeout: self timeout)
		ifFalse: [ aChild cancel.
			aStep output: 'childOutcome' put: aChild summary.
			^ aStep
				failWith: (self childTextOf: aChild) , ' did not end within '
						, (GtLWaitFailed textOf: self timeout) , ': it is cancelled' ].
	aStep checkCancel.
	aStep
		output: 'childState' put: aChild state asString;
		output: 'childOutcome' put: aChild summary.
	aChild isDone ifFalse: [ ^ aStep failWith: aChild summary ].
	aStep message: aChild summary
]

{ #category : 'accessing' }
GtLRunWorkSessionChildAction >> progressTextOf: aStepRun [
	"How far my child operation is: the steps it ended of all its steps, while this workbench image holds it."

	| aWorkSession aChild |
	aWorkSession := aStepRun operation environment workbench
			workSessionWithId: (self at: #workSession)
			ifNone: [ ^ '' ].
	aChild := aWorkSession queue history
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
