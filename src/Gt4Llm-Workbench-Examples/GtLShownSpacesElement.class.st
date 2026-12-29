"
I am an element that stands in for the GT world in examples: a space a child shows is recorded in {{gtMethod:GtLShownSpacesElement>>#shownSpaces}} instead of opened.

The GT world opens a space a tool shows as a new tab; an example puts the element under test in me, clicks it with a scripter, and checks which spaces it asked to show ({{gtMethod:GtLShownSpacesElement>>#showSpace:}}). Used by {{gtMethod:GtLWorkbenchScripterExamples>>#startCardOpensToolsInTabs}} and {{gtMethod:GtLWorkbenchScripterExamples>>#startCardShowsWhyTheWorkbenchCouldNotBeActivated}}.
"
Class {
	#name : 'GtLShownSpacesElement',
	#superclass : 'BlElement',
	#instVars : [
		'shownSpaces'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'showing' }
GtLShownSpacesElement >> showSpace: aSpace [
	self shownSpaces add: aSpace
]

{ #category : 'accessing' }
GtLShownSpacesElement >> shownSpaces [
	^ shownSpaces ifNil: [ shownSpaces := OrderedCollection new ]
]
