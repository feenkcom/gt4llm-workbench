"
I am the At a glance view of a work session ({{gtMethod:GtLWorkSession>>#gtCardsFor:}}): its cards as tiles in a flow, as the GT home shows its cards.

The cards are those of every card method of the image ({{gtMethod:GtLWorkSessionCard class>>#cardsFor:}}), so a client package can add its own; each is shown by a {{gtClass:GtLWorkSessionCardElement}}. I follow the work session and build all the cards again on each of its changes ({{gtClass:GtLWorkSessionChanged}}).
"
Class {
	#name : 'GtLWorkSessionCardsElement',
	#superclass : 'BrVerticalPane',
	#traits : 'TGtLUpdatesOnAnnouncements',
	#classTraits : 'TGtLUpdatesOnAnnouncements classTrait',
	#instVars : [
		'workSession',
		'flow'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'initialization' }
GtLWorkSessionCardsElement >> initialize [
	super initialize.
	self initializePendingUpdates.
	self matchParent.
	flow := BlElement new
			layout: BlFlowLayout horizontal;
			constraintsDo: [ :c | 
				c horizontal matchParent.
				c vertical fitContent ];
			padding: (BlInsets all: 6).
	self addChild: flow asScrollableElement
]

{ #category : 'updating' }
GtLWorkSessionCardsElement >> updateCards [
	flow
		removeChildren;
		addChildren: ((GtLWorkSessionCard cardsFor: workSession)
				collect: [ :each | GtLWorkSessionCardElement new card: each ])
]

{ #category : 'updating' }
GtLWorkSessionCardsElement >> updateFor: theAspects [
	self updateCards
]

{ #category : 'accessing' }
GtLWorkSessionCardsElement >> workSession: aWorkSession [
	workSession := aWorkSession.
	self follow: aWorkSession announcer on: GtLWorkSessionChanged.
	self updateCards
]
