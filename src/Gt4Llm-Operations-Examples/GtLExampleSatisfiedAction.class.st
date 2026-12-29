"
I am an example action whose check says it is done already, so my step is skipped and never performed.

A plan of me changes nothing, which makes me the step of the examples that are about admission, confirmation, staleness or the journal rather than about what a step does. {{gtClass:GtLExamplePlanner}} adds me for a request with failUntilOpen once its gate is open.
"
Class {
	#name : 'GtLExampleSatisfiedAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'declaring' }
GtLExampleSatisfiedAction class >> jsonType [
	^ 'example.alreadySo'
]

{ #category : 'running' }
GtLExampleSatisfiedAction >> checkIn: aContext [
	^ GtLCheckResult satisfied: 'already so'
]

{ #category : 'accessing' }
GtLExampleSatisfiedAction >> label [
	^ 'Swap in (already swapped)'
]

{ #category : 'running' }
GtLExampleSatisfiedAction >> performIn: aContext [
	^ self error: 'never performed'
]
