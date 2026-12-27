"
I am the fixed palette of work session colours.

{{gtMethod:GtLWorkSessionColorPalette class>>#default}} has eight {{gtClass:GtLWorkSessionAppearance}}s; {{gtMethod:GtLWorkSessionColorPalette>>#nextAfterUsed:}} gives a new work session a copy of the first one no other work session uses, and cycles through them when all are used.
"
Class {
	#name : 'GtLWorkSessionColorPalette',
	#superclass : 'Object',
	#instVars : [
		'appearances'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Model',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLWorkSessionColorPalette class >> default [
	^ self new
		appearances: {GtLWorkSessionAppearance
					named: 'blue'
					marker: '3B82F6'
					tint: 'E8F0FE'
					terminal: '0F1A33'.
				GtLWorkSessionAppearance
					named: 'green'
					marker: '22A35A'
					tint: 'E7F6EC'
					terminal: '0E2617'.
				GtLWorkSessionAppearance
					named: 'orange'
					marker: 'F08C24'
					tint: 'FDF0E2'
					terminal: '33200C'.
				GtLWorkSessionAppearance
					named: 'purple'
					marker: '8B5CF6'
					tint: 'F1EBFE'
					terminal: '1F1433'.
				GtLWorkSessionAppearance
					named: 'red'
					marker: 'E04848'
					tint: 'FCE9E9'
					terminal: '331010'.
				GtLWorkSessionAppearance
					named: 'cyan'
					marker: '14A8B8'
					tint: 'E3F6F8'
					terminal: '0B2629'.
				GtLWorkSessionAppearance
					named: 'pink'
					marker: 'E05AA6'
					tint: 'FCEAF4'
					terminal: '331126'.
				GtLWorkSessionAppearance
					named: 'yellow'
					marker: 'C9A21A'
					tint: 'FBF5DF'
					terminal: '2E260A'};
		yourself
]

{ #category : 'accessing' }
GtLWorkSessionColorPalette >> appearances [
	^ appearances
]

{ #category : 'accessing' }
GtLWorkSessionColorPalette >> appearances: aCollection [
	appearances := aCollection
]

{ #category : 'gt-extensions' }
GtLWorkSessionColorPalette >> gtAppearancesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Palette';
		priority: 10;
		question: 'Which colours can a new work session get, in which order?';
		items: [ appearances ];
		column: 'Name' text: [ :each | each colorName ];
		column: 'Marker'
			stencil: [ :each | 
				BlElement new
					size: 40 @ 16;
					background: each marker ]
			width: 60;
		column: 'World tint'
			stencil: [ :each | 
				BlElement new
					size: 40 @ 16;
					background: each tint ]
			width: 80
]

{ #category : 'accessing' }
GtLWorkSessionColorPalette >> nextAfterUsed: aCollectionOfColorNames [
	^ (appearances
		detect: [ :each | (aCollectionOfColorNames includes: each colorName) not ]
		ifNone: [ appearances at: aCollectionOfColorNames size \\ appearances size + 1 ])
		copy
]
