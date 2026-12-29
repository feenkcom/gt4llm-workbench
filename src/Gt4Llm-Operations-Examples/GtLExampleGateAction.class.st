"
I am an example action that waits until an example opens my gate, so an operation can be held running at a known step.

A gate is a name. {{gtMethod:GtLExampleGateAction class>>#open:}} opens it for every action that waits for it, and {{gtMethod:GtLExampleGateAction class>>#isOpen:}} tells whether it is open. My wait is a step's wait, so a cancel ends it at once; a gate that stays closed fails my step after 60 s. {{gtMethod:GtLOperationExampleFixtures>>#gate}} gives a fresh gate name.

The examples' planner adds me for a request with gate or gateAfter ({{gtClass:GtLExamplePlanner}}), and {{gtClass:GtLExampleBlockingOperationTarget}} holds on my gates. Most example classes here, the invariant checker and {{gtClass:GtLInstallReleaseExamples}} use me.
"
Class {
	#name : 'GtLExampleGateAction',
	#superclass : 'GtLAction',
	#classVars : [
		'OpenGates'
	],
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLExampleGateAction class >> gate: aName [
	^ self with: {#gate -> aName} asDictionary
]

{ #category : 'gates' }
GtLExampleGateAction class >> isOpen: aName [
	^ self openGates includes: aName
]

{ #category : 'declaring' }
GtLExampleGateAction class >> jsonType [
	^ 'example.waitForGate'
]

{ #category : 'gates' }
GtLExampleGateAction class >> open: aName [
	self openGates add: aName
]

{ #category : 'gates' }
GtLExampleGateAction class >> openGates [
	^ OpenGates ifNil: [ OpenGates := Set new ]
]

{ #category : 'declaring' }
GtLExampleGateAction class >> parameters [
	^ {GtLActionParameter named: #gate kind: #string}
]

{ #category : 'accessing' }
GtLExampleGateAction class >> timeout [
	"Long enough that a cancel reaches a waiting child first, also when a build runs the examples at background priority beside the UI."

	^ 60 seconds
]

{ #category : 'accessing' }
GtLExampleGateAction >> label [
	^ 'Wait for ' , (self at: #gate)
]

{ #category : 'running' }
GtLExampleGateAction >> performIn: aContext [
	(aContext
		waitFor: 'the gate ' , (self at: #gate)
		until: [ self class isOpen: (self at: #gate) ]
		timeout: self class timeout)
		ifFalse: [ aContext failWith: 'the gate stayed closed' ]
]
