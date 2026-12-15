"
I stand in for the GT world in examples: spaces shown from my children are recorded instead of opened.
"
Class {
	#name : 'GtLShownSpacesElement',
	#superclass : 'BlElement',
	#instVars : [
		'shownSpaces'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'showing' }
GtLShownSpacesElement >> showSpace: aSpace [
	self shownSpaces add: aSpace
]

{ #category : 'accessing' }
GtLShownSpacesElement >> shownSpaces [
	^ shownSpaces ifNil: [ shownSpaces := OrderedCollection new ]
]
