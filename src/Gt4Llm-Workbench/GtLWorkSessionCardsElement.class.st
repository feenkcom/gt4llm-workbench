"
I show the cards of a work session in a flow of small tiles, as the GT home shows its cards. I rebuild the cards when the work session changes.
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
