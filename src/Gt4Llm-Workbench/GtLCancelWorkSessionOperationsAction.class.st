"
I am the first step of Stop all: I cancel the operation each work session runs and wait for their end.

I wait at most my timeout; an operation that has not ended by then stays, and its work session is left busy, which the later steps say. Then I probe every work session ({{gtMethod:GtLWorkbenchAction>>#probeAllIn:}}), so the Shut downs that follow start from fresh facts. I have no check (my step always acts) and no undo: a cancel cannot be taken back. {{gtClass:GtLStopAllPlanner}} adds me.
"
Class {
	#name : 'GtLCancelWorkSessionOperationsAction',
	#superclass : 'GtLWorkbenchAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'declaring' }
GtLCancelWorkSessionOperationsAction class >> jsonType [
	^ 'workbench.cancelOperations'
]

{ #category : 'declaring' }
GtLCancelWorkSessionOperationsAction class >> parameters [
	^ {GtLActionParameter named: #timeoutMilliseconds kind: #integer}
]

{ #category : 'instance creation' }
GtLCancelWorkSessionOperationsAction class >> timeout: aDuration [
	^ self
		with: (Dictionary new
				at: 'timeoutMilliseconds' put: aDuration asMilliSeconds;
				yourself)
]

{ #category : 'accessing' }
GtLCancelWorkSessionOperationsAction >> intent [
	^ 'cancels the operation each work session runs, waits for their end (at most '
		, (GtLWaitFailed textOf: self timeout) , ') and probes every work session'
]

{ #category : 'accessing' }
GtLCancelWorkSessionOperationsAction >> label [
	^ 'Cancel the operations in flight and probe the work sessions'
]

{ #category : 'running' }
GtLCancelWorkSessionOperationsAction >> performIn: aContext [
	"An operation that has not ended in time stays: its work session is left busy, and the later steps say so."

	| theOperations |
	theOperations := ((self workbenchIn: aContext) workSessions
			collect: [ :each | each submissions current ]) reject: [ :each | each isNil ].
	theOperations do: [ :each | each cancel ].
	theOperations
		ifNotEmpty: [ aContext
				message: 'cancels ' , (', ' join: (theOperations collect: [ :each | each label ])).
			(aContext
				waitFor: 'the cancelled operations to end'
				until: [ theOperations allSatisfy: [ :each | each isEndSettled ] ]
				timeout: self timeout)
				ifFalse: [ aContext
						message: 'not ended within ' , (GtLWaitFailed textOf: self timeout) , ': '
								, (', '
										join: ((theOperations reject: [ :each | each isEndSettled ])
												collect: [ :each | each label ])) ] ].
	self probeAllIn: aContext
]
