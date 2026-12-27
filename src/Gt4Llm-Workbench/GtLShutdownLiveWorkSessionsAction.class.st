"
I am the second pass of Stop all: I wait for the Shut downs of the first pass, then shut down the work sessions that are still live.

The first pass's Shut downs end together, at most my timeout, then they are cancelled. After a probe I shut down, as children of my operation, the live work sessions that are idle and whose Shut down the first pass did not see refused: those whose cancelled operation ended late, and those that came alive meanwhile. My step fails when one of the Shut downs did not end done, and otherwise says whom it shut down or why none. My output childOperations names the Shut downs I started. {{gtClass:GtLStopAllPlanner}} adds me.
"
Class {
	#name : 'GtLShutdownLiveWorkSessionsAction',
	#superclass : 'GtLWorkbenchAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'instance creation' }
GtLShutdownLiveWorkSessionsAction class >> confirmed: aBoolean timeout: aDuration [
	^ self
		with: (Dictionary new
				at: 'confirmed' put: aBoolean;
				at: 'timeoutMilliseconds' put: aDuration asMilliSeconds;
				yourself)
]

{ #category : 'declaring' }
GtLShutdownLiveWorkSessionsAction class >> jsonType [
	^ 'workbench.shutdownLiveWorkSessions'
]

{ #category : 'declaring' }
GtLShutdownLiveWorkSessionsAction class >> outputs [
	^ #('childOperations')
]

{ #category : 'declaring' }
GtLShutdownLiveWorkSessionsAction class >> parameters [
	^ {GtLParameter named: #confirmed kind: #boolean.
		GtLParameter named: #timeoutMilliseconds kind: #integer}
]

{ #category : 'accessing' }
GtLShutdownLiveWorkSessionsAction >> intent [
	^ 'waits for the Shut downs of the first pass together, then, after a probe, shuts down the work sessions that came alive meanwhile or whose cancelled operation ended late, except those whose Shut down was refused'
]

{ #category : 'accessing' }
GtLShutdownLiveWorkSessionsAction >> label [
	^ 'Shut down the work sessions still live'
]

{ #category : 'private' }
GtLShutdownLiveWorkSessionsAction >> noneToShutdownTextOf: theLive refused: theRefusedIds [
	"Why the second pass shut down nothing: no work session is live, or the live ones are busy, refused their Shut down in the first pass, or are in a state without one."

	| theBusy theRefused theOthers theParts |
	theLive ifEmpty: [ ^ 'no work session is live' ].
	theBusy := theLive select: [ :each | each isBusy ].
	theRefused := (theLive copyWithoutAll: theBusy)
			select: [ :each | theRefusedIds includes: each id ].
	theOthers := theLive copyWithoutAll: theBusy , theRefused.
	theParts := OrderedCollection new.
	theBusy ifNotEmpty: [ theParts add: 'still busy ' , (self titlesOf: theBusy) ].
	theRefused
		ifNotEmpty: [ theParts add: 'refused in the first pass ' , (self titlesOf: theRefused) ].
	theOthers
		ifNotEmpty: [ theParts add: 'no Shut down in their state ' , (self titlesOf: theOthers) ].
	^ 'none to shut down: ' , ('; ' join: theParts)
]

{ #category : 'running' }
GtLShutdownLiveWorkSessionsAction >> performIn: aStep [
	"First the Shut downs the first pass submitted end, together, at most my timeout (then they are cancelled); then, after a probe, the second pass."

	| theFirst theRefused theLive theWorkSessions theChildren theNotDone |
	theFirst := aStep operation childOperations.
	(aStep
		waitFor: 'the Shut downs of the first pass'
		until: [ theFirst allSatisfy: [ :each | each isEnded ] ]
		timeout: self timeout)
		ifFalse: [ theFirst do: [ :each | each isEnded ifFalse: [ each cancel ] ] ].
	aStep checkCancel.
	self probeAllIn: aStep.
	theRefused := self refusedWorkSessionIdsIn: aStep.
	theLive := GtLStopAll liveWorkSessionsOf: (self workbenchIn: aStep).
	theWorkSessions := theLive
			select: [ :each | 
				each isBusy not
					and: [ (each status allows: #shutdown) and: [ (theRefused includes: each id) not ] ] ].
	theChildren := theWorkSessions
			collect: [ :each | 
				each
					submitChild: #shutdown
					of: aStep operation
					confirmed: (self at: #confirmed) = true ].
	aStep
		output: 'childOperations'
		put: (theChildren collect: [ :each | each id ]) asArray.
	(aStep
		waitFor: 'the Shut downs of '
				, (', ' join: (theWorkSessions collect: [ :each | each title ]))
		until: [ theChildren allSatisfy: [ :each | each isEnded ] ]
		timeout: self timeout)
		ifFalse: [ theChildren do: [ :each | each isEnded ifFalse: [ each cancel ] ] ].
	aStep checkCancel.
	theNotDone := theFirst , theChildren
			reject: [ :each | each isDone or: [ each isRefused ] ].
	theNotDone
		ifNotEmpty: [ ^ aStep failWith: ('; ' join: (theNotDone collect: [ :each | each summary ])) ].
	theWorkSessions
		ifEmpty: [ ^ aStep message: (self noneToShutdownTextOf: theLive refused: theRefused) ].
	aStep
		message: 'shut down ' , (', ' join: (theWorkSessions collect: [ :each | each title ]))
]

{ #category : 'running' }
GtLShutdownLiveWorkSessionsAction >> refusedWorkSessionIdsIn: aStep [
	^ (aStep operation outputs values
		select: [ :each | (each at: 'childState' ifAbsent: [ nil ]) = 'refused' ])
		collect: [ :each | each at: 'workSession' ifAbsent: [ nil ] ]
]

{ #category : 'private' }
GtLShutdownLiveWorkSessionsAction >> titlesOf: theWorkSessions [
	^ ', ' join: (theWorkSessions collect: [ :each | each title ])
]
