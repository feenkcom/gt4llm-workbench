"
I am a parameter value that a step reads from the output of an earlier step of the same plan.

A planner puts me where a value is known only once an earlier step ran, such as the ports a start bound ({{gtMethod:GtLOutputReference class>>#step:key:}}). The plan holds me as data, and the step that reads me resolves me when it runs ({{gtMethod:GtLAction>>#valueOf:in:}}); its journal line has the value, or only my name when the output is secret. I name an earlier step of the same plan only ({{gtMethod:GtLPlan>>#add:}}): a value that crosses operations is a fact.
"
Class {
	#name : 'GtLOutputReference',
	#superclass : 'Object',
	#instVars : [
		'stepIndex',
		'key'
	],
	#category : 'Gt4Llm-Operations-Records',
	#package : 'Gt4Llm-Operations',
	#tag : 'Records'
}

{ #category : 'instance creation' }
GtLOutputReference class >> fromRecord: aDictionary [
	| anOutput |
	anOutput := aDictionary at: 'output'.
	^ self step: (anOutput at: 'step') key: (anOutput at: 'key')
]

{ #category : 'instance creation' }
GtLOutputReference class >> step: anIndex key: aKey [
	^ self new setStep: anIndex key: aKey
]

{ #category : 'comparing' }
GtLOutputReference >> = anObject [
	^ self class = anObject class and: [ stepIndex = anObject stepIndex and: [ key = anObject key ] ]
]

{ #category : 'converting' }
GtLOutputReference >> asRecord [
	^ Dictionary new
		at: 'output'
			put: (Dictionary new
					at: 'step' put: stepIndex;
					at: 'key' put: key;
					yourself);
		yourself
]

{ #category : 'comparing' }
GtLOutputReference >> hash [
	^ stepIndex hash bitXor: key hash
]

{ #category : 'accessing' }
GtLOutputReference >> key [
	^ key
]

{ #category : 'printing' }
GtLOutputReference >> printOn: aStream [
	aStream nextPutAll: 'the output '; nextPutAll: key; nextPutAll: ' of step '; print: stepIndex
]

{ #category : 'initialization' }
GtLOutputReference >> setStep: anIndex key: aKey [
	stepIndex := anIndex.
	key := aKey asString
]

{ #category : 'accessing' }
GtLOutputReference >> stepIndex [
	^ stepIndex
]
