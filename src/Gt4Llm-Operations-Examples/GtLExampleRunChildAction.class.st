"
I am an example action that runs a child operation of another kind, possibly on another target, as a client's own child action does.

At my step I plan the kind on its target from fresh facts, submit it with my operation as its parent and cause, and wait for its end, at most my timeout, an hour unless the plan says. A cancel of my operation cancels the child. My outputs are the child's id and outcome, so the parent's journal links to the child's, and my step fails when the child did not end done. {{gtMethod:GtLExampleRunChildAction class>>#kind:target:request:}} makes me.
"
Class {
	#name : 'GtLExampleRunChildAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'declaring' }
GtLExampleRunChildAction class >> jsonType [
	^ 'example.runChild'
]

{ #category : 'instance creation' }
GtLExampleRunChildAction class >> kind: aKindKey target: aTargetId request: aRequest [
	^ self
		with: {#kind -> aKindKey.
				#target -> aTargetId.
				#request -> aRequest} asDictionary
]

{ #category : 'declaring' }
GtLExampleRunChildAction class >> outputs [
	^ #('childOperation' 'childOutcome')
]

{ #category : 'declaring' }
GtLExampleRunChildAction class >> parameters [
	^ {GtLActionParameter named: #kind kind: #string.
		GtLActionParameter named: #target kind: #string.
		GtLActionParameter named: #request kind: #json.
		(GtLActionParameter named: #timeoutSeconds kind: #integer) default: nil}
]

{ #category : 'accessing' }
GtLExampleRunChildAction >> label [
	^ 'Run ' , (self at: #kind) , ' on ' , (self at: #target)
]

{ #category : 'running' }
GtLExampleRunChildAction >> performIn: aContext [
	| aChild |
	aChild := self runChildIn: aContext.
	aContext output: 'childOperation' put: aChild id.
	aContext output: 'childOutcome' put: aChild summary.
	aChild isDone
		ifFalse: [ aContext failWith: 'the child ' , aChild id , ' ended ' , aChild summary ]
]

{ #category : 'running' }
GtLExampleRunChildAction >> runChildIn: aContext [
	"Plans the child from fresh facts now, submits it with aContext's operation as its parent and cause, and waits for its end, at most my timeout: then it is cancelled and the step fails. A cancel of the operation cancels it, and the step ends cancelled even when the child ended before the wait looked again; a refused child answers at once."

	| aTarget aPlanner aChild |
	aTarget := aContext environment targetAt: (self at: #target).
	aTarget
		ifNil: [ aContext
				failWith: 'no target ' , (self at: #target) printString , ' in this image' ].
	aPlanner := aContext environment plannerAt: (self at: #kind).
	aPlanner
		ifNil: [ aContext
				failWith: 'no planner reads the kind ' , (self at: #kind) printString , ' in this image' ].
	aChild := aContext environment runner
			submit: (aPlanner planFor: (self at: #request) on: aTarget)
			confirmed: nil
			requester: 'operation ' , aContext operation id
			cause: aContext operation id
			parent: aContext operation id.
	aContext message: 'runs ' , aChild id.
	(aContext
		waitFor: aChild label , ' (' , aChild id , ')'
		until: [ {aChild} allSatisfy: [ :each | each isEndSettled ] ]
		timeout: self timeout)
		ifFalse: [ aChild cancel.
			aContext
				failWith: aChild label , ' (' , aChild id , ') did not end within '
						, (GtLWaitFailed textOf: self timeout) , ': it is cancelled' ].
	aContext checkCancel.
	^ aChild
]

{ #category : 'accessing' }
GtLExampleRunChildAction >> timeout [
	"How long my step waits for the child: my timeoutSeconds, or an hour when the plan names none."

	^ (self at: #timeoutSeconds)
		ifNil: [ 1 hour ]
		ifNotNil: [ :aNumber | aNumber seconds ]
]
