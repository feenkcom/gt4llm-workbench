"
I am the colours of one work session, so that a user tells its list entry, its world and its terminal apart from the others.

I hold a colour name and three colours: the marker (the dot in lists and the toolbar), the world tint and the terminal background, as hex strings. A colour the user gives the agent inside its session is kept as the agent colour and wins over my name ({{gtMethod:GtLWorkSessionAppearance>>#effectiveColorName}}). The descriptor (session.json) holds me; a new work session takes the next free colour of {{gtClass:GtLWorkSessionColorPalette}}. I keep the keys a newer workbench writes.
"
Class {
	#name : 'GtLWorkSessionAppearance',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#instVars : [
		'colorName',
		'markerColor',
		'worldTint',
		'terminalBackground',
		'agentColorName'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Model',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Model'
}

{ #category : 'colours' }
GtLWorkSessionAppearance class >> colorForWhiteText: aColor [
	"aColor, darkened until white text on it has a contrast of at least 4.5:1, the WCAG level for normal text."

	| aDarker |
	aDarker := aColor.
	[ (self contrastOfWhiteOn: aDarker) < 4.5 ]
		whileTrue: [ aDarker := aDarker adjustBrightness: -0.04 ].
	^ aDarker
]

{ #category : 'colours' }
GtLWorkSessionAppearance class >> contrastOfWhiteOn: aColor [
	"The WCAG contrast ratio of white text on aColor, from 1 (white on white) to 21 (white on black)."

	| aLinear aLuminance |
	aLinear := [ :aValue | 
		aValue <= 0.03928
			ifTrue: [ aValue / 12.92 ]
			ifFalse: [ (aValue + 0.055) / 1.055 raisedTo: 2.4 ] ].
	aLuminance := 0.2126 * (aLinear value: aColor red)
			+ (0.7152 * (aLinear value: aColor green))
			+ (0.0722 * (aLinear value: aColor blue)).
	^ 1.05 / (aLuminance + 0.05)
]

{ #category : 'instance creation' }
GtLWorkSessionAppearance class >> fromDictionary: aDictionary [
	| anAppearance |
	aDictionary ifNil: [ ^ nil ].
	anAppearance := self new
			colorName: (aDictionary at: 'colorName' ifAbsent: [ 'gray' ]);
			markerColor: (aDictionary at: 'markerColor' ifAbsent: [ '808080' ]);
			worldTint: (aDictionary at: 'worldTint' ifAbsent: [ 'F0F0F0' ]);
			terminalBackground: (aDictionary at: 'terminalBackground' ifAbsent: [ '202020' ]);
			agentColorName: (aDictionary at: 'agentColorName' ifAbsent: [ nil ]);
			yourself.
	^ anAppearance keepUnknownKeysOf: aDictionary
]

{ #category : 'instance creation' }
GtLWorkSessionAppearance class >> named: aName marker: aMarkerHex tint: aTintHex terminal: aTerminalHex [
	^ self new
		colorName: aName;
		markerColor: aMarkerHex;
		worldTint: aTintHex;
		terminalBackground: aTerminalHex;
		yourself
]

{ #category : 'accessing' }
GtLWorkSessionAppearance >> agentColorName [
	^ agentColorName
]

{ #category : 'accessing' }
GtLWorkSessionAppearance >> agentColorName: aString [
	agentColorName := aString
]

{ #category : 'converting' }
GtLWorkSessionAppearance >> asDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'accessing' }
GtLWorkSessionAppearance >> buttonColor [
	"The background of the work session button of the agent image's worlds: my marker, darkened until its white text reads."

	^ self class colorForWhiteText: self marker
]

{ #category : 'accessing' }
GtLWorkSessionAppearance >> colorName [
	^ colorName
]

{ #category : 'accessing' }
GtLWorkSessionAppearance >> colorName: aString [
	colorName := aString
]

{ #category : 'accessing' }
GtLWorkSessionAppearance >> effectiveColorName [
	^ agentColorName ifNil: [ colorName ]
]

{ #category : 'gt-extensions' }
GtLWorkSessionAppearance >> gtColorsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Colours';
		priority: 10;
		question: 'Which colour does this work session show in the list, the world and the terminal?';
		items: [ {'Marker' -> self marker.
				'World tint' -> self tint.
				'Terminal' -> (Color fromHexString: terminalBackground)} ];
		column: 'Role' text: [ :each | each key ];
		column: 'Colour'
			stencil: [ :each | 
				BlElement new
					size: 40 @ 16;
					background: each value ]
			width: 60
]

{ #category : 'accessing' }
GtLWorkSessionAppearance >> marker [
	^ Color fromHexString: markerColor
]

{ #category : 'accessing' }
GtLWorkSessionAppearance >> markerColor: aHexString [
	markerColor := aHexString
]

{ #category : 'printing' }
GtLWorkSessionAppearance >> printOn: aStream [
	aStream nextPutAll: self effectiveColorName
]

{ #category : 'accessing' }
GtLWorkSessionAppearance >> terminalBackground [
	"The background of my terminal, six hex digits."

	^ terminalBackground
]

{ #category : 'accessing' }
GtLWorkSessionAppearance >> terminalBackground: aHexString [
	terminalBackground := aHexString
]

{ #category : 'accessing' }
GtLWorkSessionAppearance >> terminalRgb [
	^ ((1 to: 5 by: 2)
		collect: [ :anIndex | 
			(Number
				readFrom: (terminalBackground copyFrom: anIndex to: anIndex + 1)
				base: 16) * 257 ]) asArray
]

{ #category : 'accessing' }
GtLWorkSessionAppearance >> tint [
	^ Color fromHexString: worldTint
]

{ #category : 'accessing' }
GtLWorkSessionAppearance >> worldTint: aHexString [
	worldTint := aHexString
]

{ #category : 'converting' }
GtLWorkSessionAppearance >> writtenDictionary [
	^ OrderedDictionary new
		at: 'colorName' put: colorName;
		at: 'markerColor' put: markerColor;
		at: 'worldTint' put: worldTint;
		at: 'terminalBackground' put: terminalBackground;
		at: 'agentColorName' put: agentColorName;
		yourself
]
