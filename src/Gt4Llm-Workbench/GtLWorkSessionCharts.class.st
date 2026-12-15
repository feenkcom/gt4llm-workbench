"
I build the small charts of the wide At a glance cards from an agent activity: the context size as a column per message, and the tool calls as a bar per kind (red when one failed). Each column or bar opens what it shows.
"
Class {
	#name : 'GtLWorkSessionCharts',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'charts' }
GtLWorkSessionCharts class >> contextChartFor: anActivity [
	"A column per message, as high as the context after it; the latest column is the context now."

	| theSamples aMax |
	theSamples := anActivity contextSamples.
	theSamples ifEmpty: [ ^ self emptyLabel: 'no messages yet' ].
	aMax := (theSamples collect: [ :each | each value ]) max max: 1.
	^ BrHorizontalPane new
		hMatchParent;
		vExact: 64;
		cellSpacing: 2;
		id: #glanceContext;
		alignBottomLeft;
		addChildren: ((theSamples last: (theSamples size min: 120))
				collect: [ :each | self contextColumnOf: each max: aMax ])
]

{ #category : 'charts' }
GtLWorkSessionCharts class >> contextColumnOf: aSample max: aMax [
	^ BlElement new
		size: 5 @ (aSample value / aMax * 60 max: 1);
		background: (BrGlamorousColors primaryBorderColor alpha: 0.7);
		addAptitude: (BrGlamorousWithExplicitTooltipAptitude new
				text: (GtLWorkSessionCard compact: aSample value) , ' tokens'
						, (aSample key
								ifNil: [ '' ]
								ifNotNil: [ :aTime | ' at ' , aTime asLocal asTime print24 ]));
		yourself
]

{ #category : 'private' }
GtLWorkSessionCharts class >> emptyLabel: aString [
	^ self
		label: aString
		size: 11
		color: Color gray
]

{ #category : 'private' }
GtLWorkSessionCharts class >> label: aString size: aNumber color: aColor [
	^ BrLabel new
		aptitude: (BrGlamorousLabelAptitude new
				fontSize: aNumber;
				foreground: aColor);
		text: aString
]

{ #category : 'charts' }
GtLWorkSessionCharts class >> toolBar: aKind calls: theCalls max: aMax [
	| theFailed |
	theFailed := theCalls count: [ :each | each isFailed ].
	^ BrHorizontalPane new
		hMatchParent;
		vFitContent;
		alignCenterLeft;
		cellSpacing: 6;
		id: ('tools-' , aKind asLowercase) asSymbol;
		addChildren: {(self
					label: aKind
					size: 11
					color: Color black) hExact: 120.
				BlElement new
					size: (theCalls size / aMax * 300 max: 4) @ 12;
					background: (theFailed > 0
							ifTrue: [ BrGlamorousColors errorBackgroundColor ]
							ifFalse: [ Color blue alpha: 0.6 ]);
					geometry: (BlRoundedRectangleGeometry cornerRadius: 2).
				self
					label: theCalls size printString
							, (theFailed > 0
									ifTrue: [ ' (' , theFailed printString , ' failed)' ]
									ifFalse: [ '' ])
					size: 11
					color: Color gray};
		when: BlClickEvent
			do: [ :anEvent | 
				anEvent consumed: true.
				anEvent currentTarget phlow spawnObject: theCalls asArray ];
		yourself
]

{ #category : 'charts' }
GtLWorkSessionCharts class >> toolBarsFor: anActivity [
	| theGroups aMax |
	theGroups := (anActivity allToolCalls groupedBy: [ :each | each kindName ])
			associations asSortedCollection: [ :a :b | a value size >= b value size ].
	theGroups ifEmpty: [ ^ self emptyLabel: 'no tool calls yet' ].
	aMax := theGroups first value size.
	^ BrVerticalPane new
		hMatchParent;
		vFitContent;
		cellSpacing: 3;
		id: #glanceTools;
		addChildren: (theGroups
				collect: [ :each | 
					self
						toolBar: each key
						calls: each value
						max: aMax ])
]
