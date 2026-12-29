"
I am the second pass of Stop all: I wait for the Shut downs of the first pass, then shut down the work sessions that are still live.

The first pass's Shut downs end together, at most my timeout, then they are cancelled. After a probe I shut down, as children of my operation, the live work sessions that are idle and whose Shut down the first pass did not see refused: those whose cancelled operation ended late, and those that came alive meanwhile. No person saw these Shut downs, so one that would lose work is refused and its work session left running. My step fails when a Shut down of either pass ended neither done nor refused, and otherwise says whom it shut down or why none. My output childOperations names the Shut downs I started. {{gtClass:GtLStopAllPlanner}} adds me.
"
Class {
	#name : 'GtLShutdownLiveWorkSessionsAction',
	#superclass : 'GtLWorkbenchAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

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
	^ {GtLActionParameter named: #timeoutMilliseconds kind: #integer}
]

{ #category : 'instance creation' }
GtLShutdownLiveWorkSessionsAction class >> timeout: aDuration [
	^ self
		with: (Dictionary new
				at: 'timeoutMilliseconds' put: aDuration asMilliSeconds;
				yourself)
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
GtLShutdownLiveWorkSessionsAction >> performIn: aContext [
	"First the Shut downs the first pass submitted end, together, at most my timeout (then they are cancelled); then, after a probe, the second pass. No person saw what the second pass shuts down: a Shut down of it that would lose work is refused and its work session left running."

	| theFirst theRefused theLive theWorkSessions theChildren theNotDone |
	theFirst := aContext operation childOperations.
	(aContext
		waitFor: 'the Shut downs of the first pass'
		until: [ theFirst allSatisfy: [ :each | each isEndSettled ] ]
		timeout: self timeout)
		ifFalse: [ theFirst do: [ :each | each isEnded ifFalse: [ each cancel ] ] ].
	aContext checkCancel.
	self probeAllIn: aContext.
	theRefused := self refusedWorkSessionIdsIn: aContext.
	theLive := GtLStopAll liveWorkSessionsOf: (self workbenchIn: aContext).
	theWorkSessions := theLive
			select: [ :each | 
				each isBusy not
					and: [ (each status allows: #shutdown) and: [ (theRefused includes: each id) not ] ] ].
	theChildren := theWorkSessions
			collect: [ :each | 
				each
					submitChild: #shutdown
					of: aContext operation
					losingAtMost: #() ].
	aContext
		output: 'childOperations'
		put: (theChildren collect: [ :each | each id ]) asArray.
	(aContext
		waitFor: 'the Shut downs of '
				, (', ' join: (theWorkSessions collect: [ :each | each title ]))
		until: [ theChildren allSatisfy: [ :each | each isEndSettled ] ]
		timeout: self timeout)
		ifFalse: [ theChildren do: [ :each | each isEnded ifFalse: [ each cancel ] ] ].
	aContext checkCancel.
	theNotDone := theFirst , theChildren
			reject: [ :each | each isDone or: [ each isRefused ] ].
	theNotDone
		ifNotEmpty: [ ^ aContext
				failWith: ('; ' join: (theNotDone collect: [ :each | each summary ])) ].
	theWorkSessions
		ifEmpty: [ ^ aContext message: (self noneToShutdownTextOf: theLive refused: theRefused) ].
	aContext
		message: 'shut down ' , (', ' join: (theWorkSessions collect: [ :each | each title ]))
]

{ #category : 'running' }
GtLShutdownLiveWorkSessionsAction >> refusedWorkSessionIdsIn: aContext [
	^ ((1 to: aContext operation plan steps size)
		collect: [ :anIndex | aContext operation outputsOfStep: anIndex ]
		thenSelect: [ :each | (each at: 'childState' ifAbsent: [ nil ]) = 'refused' ])
		collect: [ :each | each at: 'workSession' ifAbsent: [ nil ] ]
]

{ #category : 'private' }
GtLShutdownLiveWorkSessionsAction >> titlesOf: theWorkSessions [
	^ ', ' join: (theWorkSessions collect: [ :each | each title ])
]
