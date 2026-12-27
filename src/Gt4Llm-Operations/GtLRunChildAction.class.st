"
I am the step that runs a child operation of another kind, possibly on another target.

At my step I plan the kind on its target from fresh facts, submit it with my operation as its parent and cause, and wait for its end, at most my timeout, an hour unless the plan says ({{gtMethod:GtLOperationStep>>#runChild:on:request:within:}}). A cancel of my operation cancels the child. My outputs are the child's id and outcome, so the parent's journal links to the child's, and my step fails when the child did not end done. {{gtMethod:GtLRunChildAction class>>#kind:target:request:}} makes me.
"
Class {
	#name : 'GtLRunChildAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Records',
	#package : 'Gt4Llm-Operations',
	#tag : 'Records'
}

{ #category : 'declaring' }
GtLRunChildAction class >> jsonType [
	^ 'operation.runChild'
]

{ #category : 'instance creation' }
GtLRunChildAction class >> kind: aKindKey target: aTargetId request: aRequest [
	^ self
		with: {#kind -> aKindKey.
				#target -> aTargetId.
				#request -> aRequest} asDictionary
]

{ #category : 'declaring' }
GtLRunChildAction class >> outputs [
	^ #('childOperation' 'childOutcome')
]

{ #category : 'declaring' }
GtLRunChildAction class >> parameters [
	^ {GtLParameter named: #kind kind: #string.
		GtLParameter named: #target kind: #string.
		GtLParameter named: #request kind: #json.
		(GtLParameter named: #timeoutSeconds kind: #integer) default: nil}
]

{ #category : 'accessing' }
GtLRunChildAction >> label [
	^ 'Run ' , (self at: #kind) , ' on ' , (self at: #target)
]

{ #category : 'running' }
GtLRunChildAction >> performIn: aStep [
	| aChild |
	aChild := aStep
			runChild: (self at: #kind)
			on: (self at: #target)
			request: (self at: #request)
			within: self timeout.
	aStep output: 'childOperation' put: aChild id.
	aStep output: 'childOutcome' put: aChild summary.
	aChild isDone ifFalse: [ aStep failWith: 'the child ' , aChild id , ' ended ' , aChild summary ]
]

{ #category : 'accessing' }
GtLRunChildAction >> timeout [
	"How long my step waits for the child: my timeoutSeconds, or an hour when the plan names none."

	^ (self at: #timeoutSeconds) ifNil: [ 1 hour ] ifNotNil: [ :aNumber | aNumber seconds ]
]
