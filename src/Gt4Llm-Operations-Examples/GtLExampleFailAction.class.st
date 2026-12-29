"
I am an example action that fails with the reason I am given, so a plan can fail at a chosen step.

Make me with {{gtMethod:GtLExampleFailAction class>>#reason:}}; the examples' planner adds me for a request with fail ({{gtClass:GtLExamplePlanner}}). Most example classes here, the invariant checker and the examples of the packages built on the core use me.
"
Class {
	#name : 'GtLExampleFailAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'declaring' }
GtLExampleFailAction class >> jsonType [
	^ 'example.fail'
]

{ #category : 'declaring' }
GtLExampleFailAction class >> parameters [
	^ {GtLActionParameter named: #reason kind: #string}
]

{ #category : 'instance creation' }
GtLExampleFailAction class >> reason: aString [
	^ self with: {#reason -> aString} asDictionary
]

{ #category : 'running' }
GtLExampleFailAction >> performIn: aContext [
	aContext failWith: (self at: #reason)
]
