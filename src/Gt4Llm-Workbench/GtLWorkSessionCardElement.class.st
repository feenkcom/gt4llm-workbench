"
I am one tile of a work session's At a glance view: a {{gtClass:GtLWorkSessionCard}} with its title, its value in large type and a line of detail.

A click opens the card's target, the object behind its value, in the next pane. A wide card takes a whole row and shows its chart under the value ({{gtClass:GtLWorkSessionCharts}}). {{gtClass:GtLWorkSessionCardsElement}} lays the tiles out.
"
Class {
	#name : 'GtLWorkSessionCardElement',
	#superclass : 'BrVerticalPane',
	#instVars : [
		'card'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'initialization' }
GtLWorkSessionCardElement >> beWideWith: aChartElement [
	"A wide card takes a row of the flow and shows its chart under its figure."

	self
		hMatchParent;
		vFitContent.
	(self childWithId: #cardDetail) vFitContent.
	self addChild: aChartElement
]

{ #category : 'accessing' }
GtLWorkSessionCardElement >> card [
	^ card
]

{ #category : 'accessing' }
GtLWorkSessionCardElement >> card: aCard [
	card := aCard.
	self
		id: ('card-' , (aCard title asLowercase copyReplaceAll: ' ' with: '-')) asSymbol.
	self removeChildren.
	self
		addChildren: {(self
					newLabel: aCard title
					size: 11
					color: Color gray) id: #cardTitle.
				(self
					newLabel: aCard figure
					size: aCard figureFontSize
					color: aCard color darker) id: #cardFigure.
				(self newDetail: aCard detail) id: #cardDetail}.
	aCard isWide ifTrue: [ self beWideWith: aCard chart value ]
]

{ #category : 'initialization' }
GtLWorkSessionCardElement >> initialize [
	super initialize.
	self
		exact: 210 @ 104;
		padding: (BlInsets all: 10);
		margin: (BlInsets all: 6);
		cellSpacing: 2;
		background: Color white;
		geometry: (BlRoundedRectangleGeometry cornerRadius: 6);
		addAptitude: BrShadowAptitude new;
		addAptitude: (BrLazyStyleCommonAptitude new
				when: BlElementState hovered
				style: [ :aStyle | aStyle background: (Color gray alpha: 0.06) ]).
	self
		when: BlClickEvent
		do: [ :anEvent | 
			anEvent consumed: true.
			card target ifNotNil: [ :aTarget | self phlow spawnObject: aTarget ] ]
]

{ #category : 'initialization' }
GtLWorkSessionCardElement >> newDetail: aString [
	^ BrEditor new
		aptitude: (BrGlamorousRegularEditorAptitude new
				fontSize: 10;
				foreground: Color gray);
		beReadOnlyWithoutSelection;
		hMatchParent;
		vExact: 40;
		preventMeAndChildrenMouseEvents;
		text: aString
]

{ #category : 'initialization' }
GtLWorkSessionCardElement >> newLabel: aString size: aNumber color: aColor [
	^ BrLabel new
		aptitude: (BrGlamorousLabelAptitude new
				fontSize: aNumber;
				foreground: aColor);
		hMatchParent;
		text: aString
]
