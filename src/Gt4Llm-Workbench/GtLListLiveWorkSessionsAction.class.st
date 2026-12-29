"
I am the last step of Stop all: after a last probe, I list the work sessions that are still busy or have a live image or agent.

My output left holds their ids and my message their titles, so the user sees what Stop all could not stop. I change nothing. {{gtClass:GtLStopAllPlanner}} adds me.
"
Class {
	#name : 'GtLListLiveWorkSessionsAction',
	#superclass : 'GtLWorkbenchAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'declaring' }
GtLListLiveWorkSessionsAction class >> jsonType [
	^ 'workbench.listLiveWorkSessions'
]

{ #category : 'declaring' }
GtLListLiveWorkSessionsAction class >> outputs [
	^ #('left')
]

{ #category : 'accessing' }
GtLListLiveWorkSessionsAction >> intent [
	^ 'probes every work session and lists those still busy or with a live image or agent'
]

{ #category : 'accessing' }
GtLListLiveWorkSessionsAction >> label [
	^ 'List the work sessions left running'
]

{ #category : 'running' }
GtLListLiveWorkSessionsAction >> performIn: aContext [
	| theLeft |
	self probeAllIn: aContext.
	theLeft := GtLStopAll liveWorkSessionsOf: (self workbenchIn: aContext).
	aContext
		output: 'left'
		put: ((theLeft collect: [ :each | each id ]) reject: [ :each | each isNil ]) asArray.
	aContext
		message: (theLeft
				ifEmpty: [ 'no work session is left running' ]
				ifNotEmpty: [ 'left running: ' , (', ' join: (theLeft collect: [ :each | each title ])) ])
]
