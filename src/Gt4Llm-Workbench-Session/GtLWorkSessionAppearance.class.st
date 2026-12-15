"
I hold the colour roles of one work session: the agent's colour name, the marker colour (list dot, toolbar), the world tint and the terminal background. The descriptor is my only source of truth; a colour chosen inside the agent is recorded as an override.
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
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Model'
}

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
