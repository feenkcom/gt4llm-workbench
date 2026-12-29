"
A view check result is what one view did when the view check opened it on one object: it opened and showed something, it opened and showed nothing, or it failed with a problem; or no object was found to open it on.

It is made by {{gtMethod:GtLViewCheck>>#resultOf:on:isFirstOfItsClass:}}.
"
Class {
	#name : 'GtLViewCheckResult',
	#superclass : 'Object',
	#instVars : [
		'view',
		'object',
		'problem',
		'isEmpty'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLViewCheckResult class >> view: aMethod object: anObject [
	^ self new setView: aMethod object: anObject
]

{ #category : 'accessing' }
GtLViewCheckResult >> beEmpty [
	isEmpty := true
]

{ #category : 'testing' }
GtLViewCheckResult >> hasObject [
	^ object notNil
]

{ #category : 'testing' }
GtLViewCheckResult >> isEmpty [
	^ isEmpty
]

{ #category : 'testing' }
GtLViewCheckResult >> isFailed [
	^ problem notNil
]

{ #category : 'accessing' }
GtLViewCheckResult >> object [
	^ object
]

{ #category : 'printing' }
GtLViewCheckResult >> printOn: aStream [
	aStream
		print: view;
		nextPutAll: ' on ';
		nextPutAll: (object ifNil: [ 'no object' ] ifNotNil: [ :anObject | anObject class name ]);
		nextPutAll: ': ';
		nextPutAll: self resultText asString
]

{ #category : 'accessing' }
GtLViewCheckResult >> problem [
	^ problem
]

{ #category : 'accessing' }
GtLViewCheckResult >> problem: aString [
	problem := aString
]

{ #category : 'printing' }
GtLViewCheckResult >> resultText [
	self hasObject ifFalse: [ ^ 'no object' asRopedText ].
	self isFailed ifTrue: [ ^ problem asRopedText foreground: Color red ].
	isEmpty
		ifTrue: [ ^ 'opened, shows nothing' asRopedText foreground: Color gray ].
	^ 'opened' asRopedText
]

{ #category : 'initialization' }
GtLViewCheckResult >> setView: aMethod object: anObject [
	view := aMethod.
	object := anObject.
	isEmpty := false
]

{ #category : 'accessing' }
GtLViewCheckResult >> view [
	^ view
]
